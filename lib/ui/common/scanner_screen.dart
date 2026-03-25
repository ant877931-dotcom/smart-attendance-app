import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/core/services/face_recognition_service.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

class ScannerScreen extends StatefulWidget {
  final Map<String, dynamic> activity;

  const ScannerScreen({super.key, required this.activity});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
    facing: CameraFacing.back,
  );

  // Face Recognition
  final FaceRecognitionService _faceService = FaceRecognitionService();
  bool _isProcessing = false;
  bool _requireFaceVerification = true;
  String? _scannedQrCode;
  int? _parsedActivityId;
  double? _userLat;
  double? _userLong;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!controller.value.isInitialized) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (!_isProcessing) {
          controller.start();
        }
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        controller.stop();
        break;
      default:
        break;
    }
  }

  // ===========================================================================
  // FACE VERIFICATION METHODS
  // ===========================================================================

  Future<void> _verifyFaceAfterScan() async {
    // LANGSUNG ke verifikasi wajah (Bypass Dialog Konfirmasi)
    // Hal ini menjaga alur scan tetap cepat dan state memori tidak terputus/hilang
    setState(() => _isProcessing = true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Membuka kamera untuk verifikasi wajah..."),
          duration: Duration(seconds: 2),
        ),
      );
    }

    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      final result = await _faceService.verifyFaceForAttendance(userId: userId);

      if (result.isVerified) {
        await _submitAttendanceWithFace();
      } else {
        _showResultDialog(
          title: "Gagal",
          message: result.message,
          isSuccess: false,
        );
      }
    } catch (e) {
      _showResultDialog(
        title: "Error",
        message: "Terjadi kesalahan: ${e.toString()}",
        isSuccess: false,
      );
    }
  }

  /// Submit attendance without face verification
  Future<void> _submitAttendanceWithoutFace() async {
    if (_scannedQrCode == null ||
        _parsedActivityId == null ||
        _userLat == null) {
      _showResultDialog(
        title: "Error",
        message: "Data absensi tidak lengkap",
        isSuccess: false,
      );
      return;
    }

    setState(() => _isProcessing = true);
    _showProcessingDialog();

    try {
      final resultMsg = await AttendanceService().submitAttendance(
        activityId: _parsedActivityId!,
        scannedQr: _scannedQrCode!,
        lat: _userLat!,
        long: _userLong!,
      );

      if (mounted)
        Navigator.of(
          context,
          rootNavigator: true,
        ).pop(); // Tutup loading dengan aman

      if (mounted) {
        _showResultDialog(
          title: resultMsg.contains("SUKSES") ? "Berhasil" : "Gagal",
          message: resultMsg,
          isSuccess: resultMsg.contains("SUKSES"),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      String error = e.toString().replaceAll("Exception: ", "");
      _showResultDialog(title: "Kesalahan", message: error, isSuccess: false);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  /// Submit attendance with face verification
  Future<void> _submitAttendanceWithFace() async {
    setState(() => _isProcessing = true);
    _showProcessingDialog();

    try {
      // Submit attendance normally (face verification done separately)
      final resultMsg = await AttendanceService().submitAttendance(
        activityId: _parsedActivityId!,
        scannedQr: _scannedQrCode!,
        lat: _userLat!,
        long: _userLong!,
      );

      if (mounted)
        Navigator.of(
          context,
          rootNavigator: true,
        ).pop(); // Tutup loading dengan aman

      if (mounted) {
        _showResultDialog(
          title: resultMsg.contains("SUKSES") ? "Berhasil" : "Gagal",
          message: resultMsg + "\n\n✅ Wajah terverifikasi",
          isSuccess: resultMsg.contains("SUKSES"),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      String error = e.toString().replaceAll("Exception: ", "");
      _showResultDialog(title: "Kesalahan", message: error, isSuccess: false);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // ===========================================================================
  // LOGIKA SCAN & VALIDASI
  // ===========================================================================
  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    // FIX: Trim whitespace/newlines agar validasi tidak gagal karena karakter tersembunyi
    final String? code = barcodes.first.rawValue?.trim();
    if (code == null || code.isEmpty) return;
    debugPrint("🔍 Scanned QR: '$code'"); // Debugging untuk melihat isi QR

    setState(() => _isProcessing = true);
    await controller.stop();

    // Beri jeda agar resource kamera benar-benar dilepas sebelum ImagePicker membukanya
    await Future.delayed(const Duration(milliseconds: 500));

    _showProcessingDialog();

    try {
      // 1. Ekstraksi ID yang Aman
      final dynamic rawId =
          widget.activity['id'] ??
          widget.activity['ID'] ??
          widget.activity['activity_id'];
      if (rawId == null)
        throw Exception("ID Kegiatan tidak ditemukan dalam sistem.");
      final int parsedActivityId = int.tryParse(rawId.toString()) ?? 0;

      // 2. Cek Lokasi & Anti-Fake GPS
      final position = await AttendanceService().determinePosition();

      // Store data for face verification
      setState(() {
        _scannedQrCode = code;
        _parsedActivityId = parsedActivityId;
        _userLat = position.latitude;
        _userLong = position.longitude;
      });

      if (mounted)
        Navigator.of(context, rootNavigator: true).pop(); // Tutup Loading

      // Check if user has face template registered
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        final hasFaceTemplate = await _faceService.hasFaceTemplate(userId);

        if (hasFaceTemplate && _requireFaceVerification) {
          // Show face verification
          await _verifyFaceAfterScan();
        } else {
          // No face template, proceed normally
          await _submitAttendanceWithoutFace();
        }
      } else {
        // No user ID, proceed normally
        await _submitAttendanceWithoutFace();
      }
    } catch (e) {
      if (mounted)
        Navigator.of(context, rootNavigator: true).pop(); // Tutup Loading
      String error = e.toString().replaceAll("Exception: ", "");

      if (error.contains("Fake GPS") || error.contains("Lokasi Palsu")) {
        if (mounted) _showSecurityAlert(error);
      } else {
        if (mounted)
          _showResultDialog(
            title: "Kesalahan",
            message: error,
            isSuccess: false,
          );
      }
      setState(() => _isProcessing = false);
    }
  }

  // ===========================================================================
  // UI COMPONENTS (MODERN & SOFT)
  // ===========================================================================

  void _showProcessingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => WillPopScope(
        onWillPop: () async => false, // Cegah ditutup paksa dengan tombol Back
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: _emeraldPrimary),
                const SizedBox(height: 20),
                const Text(
                  "Memverifikasi Kehadiran...",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showResultDialog({
    required String title,
    required String message,
    required bool isSuccess,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      // Ganti nama context agar tidak tabrakan dengan context dari ScannerScreen
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Icon(
          isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
          color: isSuccess ? Colors.green : Colors.red,
          size: 60,
        ),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isSuccess ? Colors.green : _emeraldPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext); // 1. Tutup pop-up Result
                if (isSuccess)
                  Navigator.pop(
                    context,
                    true,
                  ); // 2. Tutup Scanner (Gunakan parent context)
                else {
                  setState(() => _isProcessing = false);
                  controller.start();
                }
              },
              child: const Text("OK", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  void _showSecurityAlert(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.red[50],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Icon(Icons.gpp_bad_rounded, color: Colors.red, size: 60),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext); // Tutup pop-up alert
                Navigator.pop(context); // Tutup halaman Scanner
              },
              child: const Text(
                "SAYA MENGERTI",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          "Scan Presensi",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _emeraldPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_rounded),
            onPressed: () => controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_android_rounded),
            onPressed: () => controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: controller, onDetect: _onDetect),
          // Custom Overlay Painter
          CustomPaint(
            size: Size.infinite,
            painter: ScannerOverlayPainter(
              borderColor: _emeraldPrimary,
              borderRadius: 24,
              borderLength: 40,
              borderWidth: 10,
              cutOutSize: MediaQuery.of(context).size.width * 0.7,
            ),
          ),
          Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _emeraldPrimary.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  "Scan kode QR dari Admin/Atasan",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- PAINTER UNTUK OVERLAY SCANNER ---
class ScannerOverlayPainter extends CustomPainter {
  final Color borderColor;
  final double borderWidth;
  final double borderLength;
  final double borderRadius;
  final double cutOutSize;

  ScannerOverlayPainter({
    required this.borderColor,
    required this.borderWidth,
    required this.borderLength,
    required this.borderRadius,
    required this.cutOutSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double left = (size.width - cutOutSize) / 2;
    final double top = (size.height - cutOutSize) / 2;
    final double right = left + cutOutSize;
    final double bottom = top + cutOutSize;

    // Background Gelap Transparan
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, cutOutSize, cutOutSize),
          Radius.circular(borderRadius),
        ),
      )
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      backgroundPath,
      Paint()..color = Colors.black.withOpacity(0.6),
    );

    // Garis Pojok Scanner (Emerald)
    final Paint paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..strokeCap = StrokeCap.round;
    final Path path = Path();

    // Top Left
    path.moveTo(left, top + borderLength);
    path.lineTo(left, top + borderRadius);
    path.arcToPoint(
      Offset(left + borderRadius, top),
      radius: Radius.circular(borderRadius),
    );
    path.lineTo(left + borderLength, top);

    // Top Right
    path.moveTo(right - borderLength, top);
    path.lineTo(right - borderRadius, top);
    path.arcToPoint(
      Offset(right, top + borderRadius),
      radius: Radius.circular(borderRadius),
    );
    path.lineTo(right, top + borderLength);

    // Bottom Right
    path.moveTo(right, bottom - borderLength);
    path.lineTo(right, bottom - borderRadius);
    path.arcToPoint(
      Offset(right - borderRadius, bottom),
      radius: Radius.circular(borderRadius),
    );
    path.lineTo(right - borderLength, bottom);

    // Bottom Left
    path.moveTo(left + borderLength, bottom);
    path.lineTo(left + borderRadius, bottom);
    path.arcToPoint(
      Offset(left, bottom - borderRadius),
      radius: Radius.circular(borderRadius),
    );
    path.lineTo(left, bottom - borderLength);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
