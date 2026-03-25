import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================================
/// Error Handling & Retry Service
///
/// Features:
/// - Global error handling
/// - Automatic retry with exponential backoff
/// - Error logging
/// - User-friendly error messages
/// ============================================================
class ErrorHandlingService {
  static final ErrorHandlingService _instance =
      ErrorHandlingService._internal();
  factory ErrorHandlingService() => _instance;
  ErrorHandlingService._internal();

  // Retry configuration
  static const int _maxRetries = 3;
  static const Duration _initialRetryDelay = Duration(seconds: 1);
  static const Duration _maxRetryDelay = Duration(seconds: 30);

  // Error log storage
  final List<ErrorLog> _errorLogs = [];
  static const int _maxLogSize = 100;

  /// Execute with automatic retry
  Future<T?> executeWithRetry<T>({
    required Future<T?> Function() operation,
    String? operationName,
    int? maxRetries,
    bool showDebugLog = true,
  }) async {
    int attempt = 0;
    Duration delay = _initialRetryDelay;
    final retries = maxRetries ?? _maxRetries;

    while (attempt < retries) {
      try {
        final result = await operation();

        if (showDebugLog && attempt > 0) {
          debugPrint(
            "✅ Operation succeeded after $attempt retries: $operationName",
          );
        }

        return result;
      } catch (e) {
        attempt++;

        // Log the error
        logError(operationName ?? 'Unknown Operation', e.toString(), attempt);

        if (attempt >= retries) {
          debugPrint(
            "❌ Operation failed after $retries attempts: $operationName",
          );
          rethrow;
        }

        // Exponential backoff
        if (showDebugLog) {
          debugPrint(
            "⚠️ Attempt $attempt failed, retrying in ${delay.inSeconds}s: $operationName",
          );
        }

        await Future.delayed(delay);

        // Increase delay for next attempt (exponential backoff)
        delay = Duration(
          milliseconds: (delay.inMilliseconds * 2).clamp(
            0,
            _maxRetryDelay.inMilliseconds,
          ),
        );
      }
    }

    return null;
  }

  /// Execute with fallback
  Future<T?> executeWithFallback<T>({
    required Future<T?> Function() primaryOperation,
    required Future<T?> Function() fallbackOperation,
    String? operationName,
    bool showDebugLog = true,
  }) async {
    try {
      return await executeWithRetry(
        operation: primaryOperation,
        operationName: operationName ?? 'Primary Operation',
        showDebugLog: showDebugLog,
      );
    } catch (e) {
      // Try fallback
      if (showDebugLog) {
        debugPrint(
          "🔄 Primary operation failed, trying fallback: $operationName",
        );
      }

      try {
        return await fallbackOperation();
      } catch (fallbackError) {
        debugPrint("❌ Both primary and fallback failed: $operationName");
        logError(
          'Fallback: ${operationName ?? "Unknown"}',
          fallbackError.toString(),
          1,
        );
        return null;
      }
    }
  }

  /// HTTP request with retry
  Future<http.Response?> httpRequestWithRetry({
    required Future<http.Response> Function() request,
    String? url,
    int? maxRetries,
    bool showDebugLog = true,
  }) async {
    return executeWithRetry(
      operation: request,
      operationName: 'HTTP: ${url ?? "Request"}',
      maxRetries: maxRetries ?? _maxRetries,
      showDebugLog: showDebugLog,
    );
  }

  /// Log an error
  void logError(String operation, String error, [int attempt = 1]) {
    final log = ErrorLog(
      timestamp: DateTime.now(),
      operation: operation,
      error: error,
      attempt: attempt,
    );

    _errorLogs.insert(0, log);

    // Keep only last N logs
    if (_errorLogs.length > _maxLogSize) {
      _errorLogs.removeRange(_maxLogSize, _errorLogs.length);
    }

    // Also save to persistent storage
    _saveErrorLogs();
  }

  /// Get error logs
  List<ErrorLog> getErrorLogs() => List.unmodifiable(_errorLogs);

  /// Clear error logs
  void clearErrorLogs() {
    _errorLogs.clear();
    _clearSavedErrorLogs();
  }

  /// Get recent errors by operation
  List<ErrorLog> getErrorsByOperation(String operation) {
    return _errorLogs.where((log) => log.operation == operation).toList();
  }

  /// Get error statistics
  Map<String, int> getErrorStats() {
    final stats = <String, int>{};
    for (final log in _errorLogs) {
      final key = '${log.operation}:${log.error}';
      stats[key] = (stats[key] ?? 0) + 1;
    }
    return stats;
  }

  /// Save error logs to persistent storage
  Future<void> _saveErrorLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final logsJson = _errorLogs.map((log) => log.toJson()).toList();
      await prefs.setString('error_logs', logsJson.toString());
    } catch (e) {
      debugPrint("Error saving error logs: $e");
    }
  }

  /// Load error logs from persistent storage
  Future<void> _loadErrorLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final logsString = prefs.getString('error_logs');
      if (logsString != null) {
        // Parse logs - simplified for now
        debugPrint("Loaded error logs from storage");
      }
    } catch (e) {
      debugPrint("Error loading error logs: $e");
    }
  }

  /// Clear saved error logs
  Future<void> _clearSavedErrorLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('error_logs');
    } catch (e) {
      debugPrint("Error clearing saved error logs: $e");
    }
  }

  /// Get user-friendly error message
  String getUserFriendlyMessage(String error) {
    final lowerError = error.toLowerCase();

    if (lowerError.contains('network') || lowerError.contains('connection')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
    }

    if (lowerError.contains('timeout')) {
      return 'Permintaan melebihi batas waktu. Silakan coba lagi.';
    }

    if (lowerError.contains('auth') || lowerError.contains('unauthorized')) {
      return 'Sesi berakhir. Silakan login ulang.';
    }

    if (lowerError.contains('permission')) {
      return 'Izin akses ditolak. Hubungi administrator.';
    }

    if (lowerError.contains('not found')) {
      return 'Data tidak ditemukan.';
    }

    if (lowerError.contains('server') || lowerError.contains('500')) {
      return 'Server sedang sibuk. Silakan coba lagi nanti.';
    }

    // Default message
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  /// Check if error is retriable
  bool isRetriableError(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    return errorStr.contains('network') ||
        errorStr.contains('timeout') ||
        errorStr.contains('connection') ||
        errorStr.contains('503') ||
        errorStr.contains('502') ||
        errorStr.contains('429'); // Too many requests
  }
}

/// Error log model
class ErrorLog {
  final DateTime timestamp;
  final String operation;
  final String error;
  final int attempt;

  ErrorLog({
    required this.timestamp,
    required this.operation,
    required this.error,
    required this.attempt,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'operation': operation,
    'error': error,
    'attempt': attempt,
  };

  @override
  String toString() {
    return '[${timestamp.toIso8601String()}] $operation (Attempt $attempt): $error';
  }
}

/// Result wrapper with error handling
class Result<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  Result.success(this.data) : error = null, isSuccess = true;

  Result.failure(this.error) : data = null, isSuccess = false;

  /// Execute operation and wrap result
  static Future<Result<T>> execute<T>({
    required Future<T?> Function() operation,
    String? operationName,
  }) async {
    try {
      final data = await ErrorHandlingService().executeWithRetry(
        operation: operation,
        operationName: operationName,
      );
      return Result.success(data as T);
    } catch (e) {
      return Result.failure(e.toString());
    }
  }

  /// Map result to another type
  Result<R> map<R>(R Function(T data) mapper) {
    if (isSuccess && data != null) {
      return Result.success(mapper(data as T));
    }
    return Result.failure(error);
  }

  /// Get data or default
  T getOrElse(T defaultValue) {
    return data as T? ?? defaultValue;
  }

  /// Get data or null
  T? getOrNull() => data as T?;
}
