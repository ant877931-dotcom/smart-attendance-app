import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================================
/// SESSION MANAGEMENT SERVICE
///
/// Features:
/// - Track all active sessions
/// - Invalidate all sessions (logout everywhere)
/// - Session timeout handling
/// - Device tracking
/// ============================================================
class SessionManagerService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Singleton
  static final SessionManagerService _instance =
      SessionManagerService._internal();
  factory SessionManagerService() => _instance;
  SessionManagerService._internal();

  // Storage keys
  static const String _sessionIdKey = 'current_session_id';
  static const String _deviceIdKey = 'device_id';
  static const String _lastActivityKey = 'last_activity';
  static const String _sessionsKey = 'active_sessions';

  /// Get current session info
  Future<SessionInfo?> getCurrentSession() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session == null) return null;

      final prefs = await SharedPreferences.getInstance();
      final deviceId = prefs.getString(_deviceIdKey);
      final lastActivity = prefs.getString(_lastActivityKey);

      return SessionInfo(
        sessionId: session.accessToken,
        deviceId: deviceId ?? 'unknown',
        userId: session.user.id,
        expiresAt: session.expiresAt != null
            ? (session.expiresAt is DateTime
                  ? session.expiresAt as DateTime
                  : DateTime.parse(session.expiresAt.toString()))
            : DateTime.now().add(const Duration(hours: 1)),
        lastActivity: lastActivity != null
            ? DateTime.tryParse(lastActivity) ?? DateTime.now()
            : DateTime.now(),
        isCurrentDevice: true,
      );
    } catch (e) {
      debugPrint('❌ Error getting session: $e');
      return null;
    }
  }

  /// Update last activity timestamp
  Future<void> updateLastActivity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastActivityKey, DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('❌ Error updating activity: $e');
    }
  }

  /// Check if session is expired
  Future<bool> isSessionExpired() async {
    final session = await getCurrentSession();
    if (session == null) return true;

    return DateTime.now().isAfter(session.expiresAt);
  }

  /// Logout from current device only
  Future<bool> logoutCurrentDevice() async {
    try {
      await _supabase.auth.signOut();
      await _clearLocalSession();
      debugPrint('✅ Logged out from current device');
      return true;
    } catch (e) {
      debugPrint('❌ Error logging out: $e');
      return false;
    }
  }

  /// Invalidate all sessions across all devices
  Future<bool> invalidateAllSessions(String userId) async {
    try {
      // 1. Sign out current session
      await _supabase.auth.signOut();

      // 2. Clear local session data
      await _clearLocalSession();

      // 3. Update sessions in database to inactive
      // Note: Proper global logout requires server-side implementation
      await _supabase
          .from('user_sessions')
          .update({'is_active': false})
          .eq('user_id', userId);

      debugPrint('✅ Sessions invalidated (local)');
      return true;
    } catch (e) {
      debugPrint('❌ Error invalidating sessions: $e');
      return false;
    }
  }

  /// Get list of active sessions (from database)
  Future<List<SessionInfo>> getActiveSessions(String userId) async {
    try {
      final response = await _supabase
          .from('user_sessions')
          .select('*')
          .eq('user_id', userId)
          .eq('is_active', true)
          .order('last_activity_at', ascending: false);

      return (response as List).map((session) {
        return SessionInfo(
          sessionId: session['session_token'] ?? '',
          deviceId: session['device_info']?['device_id'] ?? 'unknown',
          userId: session['user_id'] ?? '',
          expiresAt: session['expires_at'] != null
              ? DateTime.parse(session['expires_at'].toString())
              : DateTime.now().add(const Duration(days: 7)),
          lastActivity: session['last_activity_at'] != null
              ? DateTime.parse(session['last_activity_at'].toString())
              : DateTime.now(),
          isCurrentDevice: false,
        );
      }).toList();
    } catch (e) {
      debugPrint('❌ Error getting sessions: $e');
      return [];
    }
  }

  /// Terminate specific session
  Future<bool> terminateSession(String sessionId) async {
    try {
      await _supabase
          .from('user_sessions')
          .update({'is_active': false})
          .eq('session_token', sessionId);

      debugPrint('✅ Session terminated: $sessionId');
      return true;
    } catch (e) {
      debugPrint('❌ Error terminating session: $e');
      return false;
    }
  }

  /// Check session timeout
  Future<bool> checkSessionTimeout(int timeoutMinutes) async {
    final prefs = await SharedPreferences.getInstance();
    final lastActivityStr = prefs.getString(_lastActivityKey);

    if (lastActivityStr == null) return true;

    final lastActivity = DateTime.tryParse(lastActivityStr);
    if (lastActivity == null) return true;

    final difference = DateTime.now().difference(lastActivity);
    return difference.inMinutes > timeoutMinutes;
  }

  /// Clear local session data
  Future<void> _clearLocalSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionIdKey);
      await prefs.remove(_lastActivityKey);
      // Keep device ID for tracking
    } catch (e) {
      debugPrint('❌ Error clearing session: $e');
    }
  }

  /// Save device info for session tracking
  Future<void> saveDeviceInfo(Map<String, dynamic> deviceInfo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_deviceIdKey, deviceInfo['device_id'] ?? 'unknown');
    } catch (e) {
      debugPrint('❌ Error saving device info: $e');
    }
  }
}

/// Session information model
class SessionInfo {
  final String sessionId;
  final String deviceId;
  final String userId;
  final DateTime expiresAt;
  final DateTime lastActivity;
  final bool isCurrentDevice;

  SessionInfo({
    required this.sessionId,
    required this.deviceId,
    required this.userId,
    required this.expiresAt,
    required this.lastActivity,
    required this.isCurrentDevice,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Duration get timeUntilExpiry => expiresAt.difference(DateTime.now());
}

// Global instance
final sessionManager = SessionManagerService();
