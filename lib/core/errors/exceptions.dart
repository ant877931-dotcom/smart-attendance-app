/// ============================================================
/// CUSTOM EXCEPTIONS
///
/// Comprehensive exception handling for Smart Attendance
/// ============================================================

// Base exception class
abstract class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;
  final DateTime timestamp;

  AppException({
    required this.message,
    this.code,
    this.originalError,
    this.stackTrace,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() => 'AppException: $message (code: $code)';
}

// ==================== AUTHENTICATION EXCEPTIONS ====================

class AuthException extends AppException {
  AuthException({
    required super.message,
    super.code = 'AUTH_ERROR',
    super.originalError,
    super.stackTrace,
  });
}

class InvalidCredentialsException extends AuthException {
  InvalidCredentialsException({
    super.message = 'Email atau password salah',
    super.code = 'INVALID_CREDENTIALS',
  });
}

class TokenExpiredException extends AuthException {
  TokenExpiredException({
    super.message = 'Sesi telah berakhir. Silakan login ulang',
    super.code = 'TOKEN_EXPIRED',
  });
}

class BiometricNotAvailableException extends AuthException {
  BiometricNotAvailableException({
    super.message = 'Fitur biometrik tidak tersedia di perangkat ini',
    super.code = 'BIOMETRIC_NOT_AVAILABLE',
  });
}

class BiometricFailedException extends AuthException {
  BiometricFailedException({
    super.message = 'Verifikasi biometrik gagal. Silakan coba lagi',
    super.code = 'BIOMETRIC_FAILED',
  });
}

class AccountLockedException extends AuthException {
  final Duration lockoutDuration;
  final int minutesRemaining;

  AccountLockedException({
    required this.lockoutDuration,
    String? message,
    super.code = 'ACCOUNT_LOCKED',
  }) : minutesRemaining = lockoutDuration.inMinutes,
       super(message: message ?? 'Akun terkunci');
}

class PasswordTooWeakException extends AuthException {
  PasswordTooWeakException({
    super.message =
        'Password terlalu lemah. Gunakan minimal 8 karakter dengan kombinasi huruf besar, kecil, angka, dan simbol',
    super.code = 'PASSWORD_TOO_WEAK',
  });
}

// ==================== NETWORK EXCEPTIONS ====================

class NetworkException extends AppException {
  NetworkException({
    required super.message,
    super.code = 'NETWORK_ERROR',
    super.originalError,
  });
}

class NoInternetException extends NetworkException {
  NoInternetException({
    super.message =
        'Tidak ada koneksi internet. Data akan disimpan secara lokal.',
    super.code = 'NO_INTERNET',
  });
}

class TimeoutException extends NetworkException {
  TimeoutException({
    super.message = 'Permintaan timeout. Silakan coba lagi.',
    super.code = 'TIMEOUT',
  });
}

class ServerException extends NetworkException {
  final int? statusCode;

  ServerException({
    required super.message,
    this.statusCode,
    super.code = 'SERVER_ERROR',
  });
}

// ==================== DATABASE EXCEPTIONS ====================

class DatabaseException extends AppException {
  DatabaseException({
    required super.message,
    super.code = 'DATABASE_ERROR',
    super.originalError,
  });
}

class RecordNotFoundException extends DatabaseException {
  RecordNotFoundException({
    super.message = 'Data tidak ditemukan',
    super.code = 'RECORD_NOT_FOUND',
  });
}

class DuplicateRecordException extends DatabaseException {
  DuplicateRecordException({
    super.message = 'Data sudah ada',
    super.code = 'DUPLICATE_RECORD',
  });
}

class PermissionDeniedException extends DatabaseException {
  PermissionDeniedException({
    super.message = 'Anda tidak memiliki izin untuk melakukan operasi ini',
    super.code = 'PERMISSION_DENIED',
  });
}

// ==================== LOCATION EXCEPTIONS ====================

class LocationException extends AppException {
  LocationException({required super.message, super.code = 'LOCATION_ERROR'});
}

class LocationServiceDisabledException extends LocationException {
  LocationServiceDisabledException({
    super.message = 'Layanan lokasi dinonaktifkan. Mohon aktifkan GPS.',
    super.code = 'LOCATION_SERVICE_DISABLED',
  });
}

class LocationPermissionDeniedException extends LocationException {
  LocationPermissionDeniedException({
    super.message = 'Izin lokasi ditolak. Mohon izinkan akses lokasi.',
    super.code = 'LOCATION_PERMISSION_DENIED',
  });
}

class FakeLocationDetectedException extends LocationException {
  FakeLocationDetectedException({
    super.message = 'Lokasi palsu terdeteksi! Matikan aplikasi fake GPS.',
    super.code = 'FAKE_LOCATION_DETECTED',
  });
}

class OutsideGeofenceException extends LocationException {
  final double distance;
  final double allowedRadius;

  OutsideGeofenceException({
    required this.distance,
    required this.allowedRadius,
    super.code = 'OUTSIDE_GEOFENCE',
  }) : super(message: 'Anda berada di luar area absensi');

  String get formattedMessage =>
      'Anda berada di luar area absensi (${distance.toStringAsFixed(0)}m dari lokasi)';
}

// ==================== ATTENDANCE EXCEPTIONS ====================

class AttendanceException extends AppException {
  AttendanceException({
    required super.message,
    super.code = 'ATTENDANCE_ERROR',
  });
}

class AlreadyCheckedInException extends AttendanceException {
  AlreadyCheckedInException({
    super.message = 'Anda sudah melakukan absensi untuk kegiatan ini',
    super.code = 'ALREADY_CHECKED_IN',
  });
}

class InvalidQRCodeException extends AttendanceException {
  InvalidQRCodeException({
    super.message = 'QR Code tidak valid atau sudah kedaluwarsa',
    super.code = 'INVALID_QR_CODE',
  });
}

class ActivityNotFoundException extends AttendanceException {
  ActivityNotFoundException({
    super.message = ' Kegiatan tidak ditemukan',
    super.code = 'ACTIVITY_NOT_FOUND',
  });
}

// ==================== VALIDATION EXCEPTIONS ====================

class ValidationException extends AppException {
  final Map<String, String>? fieldErrors;

  ValidationException({
    required super.message,
    this.fieldErrors,
    super.code = 'VALIDATION_ERROR',
  });
}

// ==================== STORAGE EXCEPTIONS ====================

class StorageException extends AppException {
  StorageException({required super.message, super.code = 'STORAGE_ERROR'});
}

class SecureStorageException extends StorageException {
  SecureStorageException({
    super.message = 'Gagal mengakses secure storage',
    super.code = 'SECURE_STORAGE_ERROR',
  });
}

// ==================== FACE RECOGNITION EXCEPTIONS ====================

class FaceRecognitionException extends AppException {
  FaceRecognitionException({
    required super.message,
    super.code = 'FACE_RECOGNITION_ERROR',
  });
}

class NoFaceDetectedException extends FaceRecognitionException {
  NoFaceDetectedException({
    super.message =
        'Tidak ada wajah terdeteksi. Pastikan wajah terlihat jelas.',
    super.code = 'NO_FACE_DETECTED',
  });
}

class MultipleFacesDetectedException extends FaceRecognitionException {
  MultipleFacesDetectedException({
    super.message =
        'Multiple wajah terdeteksi. Hanya satu wajah yang diperbolehkan.',
    super.code = 'MULTIPLE_FACES_DETECTED',
  });
}

class LivenessCheckFailedException extends FaceRecognitionException {
  LivenessCheckFailedException({
    super.message = 'Verifikasi liveness gagal. Pastikan Anda manusia nyata.',
    super.code = 'LIVENESS_CHECK_FAILED',
  });
}

class FaceNotMatchedException extends FaceRecognitionException {
  FaceNotMatchedException({
    super.message = 'Wajah tidak cocok dengan data yang terdaftar',
    super.code = 'FACE_NOT_MATCHED',
  });
}

// ==================== UTILITY FUNCTIONS ====================

/// Convert exception to user-friendly message
String getFriendlyErrorMessage(AppException exception) {
  switch (exception.code) {
    // Auth
    case 'INVALID_CREDENTIALS':
      return 'Email atau password yang Anda masukkan salah. Silakan periksa kembali.';
    case 'TOKEN_EXPIRED':
      return 'Sesi Anda telah berakhir. Silakan login kembali.';
    case 'ACCOUNT_LOCKED':
      return exception.message;
    case 'BIOMETRIC_NOT_AVAILABLE':
      return 'Perangkat Anda tidak mendukung fitur sidik jari atau wajah.';
    case 'BIOMETRIC_FAILED':
      return 'Verifikasi biometrik gagal. Silakan coba lagi atau gunakan password.';

    // Network
    case 'NO_INTERNET':
      return 'Tidak ada koneksi internet. Data akan disimpan dan disinkronkan nanti.';
    case 'TIMEOUT':
      return 'Permintaan terlalu lama. Silakan coba lagi.';
    case 'SERVER_ERROR':
      return 'Server sedang sibuk. Silakan coba beberapa saat lagi.';

    // Location
    case 'LOCATION_SERVICE_DISABLED':
      return 'GPS dinonaktifkan. Mohon aktifkan untuk melakukan absensi.';
    case 'LOCATION_PERMISSION_DENIED':
      return 'Izin lokasi diperlukan untuk melakukan absensi.';
    case 'FAKE_LOCATION_DETECTED':
      return 'Sistem mendeteksi lokasi palsu. Matikan aplikasi fake GPS.';
    case 'OUTSIDE_GEOFENCE':
      return 'Anda terlalu jauh dari lokasi absensi.';

    // Attendance
    case 'ALREADY_CHECKED_IN':
      return 'Anda sudah absen untuk kegiatan ini.';
    case 'INVALID_QR_CODE':
      return 'QR Code tidak valid. Silakan pindai ulang.';
    case 'ACTIVITY_NOT_FOUND':
      return 'Tidak dapat menemukan kegiatan.';

    // Validation
    case 'VALIDATION_ERROR':
      return 'Mohon periksa kembali data yang Anda masukkan.';

    // Default
    default:
      return exception.message;
  }
}

/// Check if error is retryable
bool isRetryable(AppException exception) {
  return [
    'NETWORK_ERROR',
    'NO_INTERNET',
    'TIMEOUT',
    'SERVER_ERROR',
  ].contains(exception.code);
}
