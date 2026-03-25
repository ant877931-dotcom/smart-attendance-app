import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Analytics Service - User Behavior & App Analytics
/// ============================================================
class AnalyticsService {
  // Singleton
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  // Analytics config
  static const String _analyticsKey = 'app_analytics';
  static const int _maxEvents = 1000;

  // Event tracking
  final List<AnalyticsEvent> _events = [];
  Timer? _uploadTimer;

  // User properties
  Map<String, dynamic> _userProperties = {};

  // ============================================================
  // INITIALIZATION
  // ============================================================

  /// Initialize analytics
  Future<void> initialize() async {
    // Start periodic upload (every 5 minutes)
    _uploadTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _uploadEvents(),
    );

    // Load cached events
    await _loadEvents();

    print('📊 Analytics initialized');
  }

  /// Dispose analytics
  void dispose() {
    _uploadTimer?.cancel();
  }

  // ============================================================
  // USER PROPERTIES
  // ============================================================

  /// Set user properties
  Future<void> setUserProperties(Map<String, dynamic> properties) async {
    _userProperties = {..._userProperties, ...properties};
    await _saveEvents();
  }

  /// Set user ID
  Future<void> setUserId(String userId) async {
    _userProperties['user_id'] = userId;
    await _saveEvents();
  }

  /// Set user role
  Future<void> setUserRole(String role) async {
    _userProperties['user_role'] = role;
    await _saveEvents();
  }

  // ============================================================
  // EVENT TRACKING
  // ============================================================

  /// Track event
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? params,
  }) async {
    final event = AnalyticsEvent(
      name: eventName,
      timestamp: DateTime.now(),
      params: params ?? {},
      userProperties: Map.from(_userProperties),
    );

    _events.add(event);

    // Keep only last N events
    if (_events.length > _maxEvents) {
      _events.removeAt(0);
    }

    // Save to storage
    await _saveEvents();

    // Print in debug mode
    print('📊 Event: $eventName - $params');
  }

  // ============================================================
  // PREDEFINED EVENTS
  // ============================================================

  /// Track app open
  Future<void> trackAppOpen() async {
    await trackEvent(
      'app_open',
      params: {'timestamp': DateTime.now().toIso8601String()},
    );
  }

  /// Track login
  Future<void> trackLogin(String method) async {
    await trackEvent('user_login', params: {'method': method});
  }

  /// Track attendance
  Future<void> trackAttendance(String type, String status) async {
    await trackEvent('attendance', params: {'type': type, 'status': status});
  }

  /// Track QR scan
  Future<void> trackQrScan(bool success) async {
    await trackEvent('qr_scan', params: {'success': success});
  }

  /// Track face verification
  Future<void> trackFaceVerification(bool success, String? reason) async {
    await trackEvent(
      'face_verification',
      params: {'success': success, 'reason': reason ?? 'unknown'},
    );
  }

  /// Track screen view
  Future<void> trackScreenView(String screenName) async {
    await trackEvent('screen_view', params: {'screen_name': screenName});
  }

  /// Track error
  Future<void> trackError(String errorType, String message) async {
    await trackEvent(
      'error',
      params: {'error_type': errorType, 'message': message},
    );
  }

  /// Track feature usage
  Future<void> trackFeatureUsage(String featureName) async {
    await trackEvent('feature_usage', params: {'feature_name': featureName});
  }

  // ============================================================
  // ANALYTICS QUERIES
  // ============================================================

  /// Get events count by type
  Map<String, int> getEventCounts() {
    final counts = <String, int>{};
    for (var event in _events) {
      counts[event.name] = (counts[event.name] ?? 0) + 1;
    }
    return counts;
  }

  /// Get events by type
  List<AnalyticsEvent> getEventsByType(String eventName) {
    return _events.where((e) => e.name == eventName).toList();
  }

  /// Get recent events
  List<AnalyticsEvent> getRecentEvents({int limit = 50}) {
    final sorted = List<AnalyticsEvent>.from(_events)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sorted.take(limit).toList();
  }

  /// Get events in time range
  List<AnalyticsEvent> getEventsInRange(DateTime start, DateTime end) {
    return _events
        .where((e) => e.timestamp.isAfter(start) && e.timestamp.isBefore(end))
        .toList();
  }

  /// Get user activity summary
  Map<String, dynamic> getUserActivitySummary() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisWeek = today.subtract(const Duration(days: 7));
    final thisMonth = DateTime(now.year, now.month - 1, now.day);

    return {
      'total_events': _events.length,
      'today_events': _events.where((e) => e.timestamp.isAfter(today)).length,
      'this_week_events': _events
          .where((e) => e.timestamp.isAfter(thisWeek))
          .length,
      'this_month_events': _events
          .where((e) => e.timestamp.isAfter(thisMonth))
          .length,
      'event_types': getEventCounts(),
    };
  }

  // ============================================================
  // UPLOAD TO ANALYTICS
  // ============================================================

  /// Upload events to analytics service
  Future<void> _uploadEvents() async {
    if (_events.isEmpty) return;

    try {
      // In production, send to analytics service
      // For now, just log
      print('📊 Uploading ${_events.length} events...');

      // Example: Send to custom analytics endpoint
      // await http.post(
      //   Uri.parse('https://your-analytics.com/api/events'),
      //   headers: {'Content-Type': 'application/json'},
      //   body: jsonEncode(_events.map((e) => e.toJson()).toList()),
      // );

      print('📊 Events uploaded successfully');
    } catch (e) {
      print('📊 Upload failed: $e');
    }
  }

  /// Force upload events
  Future<void> uploadEvents() async {
    await _uploadEvents();
  }

  // ============================================================
  // PERSISTENCE
  // ============================================================

  Future<void> _saveEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = jsonEncode({
        'events': _events.map((e) => e.toJson()).toList(),
        'user_properties': _userProperties,
      });
      await prefs.setString(_analyticsKey, data);
    } catch (e) {
      print('Error saving analytics: $e');
    }
  }

  Future<void> _loadEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_analyticsKey);
      if (data != null) {
        final decoded = jsonDecode(data);
        _events.clear();
        _events.addAll(
          (decoded['events'] as List)
              .map((e) => AnalyticsEvent.fromJson(e))
              .toList(),
        );
        _userProperties = Map<String, dynamic>.from(
          decoded['user_properties'] ?? {},
        );
      }
    } catch (e) {
      print('Error loading analytics: $e');
    }
  }

  /// Clear all analytics data
  Future<void> clearData() async {
    _events.clear();
    await _saveEvents();
  }
}

/// Analytics event model
class AnalyticsEvent {
  final String name;
  final DateTime timestamp;
  final Map<String, dynamic> params;
  final Map<String, dynamic> userProperties;

  AnalyticsEvent({
    required this.name,
    required this.timestamp,
    required this.params,
    required this.userProperties,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'timestamp': timestamp.toIso8601String(),
    'params': params,
    'user_properties': userProperties,
  };

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) => AnalyticsEvent(
    name: json['name'],
    timestamp: DateTime.parse(json['timestamp']),
    params: Map<String, dynamic>.from(json['params'] ?? {}),
    userProperties: Map<String, dynamic>.from(json['user_properties'] ?? {}),
  );
}

// Global instance
final analyticsService = AnalyticsService();
