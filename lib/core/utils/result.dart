/// ============================================================
/// Result Class - For better service response handling
/// ============================================================
sealed class Result<T> {
  const Result();

  /// Create a success result
  factory Result.success(T data) = Success<T>;

  /// Create a failure result
  factory Result.failure(AppException exception) = Failure<T>;

  /// Create a failure result from error message string
  static Result<T> failureMsg<T>(String message) =>
      Failure<T>(AppException(message: message));

  /// Create a failure result from any error value
  static Result<T> fail<T>(dynamic error) {
    if (error is AppException) {
      return Failure<T>(error);
    } else if (error is String) {
      return Failure<T>(AppException(message: error));
    } else {
      return Failure<T>(AppException(message: error.toString()));
    }
  }

  /// Execute an async operation and return a Result
  static Future<Result<T>> execute<T>({
    required Future<T> Function() operation,
    required String operationName,
  }) async {
    try {
      final data = await operation();
      return Result.success(data);
    } catch (e, stackTrace) {
      final message = e.toString();
      return Failure<T>(
        AppException(
          message: '$operationName failed: $message',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Check if result is success
  bool get isSuccess => this is Success<T>;

  /// Check if result is failure
  bool get isFailure => this is Failure<T>;

  /// Get data if success, throws if failure
  T get data {
    if (this is Success<T>) {
      return (this as Success<T>).value;
    }
    throw Exception('Cannot get data from failure result');
  }

  /// Get exception if failure, throws if success
  AppException get exception {
    if (this is Failure<T>) {
      return (this as Failure<T>).exception;
    }
    throw Exception('Cannot get exception from success result');
  }

  /// Get error message if failure, returns null if success
  String? get error {
    if (this is Failure<T>) {
      return (this as Failure<T>).exception.message;
    }
    return null;
  }

  /// Map over the result
  Result<R> map<R>(R Function(T data) mapper) {
    if (this is Success<T>) {
      return Result.success(mapper((this as Success<T>).value));
    }
    return Result.failure((this as Failure<T>).exception);
  }

  /// Fold result to single value
  R fold<R>(
    R Function(AppException err) onFailure,
    R Function(T data) onSuccess,
  ) {
    if (this is Success<T>) {
      return onSuccess((this as Success<T>).value);
    }
    return onFailure((this as Failure<T>).exception);
  }
}

/// Success state
final class Success<T> extends Result<T> {
  final T value;
  const Success(this.value);
}

/// Failure state
final class Failure<T> extends Result<T> {
  final AppException exception;
  const Failure(this.exception);
}

/// ============================================================
/// App Exception - Custom exception class
/// ============================================================
class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;

  const AppException({
    required this.message,
    this.code,
    this.originalError,
    this.stackTrace,
  });

  /// Network related exceptions
  factory AppException.network([String? message]) => AppException(
    message: message ?? 'Terjadi masalah dengan koneksi internet',
    code: 'NETWORK_ERROR',
  );

  /// Authentication related exceptions
  factory AppException.auth([String? message]) => AppException(
    message: message ?? 'Terjadi masalah dengan autentikasi',
    code: 'AUTH_ERROR',
  );

  /// Database related exceptions
  factory AppException.database([String? message]) => AppException(
    message: message ?? 'Terjadi masalah dengan database',
    code: 'DATABASE_ERROR',
  );

  /// Validation related exceptions
  factory AppException.validation(String message) =>
      AppException(message: message, code: 'VALIDATION_ERROR');

  /// Permission related exceptions
  factory AppException.permission([String? message]) => AppException(
    message: message ?? 'Anda tidak memiliki izin untuk melakukan aksi ini',
    code: 'PERMISSION_ERROR',
  );

  /// Not found exceptions
  factory AppException.notFound([String? message]) => AppException(
    message: message ?? 'Data tidak ditemukan',
    code: 'NOT_FOUND',
  );

  /// Server related exceptions
  factory AppException.server([String? message]) => AppException(
    message: message ?? 'Terjadi masalah dengan server',
    code: 'SERVER_ERROR',
  );

  /// Unknown exceptions
  factory AppException.unknown([dynamic error]) => AppException(
    message: 'Terjadi kesalahan yang tidak diketahui',
    code: 'UNKNOWN_ERROR',
    originalError: error,
  );

  @override
  String toString() => 'AppException: $message (code: $code)';
}
