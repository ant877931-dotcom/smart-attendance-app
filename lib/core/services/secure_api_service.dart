import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/core/services/error_handling_service.dart';

/// ============================================================
/// Secure API Service - Backend Proxy for API Key Security
///
/// This service replaces direct API key usage with secure backend calls
/// to prevent API key exposure in the client application.
/// ============================================================
class SecureApiService {
  // Singleton
  static final SecureApiService _instance = SecureApiService._internal();
  factory SecureApiService() => _instance;
  SecureApiService._internal();

  SupabaseClient? _supabase;
  ErrorHandlingService? _errorHandler;

  /// Initialize Supabase client (call after Flutter binding)
  void initialize() {
    _supabase = Supabase.instance.client;
    _errorHandler = ErrorHandlingService();
  }

  /// Check if error is a network error
  static bool isNetworkError(Object? error) {
    if (error == null) return false;
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('connection') ||
        errorStr.contains('socket') ||
        errorStr.contains('network') ||
        errorStr.contains('timeout');
  }

  /// Check if error is a timeout error
  static bool isTimeoutError(Object? error) {
    if (error == null) return false;
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('timeout') ||
        errorStr.contains('timed out') ||
        errorStr.contains('request timeout');
  }

  /// Check if HTTP status code indicates server error
  static bool isServerError(int statusCode) {
    return statusCode >= 500 && statusCode < 600;
  }

  /// Check if HTTP status code indicates client error
  static bool isClientError(int statusCode) {
    return statusCode >= 400 && statusCode < 500;
  }

  /// Get user-friendly error message
  static String getUserFriendlyMessage(String errorType) {
    final errorLower = errorType.toLowerCase();

    if (errorLower.contains('network') || errorLower.contains('connection')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
    }
    if (errorLower.contains('timeout')) {
      return 'Permintaan melebihi batas waktu. Silakan coba lagi.';
    }
    if (errorLower.contains('unauthorized') || errorLower.contains('auth')) {
      return 'Sesi berakhir. Silakan login ulang.';
    }
    if (errorLower.contains('forbidden') || errorLower.contains('permission')) {
      return 'Izin akses ditolak. Hubungi administrator.';
    }
    if (errorLower.contains('not found')) {
      return 'Data tidak ditemukan.';
    }
    if (errorLower.contains('server') || errorLower.contains('internal')) {
      return 'Server sedang sibuk. Silakan coba lagi nanti.';
    }

    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  /// Check if error is retriable
  static bool isRetriableError(String errorType) {
    final errorLower = errorType.toLowerCase();

    // Network errors are retriable
    if (errorLower.contains('network') ||
        errorLower.contains('connection') ||
        errorLower.contains('timeout')) {
      return true;
    }

    // Server errors are retriable
    if (errorLower.contains('server') ||
        errorLower.contains('503') ||
        errorLower.contains('502') ||
        errorLower.contains('429')) {
      return true;
    }

    // Auth and client errors are not retriable
    if (errorLower.contains('unauthorized') ||
        errorLower.contains('forbidden') ||
        errorLower.contains('404') ||
        errorLower.contains('400')) {
      return false;
    }

    return true;
  }

  /// Validate URL format
  static bool validateUrl(String url) {
    if (url.isEmpty) return false;

    try {
      final uri = Uri.parse(url);
      return uri.isScheme('http') || uri.isScheme('https');
    } catch (e) {
      return false;
    }
  }

  /// Sanitize sensitive data from response
  static String sanitizeResponse(String response) {
    if (response.isEmpty) return response;

    try {
      final dynamic data = jsonDecode(response);
      if (data is Map<String, dynamic>) {
        final Map<String, dynamic> sanitized = _sanitizeObject(data);
        return jsonEncode(sanitized);
      } else if (data is List) {
        final sanitizedList = data.map((item) {
          if (item is Map<String, dynamic>) {
            return _sanitizeObject(item);
          }
          return item;
        }).toList();
        return jsonEncode(sanitizedList);
      }
      return response;
    } catch (e) {
      // If not JSON, return as is
      return response;
    }
  }

  /// Recursively sanitize object
  static Map<String, dynamic> _sanitizeObject(Map<String, dynamic> obj) {
    final Map<String, dynamic> result = {};

    for (final entry in obj.entries) {
      final key = entry.key.toLowerCase();
      final value = entry.value;

      // Check if key contains sensitive information
      if (_isSensitiveKey(key)) {
        result[entry.key] = '***';
      } else if (value is Map<String, dynamic>) {
        result[entry.key] = _sanitizeObject(value);
      } else if (value is List) {
        result[entry.key] = value.map((item) {
          if (item is Map<String, dynamic>) {
            return _sanitizeObject(item);
          }
          return item;
        }).toList();
      } else {
        result[entry.key] = value;
      }
    }

    return result;
  }

  /// Check if key contains sensitive information
  static bool _isSensitiveKey(String key) {
    final sensitivePatterns = [
      'token',
      'password',
      'secret',
      'key',
      'credential',
      'auth',
      'session',
      'api_key',
      'private',
      'secret_key',
    ];

    return sensitivePatterns.any((pattern) => key.contains(pattern));
  }

  /// Log API call details
  void logApiCall({
    required String method,
    required String url,
    required int statusCode,
    required int duration,
  }) {
    debugPrint(
      'API Call: $method $url - Status: $statusCode - Duration: ${duration}ms',
    );
  }

  /// Execute AI chat request through secure backend
  Future<List<Map<String, dynamic>>?> executeAiQuery({
    required String userQuestion,
    required String contextPrompt,
  }) async {
    if (_supabase == null) {
      return [
        {'error': 'Service not initialized. Call initialize() first.'},
      ];
    }

    try {
      final user = _supabase!.auth.currentUser;
      if (user == null) {
        return [
          {'error': 'Sesi berakhir. Silakan login kembali.'},
        ];
      }

      // Call Supabase Edge Function instead of direct API
      final response = await _supabase!.functions.invoke(
        'ai-chat-proxy',
        body: {
          'user_question': userQuestion,
          'context_prompt': contextPrompt,
          'user_id': user.id,
        },
      );

      // Check for errors in the response data
      if (response.data is Map<String, dynamic>) {
        final responseData = response.data as Map<String, dynamic>;
        if (responseData['error'] != null) {
          debugPrint('AI Proxy Error: ${responseData['error']}');
          return [
            {'error': 'Gagal terhubung ke asisten AI. Coba lagi nanti.'},
          ];
        }
      }

      final result = response.data;
      if (result == null) {
        return [
          {'error': 'Respons AI tidak valid.'},
        ];
      }

      return _parseAiResponse(result);
    } catch (e) {
      debugPrint('Secure API Error: $e');
      _errorHandler?.logError(
        'SecureApiService.executeAiQuery',
        e.toString(),
        1,
      );
      return [
        {'error': 'Terjadi kesalahan sistem. Hubungi administrator.'},
      ];
    }
  }

  /// Execute SQL query through secure backend with validation
  Future<dynamic> executeSecureSql({
    required String sqlQuery,
    required String userRole,
    required String userId,
  }) async {
    if (_supabase == null) {
      return [
        {'error': 'Service not initialized. Call initialize() first.'},
      ];
    }

    try {
      // Validate SQL query before execution
      final validation = await _validateSqlQuery(sqlQuery, userRole);
      if (!validation.isValid) {
        return [
          {'error': validation.errorMessage},
        ];
      }

      final response = await _supabase!.functions.invoke(
        'sql-executor',
        body: {
          'query': sqlQuery,
          'user_role': userRole,
          'user_id': userId,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      // Check for errors in the response data
      if (response.data is Map<String, dynamic>) {
        final responseData = response.data as Map<String, dynamic>;
        if (responseData['error'] != null) {
          debugPrint('SQL Executor Error: ${responseData['error']}');
          return [
            {'error': 'Query SQL tidak valid atau tidak diizinkan.'},
          ];
        }
      }

      return response.data;
    } catch (e) {
      debugPrint('Secure SQL Error: $e');
      _errorHandler?.logError(
        'SecureApiService.executeSecureSql',
        e.toString(),
        1,
      );
      return [
        {'error': 'Gagal mengeksekusi query. Periksa sintaks SQL.'},
      ];
    }
  }

  /// Validate SQL query for security
  Future<_SqlValidation> _validateSqlQuery(
    String query,
    String userRole,
  ) async {
    final String cleanQuery = query
        .replaceAll('```sql', '')
        .replaceAll('```', '')
        .trim()
        .toLowerCase();

    // Block dangerous SQL commands
    final dangerousCommands = [
      'drop',
      'delete',
      'truncate',
      'alter',
      'create',
      'insert',
      'update',
      'grant',
      'revoke',
      'shutdown',
      'kill',
      'load_file',
      'into outfile',
    ];

    for (final command in dangerousCommands) {
      if (cleanQuery.contains(command)) {
        return _SqlValidation(
          isValid: false,
          errorMessage:
              'Query SQL mengandung perintah berbahaya yang tidak diizinkan.',
        );
      }
    }

    // Allow only SELECT queries with specific table restrictions
    if (!cleanQuery.startsWith('select')) {
      return _SqlValidation(
        isValid: false,
        errorMessage: 'Hanya query SELECT yang diizinkan.',
      );
    }

    // Validate table access based on user role
    final allowedTables = _getAllowedTables(userRole);
    final tablePattern = RegExp(
      r'from\s+(\w+)|join\s+(\w+)',
      caseSensitive: false,
    );
    final matches = tablePattern.allMatches(cleanQuery);

    for (final match in matches) {
      final tableName = match.group(1) ?? match.group(2);
      if (tableName != null &&
          !allowedTables.contains(tableName.toLowerCase())) {
        return _SqlValidation(
          isValid: false,
          errorMessage:
              'Akses ke tabel $tableName tidak diizinkan untuk role Anda.',
        );
      }
    }

    return _SqlValidation(isValid: true);
  }

  /// Get allowed tables based on user role
  List<String> _getAllowedTables(String userRole) {
    switch (userRole.toLowerCase()) {
      case 'super_admin':
        return [
          'attendance',
          'user_profiles',
          'activities',
          'groups',
          'teams',
          'sub_teams',
          'leave_requests',
        ];
      case 'admin':
        return [
          'attendance',
          'user_profiles',
          'activities',
          'groups',
          'teams',
          'sub_teams',
        ];
      case 'division_head':
      case 'group_head':
        return ['attendance', 'user_profiles', 'activities'];
      case 'team_lead':
        return ['attendance', 'user_profiles'];
      case 'employee':
        return ['attendance', 'user_profiles'];
      default:
        return ['attendance'];
    }
  }

  /// Parse AI response safely
  List<Map<String, dynamic>> _parseAiResponse(dynamic data) {
    try {
      if (data is Map<String, dynamic>) {
        final List<Map<String, dynamic>> result = [];

        // Add explanation if exists
        if (data['explanation'] != null) {
          result.add({
            'EXPLANATION': data['explanation'],
            'DIAGRAM_CODE': data['mermaid_diagram'] ?? '',
          });
        }

        // Add query results if exists
        if (data['query_results'] is List) {
          final List<dynamic> queryResults = data['query_results'];
          result.addAll(
            queryResults
                .map((item) => Map<String, dynamic>.from(item))
                .toList(),
          );
        }

        return result.isNotEmpty
            ? result
            : [
                {'error': 'Respons AI tidak mengandung data yang valid.'},
              ];
      }

      return [
        {'error': 'Format respons AI tidak valid.'},
      ];
    } catch (e) {
      debugPrint('Parse AI Response Error: $e');
      return [
        {'error': 'Gagal memproses respons AI.'},
      ];
    }
  }
}

/// SQL Validation Result
class _SqlValidation {
  final bool isValid;
  final String? errorMessage;

  _SqlValidation({required this.isValid, this.errorMessage});
}

// Global instance
final secureApiService = SecureApiService();
