import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/services/face_recognition_service.dart';

void main() {
  // Test the data classes without initializing the service
  // (Service requires Supabase which needs platform initialization)

  group('LivenessResult Tests', () {
    test('should create LivenessResult with correct values', () {
      final result = LivenessResult(
        isLive: true,
        confidence: 0.9,
        reason: 'Wajah valid',
      );

      expect(result.isLive, true);
      expect(result.confidence, 0.9);
      expect(result.reason, 'Wajah valid');
    });

    test('should handle false liveness result', () {
      final result = LivenessResult(
        isLive: false,
        confidence: 0.0,
        reason: 'Tidak ada wajah terdeteksi',
      );

      expect(result.isLive, false);
      expect(result.confidence, 0.0);
      expect(result.reason, 'Tidak ada wajah terdeteksi');
    });

    test('should handle multiple faces detected', () {
      final result = LivenessResult(
        isLive: false,
        confidence: 0.0,
        reason: 'Multiple faces detected',
      );

      expect(result.isLive, false);
      expect(result.reason, 'Multiple faces detected');
    });

    test('should handle small face', () {
      final result = LivenessResult(
        isLive: false,
        confidence: 0.3,
        reason: 'Wajah terlalu kecil',
      );

      expect(result.isLive, false);
      expect(result.reason, 'Wajah terlalu kecil');
    });
  });

  group('FaceVerificationResult Tests', () {
    test('should create FaceVerificationResult with correct values', () {
      final result = FaceVerificationResult(
        isVerified: true,
        confidence: 0.85,
        message: 'Verifikasi wajah berhasil',
      );

      expect(result.isVerified, true);
      expect(result.confidence, 0.85);
      expect(result.message, 'Verifikasi wajah berhasil');
    });

    test('should handle failed verification - no template', () {
      final result = FaceVerificationResult(
        isVerified: false,
        confidence: 0.0,
        message: 'Belum ada face template terdaftar',
      );

      expect(result.isVerified, false);
      expect(result.confidence, 0.0);
      expect(result.message, 'Belum ada face template terdaftar');
    });

    test('should handle liveness failure', () {
      final result = FaceVerificationResult(
        isVerified: false,
        confidence: 0.4,
        message: 'Liveness check failed: Mata tertutup',
      );

      expect(result.isVerified, false);
      expect(result.message, contains('Liveness check failed'));
    });

    test('should handle error case', () {
      final result = FaceVerificationResult(
        isVerified: false,
        confidence: 0.0,
        message: 'Error: Camera not available',
      );

      expect(result.isVerified, false);
      expect(result.message, contains('Error'));
    });
  });
}
