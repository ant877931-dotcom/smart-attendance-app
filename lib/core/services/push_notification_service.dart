import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Push Notification Service
///
/// Features:
/// - Firebase Cloud Messaging (FCM) integration
/// - Device token management
/// - Push notification handling
/// - Topic subscriptions
/// - Notification preferences
/// ============================================================
class PushNotificationService {
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // FCM Server Key (from Firebase Console)
  static const String _fcmServerKey = 'YOUR_FCM_SERVER_KEY';

  // Token storage keys
  static const String _tokenKey = 'fcm_device_token';
  static const String _notificationsEnabledKey = 'notifications_enabled';

  // Current device token
  String? _deviceToken;

  // Notification preferences
  bool _attendanceNotifications = true;
  bool _leaveNotifications = true;
  bool _systemNotifications = true;

  /// Initialize push notification service
  Future<void> initialize() async {
    try {
      // Load saved preferences
      await _loadPreferences();

      debugPrint("Push Notification Service initialized");
    } catch (e) {
      debugPrint("Error initializing push notifications: $e");
    }
  }

  /// Save device token to server
  Future<bool> saveDeviceToken(String token) async {
    try {
      _deviceToken = token;

      // Save locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);

      // Save to user profile in Supabase
      final user = _supabase.auth.currentUser;
      if (user != null) {
        // Get existing tokens
        final response = await _supabase
            .from('user_profiles')
            .select('fcm_tokens')
            .eq('id', user.id)
            .maybeSingle();

        List<String> tokens = [];
        if (response?['fcm_tokens'] != null) {
          tokens = List<String>.from(response!['fcm_tokens']);
        }

        // Add new token if not exists
        if (!tokens.contains(token)) {
          tokens.add(token);

          await _supabase
              .from('user_profiles')
              .update({'fcm_tokens': tokens})
              .eq('id', user.id);
        }
      }

      debugPrint("Device token saved successfully");
      return true;
    } catch (e) {
      debugPrint("Error saving device token: $e");
      return false;
    }
  }

  /// Get saved device token
  Future<String?> getDeviceToken() async {
    if (_deviceToken != null) return _deviceToken;

    final prefs = await SharedPreferences.getInstance();
    _deviceToken = prefs.getString(_tokenKey);

    return _deviceToken;
  }

  /// Remove device token from server
  Future<bool> removeDeviceToken() async {
    try {
      final token = await getDeviceToken();
      if (token == null) return true;

      final user = _supabase.auth.currentUser;
      if (user != null) {
        final response = await _supabase
            .from('user_profiles')
            .select('fcm_tokens')
            .eq('id', user.id)
            .maybeSingle();

        if (response?['fcm_tokens'] != null) {
          List<String> tokens = List<String>.from(response!['fcm_tokens']);
          tokens.remove(token);

          await _supabase
              .from('user_profiles')
              .update({'fcm_tokens': tokens})
              .eq('id', user.id);
        }
      }

      // Clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      _deviceToken = null;

      return true;
    } catch (e) {
      debugPrint("Error removing device token: $e");
      return false;
    }
  }

  /// Send push notification to a specific user
  Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get user's FCM tokens
      final response = await _supabase
          .from('user_profiles')
          .select('fcm_tokens')
          .eq('id', userId)
          .maybeSingle();

      if (response == null || response['fcm_tokens'] == null) {
        debugPrint("No FCM tokens found for user");
        return false;
      }

      List<String> tokens = List<String>.from(response['fcm_tokens']);
      if (tokens.isEmpty) return false;

      // Send to all user's tokens
      bool allSent = true;
      for (final token in tokens) {
        final sent = await _sendPushNotification(
          token: token,
          title: title,
          body: body,
          data: data,
        );
        if (!sent) allSent = false;
      }

      return allSent;
    } catch (e) {
      debugPrint("Error sending notification to user: $e");
      return false;
    }
  }

  /// Send push notification to multiple users
  Future<bool> sendNotificationToUsers({
    required List<String> userIds,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get all users' tokens - use filter for 'in' query
      final response = await _supabase
          .from('user_profiles')
          .select('fcm_tokens')
          .filter('id', 'in', '(${userIds.join(",")})');

      if (response.isEmpty) return false;

      Set<String> uniqueTokens = {};
      for (final user in response) {
        if (user['fcm_tokens'] != null) {
          uniqueTokens.addAll(List<String>.from(user['fcm_tokens']));
        }
      }

      // Send to all unique tokens
      bool allSent = true;
      for (final token in uniqueTokens) {
        final sent = await _sendPushNotification(
          token: token,
          title: title,
          body: body,
          data: data,
        );
        if (!sent) allSent = false;
      }

      return allSent;
    } catch (e) {
      debugPrint("Error sending notification to users: $e");
      return false;
    }
  }

  /// Send push notification to a topic
  Future<bool> sendNotificationToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Note: For topic notifications, you need to use Firebase Admin SDK
      // on your backend server. This is a placeholder for the concept.

      // For now, we'll use device group messaging as alternative
      debugPrint("Topic notification not implemented - use backend");
      return false;
    } catch (e) {
      debugPrint("Error sending topic notification: $e");
      return false;
    }
  }

  /// Send notification to all users in a group
  Future<bool> sendNotificationToGroup({
    required String groupId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get all users in group
      final response = await _supabase
          .from('user_profiles')
          .select('id')
          .eq('group_id', groupId);

      if (response.isEmpty) return false;

      List<String> userIds = response.map((e) => e['id'] as String).toList();

      return await sendNotificationToUsers(
        userIds: userIds,
        title: title,
        body: body,
        data: data,
      );
    } catch (e) {
      debugPrint("Error sending group notification: $e");
      return false;
    }
  }

  /// Internal method to send push notification via FCM HTTP API
  Future<bool> _sendPushNotification({
    required String token,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final url = Uri.parse('https://fcm.googleapis.com/fcm/send');

      final payload = {
        'to': token,
        'notification': {'title': title, 'body': body},
        'data': data ?? {},
        'priority': 'high',
      };

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$_fcmServerKey',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData['success'] == 1;
      }

      debugPrint("FCM error: ${response.statusCode} - ${response.body}");
      return false;
    } catch (e) {
      debugPrint("Error sending push notification: $e");
      return false;
    }
  }

  /// Subscribe to a topic
  Future<bool> subscribeToTopic(String topic) async {
    // Note: This requires Firebase Admin SDK on backend
    // For now, store locally for reference
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> topics = prefs.getStringList('subscribed_topics') ?? [];
      if (!topics.contains(topic)) {
        topics.add(topic);
        await prefs.setStringList('subscribed_topics', topics);
      }
      debugPrint("Subscribed to topic: $topic");
      return true;
    } catch (e) {
      debugPrint("Error subscribing to topic: $e");
      return false;
    }
  }

  /// Unsubscribe from a topic
  Future<bool> unsubscribeFromTopic(String topic) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> topics = prefs.getStringList('subscribed_topics') ?? [];
      topics.remove(topic);
      await prefs.setStringList('subscribed_topics', topics);
      debugPrint("Unsubscribed from topic: $topic");
      return true;
    } catch (e) {
      debugPrint("Error unsubscribing from topic: $e");
      return false;
    }
  }

  /// Get subscribed topics
  Future<List<String>> getSubscribedTopics() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('subscribed_topics') ?? [];
  }

  /// Set notification preferences
  Future<void> setNotificationPreference({
    bool? attendance,
    bool? leave,
    bool? system,
  }) async {
    try {
      if (attendance != null) _attendanceNotifications = attendance;
      if (leave != null) _leaveNotifications = leave;
      if (system != null) _systemNotifications = system;

      await _savePreferences();
    } catch (e) {
      debugPrint("Error saving notification preferences: $e");
    }
  }

  /// Get notification preferences
  Future<Map<String, bool>> getNotificationPreferences() async {
    await _loadPreferences();
    return {
      'attendance': _attendanceNotifications,
      'leave': _leaveNotifications,
      'system': _systemNotifications,
    };
  }

  /// Enable/disable all notifications
  Future<void> setAllNotificationsEnabled(bool enabled) async {
    _attendanceNotifications = enabled;
    _leaveNotifications = enabled;
    _systemNotifications = enabled;
    await _savePreferences();
  }

  /// Check if notifications are enabled
  Future<bool> isNotificationsEnabled() async {
    await _loadPreferences();
    return _attendanceNotifications ||
        _leaveNotifications ||
        _systemNotifications;
  }

  /// Load preferences from local storage
  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _attendanceNotifications =
          prefs.getBool('${_notificationsEnabledKey}_attendance') ?? true;
      _leaveNotifications =
          prefs.getBool('${_notificationsEnabledKey}_leave') ?? true;
      _systemNotifications =
          prefs.getBool('${_notificationsEnabledKey}_system') ?? true;
    } catch (e) {
      debugPrint("Error loading preferences: $e");
    }
  }

  /// Save preferences to local storage
  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        '${_notificationsEnabledKey}_attendance',
        _attendanceNotifications,
      );
      await prefs.setBool(
        '${_notificationsEnabledKey}_leave',
        _leaveNotifications,
      );
      await prefs.setBool(
        '${_notificationsEnabledKey}_system',
        _systemNotifications,
      );
    } catch (e) {
      debugPrint("Error saving preferences: $e");
    }
  }

  /// Send attendance notification (convenience method)
  Future<bool> sendAttendanceNotification({
    required String recipientId,
    required String employeeName,
    required String status,
    required String activityName,
  }) async {
    if (!_attendanceNotifications) return false;

    final title = status == 'late' ? '⚠️ Karyawan Terlambat' : '✅ Absensi Baru';

    final body = '$employeeName absen di "$activityName"';

    return await sendNotificationToUser(
      userId: recipientId,
      title: title,
      body: body,
      data: {'type': 'attendance', 'status': status},
    );
  }

  /// Send leave request notification (convenience method)
  Future<bool> sendLeaveNotification({
    required String recipientId,
    required String employeeName,
    required String leaveType,
    required String status,
  }) async {
    if (!_leaveNotifications) return false;

    final title = status == 'pending'
        ? '📝 Permintaan Izin Baru'
        : '✅ Status Izin Diperbarui';

    final body = '$employeeName mengajukan izin $leaveType';

    return await sendNotificationToUser(
      userId: recipientId,
      title: title,
      body: body,
      data: {'type': 'leave', 'status': status},
    );
  }

  /// Send system notification (convenience method)
  Future<bool> sendSystemNotification({
    required List<String> recipientIds,
    required String title,
    required String message,
  }) async {
    if (!_systemNotifications) return false;

    return await sendNotificationToUsers(
      userIds: recipientIds,
      title: title,
      body: message,
      data: {'type': 'system'},
    );
  }
}
