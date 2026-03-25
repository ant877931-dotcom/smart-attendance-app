import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// MONITORING & ALERTING SERVICE
///
/// Features:
/// - Performance metrics tracking
/// - Error tracking
/// - User behavior analytics
/// - Alert notifications
/// ============================================================
class MonitoringService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Singleton
  static final MonitoringService _instance = MonitoringService._internal();
  factory MonitoringService() => _instance;
  MonitoringService._internal();

  /// Track screen view
  Future<void> trackScreenView(
    String screenName, {
    Map<String, dynamic>? params,
  }) async {
    try {
      await _supabase.from('analytics_events').insert({
        'event_type': 'screen_view',
        'event_name': screenName,
        'properties': params ?? {},
        'user_id': _supabase.auth.currentUser?.id,
        'device_info': _getDeviceInfo(),
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error tracking screen: $e');
    }
  }

  /// Track custom event
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? properties,
  }) async {
    try {
      await _supabase.from('analytics_events').insert({
        'event_type': 'custom_event',
        'event_name': eventName,
        'properties': properties ?? {},
        'user_id': _supabase.auth.currentUser?.id,
        'device_info': _getDeviceInfo(),
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error tracking event: $e');
    }
  }

  /// Track performance metric
  Future<void> trackPerformance(
    String metricName,
    double value, {
    String? unit,
  }) async {
    try {
      await _supabase.from('performance_metrics').insert({
        'metric_name': metricName,
        'metric_value': value,
        'unit': unit,
        'user_id': _supabase.auth.currentUser?.id,
        'device_info': _getDeviceInfo(),
        'recorded_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error tracking performance: $e');
    }
  }

  /// Track error
  Future<void> trackError({
    required String errorType,
    required String errorMessage,
    String? stackTrace,
    Map<String, dynamic>? context,
  }) async {
    try {
      await _supabase.from('error_logs').insert({
        'error_type': errorType,
        'error_message': errorMessage,
        'stack_trace': stackTrace,
        'context': context ?? {},
        'user_id': _supabase.auth.currentUser?.id,
        'device_info': _getDeviceInfo(),
        'occurred_at': DateTime.now().toIso8601String(),
        'is_resolved': false,
      });

      // Check if threshold exceeded - trigger alert
      await _checkAlertThreshold(errorType);
    } catch (e) {
      debugPrint('Error tracking error: $e');
    }
  }

  /// Resolve error
  Future<void> resolveError(String errorId, {String? resolution}) async {
    try {
      await _supabase
          .from('error_logs')
          .update({
            'is_resolved': true,
            'resolved_at': DateTime.now().toIso8601String(),
            'resolution': resolution,
          })
          .eq('id', errorId);
    } catch (e) {
      debugPrint('Error resolving: $e');
    }
  }

  /// Check alert threshold
  Future<void> _checkAlertThreshold(String errorType) async {
    try {
      final now = DateTime.now();
      final oneHourAgo = now.subtract(const Duration(hours: 1));

      final response = await _supabase
          .from('error_logs')
          .select('id')
          .eq('error_type', errorType)
          .gte('occurred_at', oneHourAgo.toIso8601String())
          .eq('is_resolved', false);

      if ((response as List).length >= 10) {
        await _sendAlert('Error threshold exceeded for $errorType');
      }
    } catch (e) {
      debugPrint('Error checking threshold: $e');
    }
  }

  /// Send alert notification
  Future<void> _sendAlert(String message) async {
    try {
      await _supabase.from('alerts').insert({
        'alert_type': 'error_threshold',
        'message': message,
        'severity': 'high',
        'created_at': DateTime.now().toIso8601String(),
        'is_read': false,
      });

      debugPrint('⚠️ ALERT: $message');
    } catch (e) {
      debugPrint('Error sending alert: $e');
    }
  }

  /// Get device info
  Map<String, dynamic> _getDeviceInfo() {
    return {
      'platform': kIsWeb ? 'web' : 'mobile',
      'app_version': '1.0.0',
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Get error statistics
  Future<Map<String, dynamic>> getErrorStats({int days = 7}) async {
    try {
      final startDate = DateTime.now().subtract(Duration(days: days));

      final response = await _supabase
          .from('error_logs')
          .select('error_type')
          .gte('occurred_at', startDate.toIso8601String());

      final errors = response as List;
      final errorCounts = <String, int>{};

      for (final error in errors) {
        final type = error['error_type'] as String;
        errorCounts[type] = (errorCounts[type] ?? 0) + 1;
      }

      return {
        'total_errors': errors.length,
        'error_counts': errorCounts,
        'period_days': days,
      };
    } catch (e) {
      debugPrint('Error getting stats: $e');
      return {};
    }
  }

  /// Get performance metrics
  Future<List<Map<String, dynamic>>> getPerformanceMetrics({
    String? metricName,
    int limit = 100,
  }) async {
    try {
      final response = await _supabase
          .from('performance_metrics')
          .select('*')
          .order('recorded_at', ascending: false)
          .limit(limit);
      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Error getting metrics: $e');
      return [];
    }
  }
}

// Global instance
final monitoringService = MonitoringService();
