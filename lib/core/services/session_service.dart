import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Session Service - Advanced Session Management
/// ============================================================
class SessionService {
  // Singleton
  static final SessionService _instance = SessionService._internal();
  factory SessionService() => _instance;
  SessionService._internal();

  // Session config
  static const int _maxSessionsPerUser = 3;
  static const Duration _sessionExpiry = Duration(days: 7);
  static const Duration _accessTokenExpiry = Duration(hours: 1);

  // Current session info
  String? _currentSessionId;
  DateTime? _sessionStartTime;
  DateTime? _lastActivityTime;

  // Session storage key
  static const String _sessionsKey = 'active_sessions';

  // ============================================================
  // SESSION MANAGEMENT
  // ============================================================

  /// Initialize session
  Future<void> initialize() async {
    _currentSessionId = _generateSessionId();
    _sessionStartTime = DateTime.now();
    _lastActivityTime = DateTime.now();

    // Save session to storage
    await _saveSession();

    print('🔐 Session initialized: $_currentSessionId');
  }

  /// Update last activity time
  Future<void> updateActivity() async {
    _lastActivityTime = DateTime.now();
    await _saveSession();
  }

  /// Check if session is valid
  Future<bool> isSessionValid() async {
    if (_currentSessionId == null) return false;

    // Check if session has expired
    if (_sessionStartTime != null) {
      final elapsed = DateTime.now().difference(_sessionStartTime!);
      if (elapsed > _sessionExpiry) {
        await clearSession();
        return false;
      }
    }

    // Check if session exists in storage
    final sessions = await _getSessions();
    final session = sessions.firstWhere(
      (s) => s['id'] == _currentSessionId,
      orElse: () => {},
    );

    return session.isNotEmpty;
  }

  /// Get time until session expires
  Duration? getTimeUntilExpiry() {
    if (_sessionStartTime == null) return null;
    final expiryTime = _sessionStartTime!.add(_sessionExpiry);
    final remaining = expiryTime.difference(DateTime.now());
    return remaining.isNegative ? null : remaining;
  }

  /// Check multiple device login
  Future<bool> canLoginOnNewDevice() async {
    final sessions = await _getSessions();
    return sessions.length < _maxSessionsPerUser;
  }

  /// Get active sessions count
  Future<int> getActiveSessionsCount() async {
    final sessions = await _getSessions();
    return sessions.length;
  }

  /// Revoke specific session
  Future<bool> revokeSession(String sessionId) async {
    final sessions = await _getSessions();
    sessions.removeWhere((s) => s['id'] == sessionId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsKey, jsonEncode(sessions));

    return true;
  }

  /// Revoke all other sessions (except current)
  Future<void> revokeOtherSessions() async {
    final sessions = await _getSessions();
    sessions.removeWhere((s) => s['id'] != _currentSessionId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsKey, jsonEncode(sessions));
  }

  /// Clear current session
  Future<void> clearSession() async {
    if (_currentSessionId != null) {
      await revokeSession(_currentSessionId!);
    }
    _currentSessionId = null;
    _sessionStartTime = null;
    _lastActivityTime = null;
  }

  // ============================================================
  // TOKEN MANAGEMENT
  // ============================================================

  /// Check if token needs refresh
  Future<bool> needsTokenRefresh() async {
    // Check Supabase's built-in session
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return true;

    // Check if access token is expired
    final expiresAt = session.expiresAt;
    if (expiresAt == null) return true;

    final expiryTime = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
    return DateTime.now().isAfter(expiryTime);
  }

  /// Refresh token if needed
  Future<bool> refreshTokenIfNeeded() async {
    try {
      final response = await Supabase.instance.client.auth.refreshSession();
      return response.session != null;
    } catch (e) {
      print('Token refresh failed: $e');
      return false;
    }
  }

  /// Force logout from all devices
  Future<void> logoutEverywhere() async {
    // Clear all local sessions
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionsKey);

    // Sign out from Supabase
    await Supabase.instance.client.auth.signOut();

    // Clear local session
    await clearSession();
  }

  // ============================================================
  // PRIVATE METHODS
  // ============================================================

  String _generateSessionId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 10000).toString();
    return 'session_${timestamp}_$random';
  }

  Future<void> _saveSession() async {
    if (_currentSessionId == null) return;

    final sessions = await _getSessions();

    // Remove existing session with same ID
    sessions.removeWhere((s) => s['id'] == _currentSessionId);

    // Add current session
    sessions.add({
      'id': _currentSessionId,
      'startTime': _sessionStartTime?.toIso8601String(),
      'lastActivity': _lastActivityTime?.toIso8601String(),
      'deviceInfo': 'Mobile App',
    });

    // Keep only last N sessions
    if (sessions.length > _maxSessionsPerUser) {
      sessions.removeAt(0);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsKey, jsonEncode(sessions));
  }

  Future<List<Map<String, dynamic>>> _getSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionsJson = prefs.getString(_sessionsKey);

    if (sessionsJson == null) return [];

    try {
      final decoded = jsonDecode(sessionsJson) as List;
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }
}

// Global instance
final sessionService = SessionService();
