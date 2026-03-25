import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Third-party API Service
///
/// Features:
/// - External API integrations
/// - Webhook support
/// - Data export/import
/// - API key management
/// - Rate limiting
/// ============================================================
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // API Configuration
  String? _apiBaseUrl;
  String? _apiKey;

  // Rate limiting
  final Map<String, DateTime> _rateLimitCache = {};
  static const int _rateLimitRequests = 10;
  static const Duration _rateLimitWindow = Duration(minutes: 1);

  /// Initialize API service with configuration
  void initialize({String? baseUrl, String? apiKey}) {
    _apiBaseUrl = baseUrl;
    _apiKey = apiKey;
    debugPrint("API Service initialized");
  }

  /// Check if API is configured
  bool get isConfigured => _apiBaseUrl != null && _apiKey != null;

  // =========================================================================
  // WEBHOOK MANAGEMENT
  // =========================================================================

  /// Register a webhook
  Future<bool> registerWebhook({
    required String url,
    required String event,
    String? secret,
  }) async {
    try {
      await _supabase.from('webhooks').insert({
        'url': url,
        'event': event,
        'secret': secret,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint("Error registering webhook: $e");
      return false;
    }
  }

  /// Get all registered webhooks
  Future<List<Map<String, dynamic>>> getWebhooks() async {
    try {
      final response = await _supabase
          .from('webhooks')
          .select('*')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error getting webhooks: $e");
      return [];
    }
  }

  /// Delete a webhook
  Future<bool> deleteWebhook(int webhookId) async {
    try {
      await _supabase.from('webhooks').delete().eq('id', webhookId);
      return true;
    } catch (e) {
      debugPrint("Error deleting webhook: $e");
      return false;
    }
  }

  /// Trigger a webhook manually
  Future<bool> triggerWebhook({
    required int webhookId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      // Get webhook details
      final webhook = await _supabase
          .from('webhooks')
          .select('*')
          .eq('id', webhookId)
          .maybeSingle();

      if (webhook == null) return false;

      // Send webhook request
      final response = await http.post(
        Uri.parse(webhook['url']),
        headers: {
          'Content-Type': 'application/json',
          if (webhook['secret'] != null) 'X-Webhook-Secret': webhook['secret'],
        },
        body: jsonEncode(payload),
      );

      // Log the webhook call
      await _supabase.from('webhook_logs').insert({
        'webhook_id': webhookId,
        'status_code': response.statusCode,
        'response_body': response.body,
        'triggered_at': DateTime.now().toIso8601String(),
      });

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      debugPrint("Error triggering webhook: $e");
      return false;
    }
  }

  // =========================================================================
  // EXTERNAL API CALLS
  // =========================================================================

  /// Make an authenticated API call
  Future<ApiResponse> callApi({
    required String endpoint,
    required String method,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    // Check rate limit
    if (!_checkRateLimit(endpoint)) {
      return ApiResponse(
        success: false,
        statusCode: 429,
        message: "Rate limit exceeded",
        data: null,
      );
    }

    if (!isConfigured) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        message: "API not configured",
        data: null,
      );
    }

    try {
      final url = Uri.parse('$_apiBaseUrl$endpoint');

      http.Response response;

      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(url, headers: _buildHeaders(headers));
          break;
        case 'POST':
          response = await http.post(
            url,
            headers: _buildHeaders(headers),
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'PUT':
          response = await http.put(
            url,
            headers: _buildHeaders(headers),
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'DELETE':
          response = await http.delete(url, headers: _buildHeaders(headers));
          break;
        default:
          return ApiResponse(
            success: false,
            statusCode: 0,
            message: "Invalid HTTP method",
            data: null,
          );
      }

      _updateRateLimit(endpoint);

      final success = response.statusCode >= 200 && response.statusCode < 300;

      return ApiResponse(
        success: success,
        statusCode: response.statusCode,
        message: success ? "Success" : "Error",
        data: success ? jsonDecode(response.body) : null,
      );
    } catch (e) {
      debugPrint("API call error: $e");
      return ApiResponse(
        success: false,
        statusCode: 0,
        message: e.toString(),
        data: null,
      );
    }
  }

  /// Build headers for API calls
  Map<String, String> _buildHeaders(Map<String, String>? customHeaders) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_apiKey',
      ...?customHeaders,
    };
    return headers;
  }

  // =========================================================================
  // RATE LIMITING
  // =========================================================================

  bool _checkRateLimit(String endpoint) {
    final now = DateTime.now();
    final key = '${endpoint}_${now.minute}';

    if (_rateLimitCache.containsKey(key)) {
      final count = _rateLimitCache[key]!;
      if (now.difference(count) < _rateLimitWindow) {
        if (count.isBefore(now.subtract(_rateLimitWindow))) {
          _rateLimitCache[key] = now;
          return true;
        }
        return false;
      }
    }

    _rateLimitCache[key] = now;
    return true;
  }

  void _updateRateLimit(String endpoint) {
    final key = '${endpoint}_${DateTime.now().minute}';
    _rateLimitCache[key] = DateTime.now();
  }

  // =========================================================================
  // DATA EXPORT/IMPORT
  // =========================================================================

  /// Export data to external system
  Future<bool> exportToExternal({
    required String system,
    required Map<String, dynamic> data,
  }) async {
    try {
      switch (system.toLowerCase()) {
        case 'hr_system':
          return await _exportToHRSystem(data);
        case 'payroll':
          return await _exportToPayroll(data);
        case 'google_sheets':
          return await _exportToGoogleSheets(data);
        case 'excel':
          return true; // Handled locally
        default:
          debugPrint("Unknown export system: $system");
          return false;
      }
    } catch (e) {
      debugPrint("Export error: $e");
      return false;
    }
  }

  /// Export to HR system
  Future<bool> _exportToHRSystem(Map<String, dynamic> data) async {
    // Placeholder for HR system integration
    // In production, implement actual API call
    debugPrint("Exporting to HR system...");
    return true;
  }

  /// Export to payroll system
  Future<bool> _exportToPayroll(Map<String, dynamic> data) async {
    // Placeholder for payroll integration
    debugPrint("Exporting to payroll system...");
    return true;
  }

  /// Export to Google Sheets
  Future<bool> _exportToGoogleSheets(Map<String, dynamic> data) async {
    // Placeholder for Google Sheets API integration
    // Requires googleapis package and OAuth setup
    debugPrint("Exporting to Google Sheets...");
    return true;
  }

  /// Import data from external system
  Future<Map<String, dynamic>?> importFromExternal({
    required String system,
    Map<String, dynamic>? filters,
  }) async {
    try {
      switch (system.toLowerCase()) {
        case 'hr_system':
          return await _importFromHRSystem(filters);
        case 'payroll':
          return await _importFromPayroll(filters);
        default:
          debugPrint("Unknown import system: $system");
          return null;
      }
    } catch (e) {
      debugPrint("Import error: $e");
      return null;
    }
  }

  /// Import from HR system
  Future<Map<String, dynamic>?> _importFromHRSystem(
    Map<String, dynamic>? filters,
  ) async {
    // Placeholder
    debugPrint("Importing from HR system...");
    return null;
  }

  /// Import from payroll system
  Future<Map<String, dynamic>?> _importFromPayroll(
    Map<String, dynamic>? filters,
  ) async {
    // Placeholder
    debugPrint("Importing from payroll system...");
    return null;
  }

  // =========================================================================
  // SYNC OPERATIONS
  // =========================================================================

  /// Sync attendance with external system
  Future<SyncResult> syncAttendance({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Get attendance data
      final response = await _supabase
          .from('attendance')
          .select('*')
          .gte('check_in_time', startDate.toIso8601String())
          .lte('check_in_time', endDate.toIso8601String());

      // Process sync (placeholder)
      int synced = 0;
      int failed = 0;

      for (final record in response) {
        // Placeholder: send to external system
        synced++;
      }

      return SyncResult(
        success: true,
        synced: synced,
        failed: failed,
        message: "Sync completed",
      );
    } catch (e) {
      debugPrint("Sync error: $e");
      return SyncResult(
        success: false,
        synced: 0,
        failed: 0,
        message: e.toString(),
      );
    }
  }

  /// Sync employee data with external system
  Future<SyncResult> syncEmployees() async {
    try {
      final response = await _supabase.from('user_profiles').select('*');

      int synced = 0;
      for (final employee in response) {
        // Placeholder: sync logic
        synced++;
      }

      return SyncResult(
        success: true,
        synced: synced,
        failed: 0,
        message: "Employee sync completed",
      );
    } catch (e) {
      return SyncResult(
        success: false,
        synced: 0,
        failed: 0,
        message: e.toString(),
      );
    }
  }
}

/// API Response model
class ApiResponse {
  final bool success;
  final int statusCode;
  final String message;
  final dynamic data;

  ApiResponse({
    required this.success,
    required this.statusCode,
    required this.message,
    this.data,
  });
}

/// Sync result model
class SyncResult {
  final bool success;
  final int synced;
  final int failed;
  final String message;

  SyncResult({
    required this.success,
    required this.synced,
    required this.failed,
    required this.message,
  });
}
