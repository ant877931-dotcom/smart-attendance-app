import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Real-time Subscription Service
///
/// Implements real-time updates using polling mechanism.
/// For full Supabase Realtime, enable Realtime in your database:
/// ALTER PUBLICATION supabase_realtime ADD TABLE attendance;
/// ALTER PUBLICATION supabase_realtime ADD TABLE notifications;
/// ALTER PUBLICATION supabase_realtime ADD TABLE leave_requests;
/// ALTER PUBLICATION supabase_realtime ADD TABLE activities;
/// ============================================================
class RealtimeService {
  static final RealtimeService _instance = RealtimeService._();
  factory RealtimeService() => _instance;
  RealtimeService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  // Stream controllers for each data type
  final _attendanceController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _notificationController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _leaveRequestController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _activityController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Polling timers
  Timer? _attendanceTimer;
  Timer? _notificationTimer;
  Timer? _leaveRequestTimer;
  Timer? _activityTimer;

  // Track last known state for change detection
  String? _lastAttendanceHash;
  String? _lastNotificationHash;
  String? _lastLeaveRequestHash;
  String? _lastActivityHash;

  // Connection state
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  // Polling interval (in seconds)
  static const int _pollingInterval = 5;

  // ============================================
  // STREAM GETTERS
  // ============================================

  /// Stream of attendance changes
  Stream<Map<String, dynamic>> get attendanceStream =>
      _attendanceController.stream;

  /// Stream of notification changes
  Stream<Map<String, dynamic>> get notificationStream =>
      _notificationController.stream;

  /// Stream of leave request changes
  Stream<Map<String, dynamic>> get leaveRequestStream =>
      _leaveRequestController.stream;

  /// Stream of activity changes
  Stream<Map<String, dynamic>> get activityStream => _activityController.stream;

  // ============================================
  // START/STOP POLLING METHODS
  // ============================================

  /// Start listening to attendance changes
  void startAttendanceListener({String? groupId}) {
    _stopAttendanceListener();

    _attendanceTimer = Timer.periodic(
      Duration(seconds: _pollingInterval),
      (_) => _checkAttendanceChanges(groupId),
    );

    // Initial check
    _checkAttendanceChanges(groupId);
    debugPrint('Started attendance listener');
  }

  /// Stop listening to attendance changes
  void stopAttendanceListener() {
    _attendanceTimer?.cancel();
    _attendanceTimer = null;
    debugPrint('Stopped attendance listener');
  }

  /// Start listening to notifications
  void startNotificationListener(String userId) {
    _stopNotificationListener();

    _notificationTimer = Timer.periodic(
      Duration(seconds: _pollingInterval),
      (_) => _checkNotificationChanges(userId),
    );

    // Initial check
    _checkNotificationChanges(userId);
    debugPrint('Started notification listener');
  }

  /// Stop listening to notifications
  void stopNotificationListener() {
    _notificationTimer?.cancel();
    _notificationTimer = null;
    debugPrint('Stopped notification listener');
  }

  /// Start listening to leave requests
  void startLeaveRequestListener({String? groupId}) {
    _stopLeaveRequestListener();

    _leaveRequestTimer = Timer.periodic(
      Duration(seconds: _pollingInterval),
      (_) => _checkLeaveRequestChanges(groupId),
    );

    // Initial check
    _checkLeaveRequestChanges(groupId);
    debugPrint('Started leave request listener');
  }

  /// Stop listening to leave requests
  void stopLeaveRequestListener() {
    _leaveRequestTimer?.cancel();
    _leaveRequestTimer = null;
    debugPrint('Stopped leave request listener');
  }

  /// Start listening to activities
  void startActivityListener({String? groupId}) {
    _stopActivityListener();

    _activityTimer = Timer.periodic(
      Duration(seconds: _pollingInterval),
      (_) => _checkActivityChanges(groupId),
    );

    // Initial check
    _checkActivityChanges(groupId);
    debugPrint('Started activity listener');
  }

  /// Stop listening to activities
  void stopActivityListener() {
    _activityTimer?.cancel();
    _activityTimer = null;
    debugPrint('Stopped activity listener');
  }

  // ============================================
  // PRIVATE POLLING METHODS
  // ============================================

  Future<void> _checkAttendanceChanges(String? groupId) async {
    try {
      var query = _supabase
          .from('attendance')
          .select('id, user_id, check_in_time, status')
          .order('created_at', ascending: false)
          .limit(1);

      if (groupId != null) {
        // Filter by group if needed
        query = query;
      }

      final data = await query;
      if (data.isEmpty) return;

      final currentHash = data.hashCode.toString();

      if (_lastAttendanceHash != null && _lastAttendanceHash != currentHash) {
        // Changes detected
        _attendanceController.add({
          'event': 'INSERT',
          'table': 'attendance',
          'record': data.first,
          'timestamp': DateTime.now().toIso8601String(),
        });
        debugPrint('Attendance change detected');
      }

      _lastAttendanceHash = currentHash;
      _isConnected = true;
    } catch (e) {
      debugPrint('Error checking attendance: $e');
    }
  }

  Future<void> _checkNotificationChanges(String userId) async {
    try {
      final data = await _supabase
          .from('notifications')
          .select('id, title, is_read')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1);

      if (data.isEmpty) return;

      final currentHash = data.hashCode.toString();

      if (_lastNotificationHash != null &&
          _lastNotificationHash != currentHash) {
        _notificationController.add({
          'event': 'INSERT',
          'table': 'notifications',
          'record': data.first,
          'timestamp': DateTime.now().toIso8601String(),
        });
        debugPrint('Notification change detected');
      }

      _lastNotificationHash = currentHash;
      _isConnected = true;
    } catch (e) {
      debugPrint('Error checking notifications: $e');
    }
  }

  Future<void> _checkLeaveRequestChanges(String? groupId) async {
    try {
      var query = _supabase
          .from('leave_requests')
          .select('id, user_id, status')
          .order('created_at', ascending: false)
          .limit(1);

      final data = await query;
      if (data.isEmpty) return;

      final currentHash = data.hashCode.toString();

      if (_lastLeaveRequestHash != null &&
          _lastLeaveRequestHash != currentHash) {
        _leaveRequestController.add({
          'event': 'INSERT',
          'table': 'leave_requests',
          'record': data.first,
          'timestamp': DateTime.now().toIso8601String(),
        });
        debugPrint('Leave request change detected');
      }

      _lastLeaveRequestHash = currentHash;
      _isConnected = true;
    } catch (e) {
      debugPrint('Error checking leave requests: $e');
    }
  }

  Future<void> _checkActivityChanges(String? groupId) async {
    try {
      var query = _supabase
          .from('activities')
          .select('id, title')
          .order('created_at', ascending: false)
          .limit(1);

      final data = await query;
      if (data.isEmpty) return;

      final currentHash = data.hashCode.toString();

      if (_lastActivityHash != null && _lastActivityHash != currentHash) {
        _activityController.add({
          'event': 'INSERT',
          'table': 'activities',
          'record': data.first,
          'timestamp': DateTime.now().toIso8601String(),
        });
        debugPrint('Activity change detected');
      }

      _lastActivityHash = currentHash;
      _isConnected = true;
    } catch (e) {
      debugPrint('Error checking activities: $e');
    }
  }

  // ============================================
  // ALIAS METHODS FOR COMPATIBILITY
  // ============================================

  /// Subscribe to attendance (alias for startAttendanceListener)
  void subscribeToAttendance({String? groupId}) {
    startAttendanceListener(groupId: groupId);
  }

  /// Subscribe to notifications (alias for startNotificationListener)
  void subscribeToNotifications(String userId) {
    startNotificationListener(userId);
  }

  /// Subscribe to leave requests (alias for startLeaveRequestListener)
  void subscribeToLeaveRequests({String? groupId}) {
    startLeaveRequestListener(groupId: groupId);
  }

  /// Subscribe to activities (alias for startActivityListener)
  void subscribeToActivities({String? groupId}) {
    startActivityListener(groupId: groupId);
  }

  /// Unsubscribe from attendance
  void unsubscribeFromAttendance() {
    stopAttendanceListener();
  }

  /// Unsubscribe from notifications
  void unsubscribeFromNotifications(String userId) {
    stopNotificationListener();
  }

  /// Unsubscribe from leave requests
  void unsubscribeFromLeaveRequests() {
    stopLeaveRequestListener();
  }

  /// Unsubscribe from activities
  void unsubscribeFromActivities() {
    stopActivityListener();
  }

  /// Unsubscribe from all
  void unsubscribeAll() {
    stopAttendanceListener();
    stopNotificationListener();
    stopLeaveRequestListener();
    stopActivityListener();
    _isConnected = false;
  }

  // ============================================
  // TEST & DEVELOPMENT
  // ============================================

  /// Emit test event (for development)
  void emitAttendanceEvent(Map<String, dynamic> data) {
    _attendanceController.add(data);
  }

  /// Emit test notification (for development)
  void emitNotificationEvent(Map<String, dynamic> data) {
    _notificationController.add(data);
  }

  /// Get list of active subscriptions (simulated)
  List<String> getActiveSubscriptions() {
    final List<String> subs = [];
    if (_attendanceTimer != null) subs.add('attendance');
    if (_notificationTimer != null) subs.add('notifications');
    if (_leaveRequestTimer != null) subs.add('leave_requests');
    if (_activityTimer != null) subs.add('activities');
    return subs;
  }

  /// Check if subscribed to specific channel
  bool isSubscribed(String channelKey) {
    switch (channelKey) {
      case 'attendance':
        return _attendanceTimer != null;
      case 'notifications':
        return _notificationTimer != null;
      case 'leave_requests':
        return _leaveRequestTimer != null;
      case 'activities':
        return _activityTimer != null;
      default:
        return false;
    }
  }

  // ============================================
  // DISPOSE
  // ============================================

  /// Dispose all resources
  void dispose() {
    unsubscribeAll();

    _attendanceController.close();
    _notificationController.close();
    _leaveRequestController.close();
    _activityController.close();

    debugPrint('RealtimeService disposed');
  }

  // Keep backward compatibility aliases
  void _stopAttendanceListener() => stopAttendanceListener();
  void _stopNotificationListener() => stopNotificationListener();
  void _stopLeaveRequestListener() => stopLeaveRequestListener();
  void _stopActivityListener() => stopActivityListener();
}
