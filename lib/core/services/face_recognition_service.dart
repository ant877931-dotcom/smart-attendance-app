import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FaceRecognitionService {
  static final FaceRecognitionService _instance =
      FaceRecognitionService._internal();
  factory FaceRecognitionService() => _instance;
  FaceRecognitionService._internal();

  Interpreter? _interpreter;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: true,
    ),
  );

  bool get isInitialized => _interpreter != null;

  /// Initialize the TFLite interpreter
  Future<void> initialize() async {
    if (isInitialized) return;

    try {
      final options = InterpreterOptions();
      if (Platform.isAndroid) {
        options.addDelegate(XNNPackDelegate());
      }

      // Load model from assets
      _interpreter = await Interpreter.fromAsset(
        'assets/mobilefacenet.tflite',
        options: options,
      );
      debugPrint('✅ FaceRecognitionService: Model loaded successfully');
    } catch (e) {
      debugPrint('❌ FaceRecognitionService: Failed to load model - $e');
    }
  }

  /// Detect face, crop, and generate embedding
  Future<List<double>?> getFaceEmbedding(File imageFile) async {
    if (_interpreter == null) await initialize();

    try {
      // 1. Load and decode image
      final bytes = await imageFile.readAsBytes();
      final img.Image? originalImage = img.decodeImage(bytes);
      if (originalImage == null) return null;

      // 2. Detect Face using ML Kit
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        debugPrint('⚠️ No face detected');
        return null;
      }

      // Get the largest face (assuming it's the user)
      faces.sort(
        (a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(
          a.boundingBox.width * a.boundingBox.height,
        ),
      );
      final face = faces.first;

      // 3. Crop Face
      final croppedFace = _cropFace(originalImage, face.boundingBox);

      // 4. Preprocess (Resize to 112x112, Normalize)
      final input = _preProcess(croppedFace);

      // 5. Run Inference
      // Output shape for MobileFaceNet is usually [1, 192]
      final output = List.filled(1 * 192, 0.0).reshape([1, 192]);
      _interpreter!.run(input, output);

      return List<double>.from(output[0]);
    } catch (e) {
      debugPrint('❌ Error getting embedding: $e');
      return null;
    }
  }

  /// Compare two embeddings and return true if they match
  bool isMatch(
    List<double> embedding1,
    List<double> embedding2, {
    double threshold = 0.8,
  }) {
    final distance = _euclideanDistance(embedding1, embedding2);
    debugPrint('🔍 Face Distance: $distance (Threshold: $threshold)');
    return distance <= threshold;
  }

  double _euclideanDistance(List<double> e1, List<double> e2) {
    if (e1.length != e2.length) return double.infinity;
    double sum = 0.0;
    for (int i = 0; i < e1.length; i++) {
      sum += pow(e1[i] - e2[i], 2);
    }
    return sqrt(sum);
  }

  img.Image _cropFace(img.Image image, Rect boundingBox) {
    // Ensure coordinates are within bounds
    final int x = max(0, boundingBox.left.toInt());
    final int y = max(0, boundingBox.top.toInt());
    final int w = min(image.width - x, boundingBox.width.toInt());
    final int h = min(image.height - y, boundingBox.height.toInt());

    return img.copyCrop(image, x: x, y: y, width: w, height: h);
  }

  List _preProcess(img.Image image) {
    // Resize to 112x112 (Standard for MobileFaceNet)
    final resized = img.copyResize(image, width: 112, height: 112);

    // Convert to float array [1, 112, 112, 3]
    final input = Float32List(1 * 112 * 112 * 3).reshape([1, 112, 112, 3]);

    for (var y = 0; y < 112; y++) {
      for (var x = 0; x < 112; x++) {
        final pixel = resized.getPixel(x, y);
        // Normalize pixel values to [-1, 1]
        input[0][y][x][0] = (pixel.r - 128) / 128.0;
        input[0][y][x][1] = (pixel.g - 128) / 128.0;
        input[0][y][x][2] = (pixel.b - 128) / 128.0;
      }
    }
    return input;
  }

  /// Check if user has a face template registered
  Future<bool> hasFaceTemplate(String userId) async {
    try {
      final response = await Supabase.instance.client
          .from('face_templates')
          .select('id')
          .eq('user_id', userId)
          .eq('is_active', true)
          .maybeSingle();
      return response != null;
    } catch (e) {
      debugPrint('Error checking face template: $e');
      return false;
    }
  }

  /// Register user face
  Future<String> registerFace({required String userId}) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 600,
        maxHeight: 600,
      );

      if (photo == null) return "Pengambilan foto dibatalkan.";

      final File imageFile = File(photo.path);
      final List<double>? embedding = await getFaceEmbedding(imageFile);

      if (embedding == null) {
        return "Wajah tidak terdeteksi. Pastikan pencahayaan cukup.";
      }

      // --- NEW: Upload Image to Supabase Storage ---
      try {
        final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String path = '$userId/$fileName';

        await Supabase.instance.client.storage
            .from('face_templates')
            .upload(
              path,
              imageFile,
              fileOptions: const FileOptions(upsert: true),
            );

        final String imageUrl = Supabase.instance.client.storage
            .from('face_templates')
            .getPublicUrl(path);

        // Update User Profile with Image URL
        await Supabase.instance.client
            .from('user_profiles')
            .update({'face_template_url': imageUrl})
            .eq('id', userId);
      } catch (e) {
        debugPrint('⚠️ Error uploading face image: $e');
        // Kita lanjut saja agar embedding tetap tersimpan meskipun upload gambar gagal
      }
      // ---------------------------------------------

      // Deactivate old templates
      await Supabase.instance.client
          .from('face_templates')
          .update({'is_active': false})
          .eq('user_id', userId);

      // Save to Supabase
      await Supabase.instance.client.from('face_templates').insert({
        'user_id': userId,
        'template_data': jsonEncode(embedding),
        'is_active': true,
      });

      return "Wajah berhasil didaftarkan.";
    } catch (e) {
      debugPrint('Error registering face: $e');
      return "Terjadi kesalahan saat mendaftarkan wajah.";
    }
  }

  /// Verify face for attendance
  Future<FaceVerificationResult> verifyFaceForAttendance({
    required String userId,
  }) async {
    try {
      // 1. Capture Image
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 600,
        maxHeight: 600,
      );

      if (photo == null) {
        return FaceVerificationResult(
          isVerified: false,
          confidence: 0.0,
          message: "Verifikasi dibatalkan.",
        );
      }

      final File imageFile = File(photo.path);

      // 2. Get Embedding from Captured Image
      final List<double>? currentEmbedding = await getFaceEmbedding(imageFile);
      if (currentEmbedding == null) {
        return FaceVerificationResult(
          isVerified: false,
          confidence: 0.0,
          message: "Wajah tidak terdeteksi. Pastikan pencahayaan cukup.",
        );
      }

      // 3. Fetch Stored Embedding
      final response = await Supabase.instance.client
          .from('face_templates')
          .select('template_data')
          .eq('user_id', userId)
          .eq('is_active', true)
          .maybeSingle();

      if (response == null) {
        return FaceVerificationResult(
          isVerified: false,
          confidence: 0.0,
          message: "Data wajah belum terdaftar.",
        );
      }

      final List<double> storedEmbedding = List<double>.from(
        jsonDecode(response['template_data']),
      );

      // 4. Compare
      final double distance = _euclideanDistance(
        currentEmbedding,
        storedEmbedding,
      );
      // Threshold 0.8 matches isMatch default
      final bool isVerified = distance <= 0.8;

      return FaceVerificationResult(
        isVerified: isVerified,
        confidence: distance,
        message: isVerified ? "Verifikasi Berhasil" : "Wajah tidak cocok",
      );
    } catch (e) {
      debugPrint("Error verifying face: $e");
      return FaceVerificationResult(
        isVerified: false,
        confidence: 0.0,
        message: "Terjadi kesalahan sistem.",
      );
    }
  }

  void dispose() {
    _interpreter?.close();
    _faceDetector.close();
  }
}

/// Result of liveness detection
class LivenessResult {
  final bool isLive;
  final double confidence;
  final String reason;

  LivenessResult({
    required this.isLive,
    required this.confidence,
    required this.reason,
  });
}

/// Result of face verification
class FaceVerificationResult {
  final bool isVerified;
  final double confidence;
  final String message;

  FaceVerificationResult({
    required this.isVerified,
    required this.confidence,
    required this.message,
  });
}
