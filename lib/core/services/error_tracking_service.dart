import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// ============================================================
/// Error Tracking Service
///
/// For production, integrate with:
/// - Firebase Crashlytics
/// - Sentry
/// - Bugsnag
/// ============================================================
class ErrorTrackingService {
  // Singleton
  static final ErrorTrackingService _instance =
      ErrorTrackingService._internal();
  factory ErrorTrackingService() => _instance;
  ErrorTrackingService._internal();

  // Configuration
  bool _isEnabled = true;
  String? _endpoint; // Optional custom endpoint

  /// Initialize error tracking
  void initialize({String? endpoint}) {
    _endpoint = endpoint;
    _isEnabled = !kReleaseMode; // Only track in debug by default

    if (kReleaseMode) {
      _isEnabled = true; // Enable in production
    }

    debugPrint('ErrorTrackingService initialized (enabled: $_isEnabled)');
  }

  /// Track an error
  Future<void> trackError(
    dynamic error, {
    StackTrace? stackTrace,
    Map<String, dynamic>? extra,
  }) async {
    if (!_isEnabled) return;

    try {
      final errorData = {
        'error': error.toString(),
        'stackTrace': stackTrace?.toString(),
        'extra': extra,
        'timestamp': DateTime.now().toIso8601String(),
        'appVersion': '1.0.0',
      };

      // Log to debug console in debug mode
      debugPrint('🚨 Error tracked: $errorData');

      // Send to custom endpoint if configured
      if (_endpoint != null) {
        await _sendToEndpoint(errorData);
      }

      // In production, also send to Firebase Crashlytics
      // await FirebaseCrashlytics.instance.recordError(error, stackTrace);
    } catch (e) {
      debugPrint('Error tracking failed: $e');
    }
  }

  /// Track a custom event
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? params,
  }) async {
    if (!_isEnabled) return;

    try {
      final eventData = {
        'event': eventName,
        'params': params,
        'timestamp': DateTime.now().toIso8601String(),
      };

      debugPrint('📊 Event tracked: $eventData');

      if (_endpoint != null) {
        await _sendToEndpoint(eventData);
      }
    } catch (e) {
      debugPrint('Event tracking failed: $e');
    }
  }

  /// Set user ID for tracking
  Future<void> setUserId(String userId) async {
    // In production, set in Firebase Crashlytics
    // await FirebaseCrashlytics.instance.setUserIdentifier(userId);
    debugPrint('Error tracking user ID set: $userId');
  }

  /// Send data to custom endpoint
  Future<void> _sendToEndpoint(Map<String, dynamic> data) async {
    if (_endpoint == null) return;

    try {
      await http.post(
        Uri.parse(_endpoint!),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );
    } catch (e) {
      debugPrint('Failed to send to error endpoint: $e');
    }
  }

  /// Enable/disable tracking
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
  }
}

// Global instance for easy access
final errorTracker = ErrorTrackingService();
