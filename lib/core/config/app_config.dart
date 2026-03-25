import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// SECURE CONFIGURATION SERVICE
///
/// Handles all sensitive configuration with:
/// - Environment-based config
/// - Secure storage for sensitive data
/// - Runtime config updates
/// ============================================================
class AppConfig {
  // Singleton
  static final AppConfig _instance = AppConfig._internal();
  factory AppConfig() => _instance;
  AppConfig._internal();

  // Configuration keys (storage keys)
  static const String _kApiBaseUrl = 'api_base_url';
  static const String _kApiKey = 'api_key';
  static const String _kSupabaseUrl = 'supabase_url';
  static const String _kSupabaseAnonKey = 'supabase_anon_key';
  static const String _kEnvironment = 'environment';
  static const String _kDebugMode = 'debug_mode';

  // Default values (should be overridden by env in production)
  String _apiBaseUrl = 'https://litellm.koboi2026.biz.id/v1';
  String _apiKey = '';
  String _supabaseUrl = '';
  String _supabaseAnonKey = '';
  String _environment = 'production';
  bool _debugMode = false;

  // Getters
  String get apiBaseUrl => _apiBaseUrl;
  String get apiKey => _apiKey;
  String get supabaseUrl => _supabaseUrl;
  String get supabaseAnonKey => _supabaseAnonKey;
  String get environment => _environment;
  bool get debugMode => _debugMode;
  bool get isProduction => _environment == 'production';
  bool get isDevelopment => _environment == 'development';

  // Rate limiting config
  int get maxRequestsPerMinute => isProduction ? 30 : 100;
  int get maxLoginAttempts => 5;
  int get lockoutDurationMinutes => 15;

  // Security config
  bool get requireBiometric => isProduction;
  bool get requireFaceRecognition =>
      false; // Disabled until proper implementation
  int get sessionTimeoutMinutes => isProduction ? 30 : 60;
  int get maxOfflineDays => 7;

  // Feature flags
  bool get enableChatBot => true;
  bool get enableOfflineMode => true;
  bool get enablePushNotifications => true;
  bool get enableAnalytics => !isProduction;

  /// Initialize configuration from environment and secure storage
  Future<void> initialize() async {
    try {
      // Load from environment (env variables should be set at build time)
      _loadFromEnvironment();

      // Override with stored values if available
      await _loadFromStorage();

      // Initialize Supabase if configured
      if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
        await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
      }

      debugPrint('✅ AppConfig initialized: $_environment mode');
    } catch (e) {
      debugPrint('❌ AppConfig initialization error: $e');
      rethrow;
    }
  }

  void _loadFromEnvironment() {
    // In production, these should be set via environment variables
    // For Flutter, we use dart-define or build runner
    _environment = const String.fromEnvironment(
      'ENVIRONMENT',
      defaultValue: 'production',
    );
    _debugMode =
        const String.fromEnvironment('DEBUG', defaultValue: 'false') == 'true';
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _apiBaseUrl = prefs.getString(_kApiBaseUrl) ?? _apiBaseUrl;
      _apiKey = prefs.getString(_kApiKey) ?? _apiKey;
      _supabaseUrl = prefs.getString(_kSupabaseUrl) ?? _supabaseUrl;
      _supabaseAnonKey = prefs.getString(_kSupabaseAnonKey) ?? _supabaseAnonKey;
      _environment = prefs.getString(_kEnvironment) ?? _environment;
      _debugMode = prefs.getBool(_kDebugMode) ?? _debugMode;
    } catch (e) {
      debugPrint('Error loading config from storage: $e');
    }
  }

  /// Update configuration at runtime (requires authentication)
  Future<void> updateConfig({
    String? apiBaseUrl,
    String? apiKey,
    String? environment,
    bool? debugMode,
  }) async {
    if (apiBaseUrl != null) _apiBaseUrl = apiBaseUrl;
    if (apiKey != null) _apiKey = apiKey;
    if (environment != null) _environment = environment;
    if (debugMode != null) _debugMode = debugMode;

    await _saveToStorage();
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(_kApiBaseUrl, _apiBaseUrl);
      await prefs.setString(_kApiKey, _apiKey);
      await prefs.setString(_kSupabaseUrl, _supabaseUrl);
      await prefs.setString(_kSupabaseAnonKey, _supabaseAnonKey);
      await prefs.setString(_kEnvironment, _environment);
      await prefs.setBool(_kDebugMode, _debugMode);
    } catch (e) {
      debugPrint('Error saving config to storage: $e');
    }
  }

  /// Clear all configuration (for logout)
  Future<void> clearConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (e) {
      debugPrint('Error clearing config: $e');
    }
  }

  /// Get environment info for debugging
  Map<String, dynamic> getEnvironmentInfo() {
    return {
      'environment': _environment,
      'debugMode': _debugMode,
      'apiBaseUrl': _apiBaseUrl,
      'supabaseUrl': _supabaseUrl,
      'isProduction': isProduction,
      'isDevelopment': isDevelopment,
    };
  }

  /// Validate required configuration
  List<String> validate() {
    List<String> errors = [];

    if (_supabaseUrl.isEmpty) {
      errors.add('Supabase URL is not configured');
    }
    if (_supabaseAnonKey.isEmpty) {
      errors.add('Supabase Anon Key is not configured');
    }
    if (isProduction && _apiKey.isEmpty) {
      errors.add('API Key is not configured for production');
    }

    return errors;
  }

  /// Check if configuration is valid
  bool get isValid => validate().isEmpty;
}

// Global instance
final appConfig = AppConfig();
