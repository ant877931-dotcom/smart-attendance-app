import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Offline Sync Service
/// Handles offline data synchronization when connection is restored
/// ============================================================
class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._();

  final SupabaseClient _client = Supabase.instance.client;
  final Connectivity _connectivity = Connectivity();

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  /// Initialize connectivity listener
  Future<void> init() async {
    // Check initial connectivity
    final results = await _connectivity.checkConnectivity();
    _updateConnectionStatus(results);

    // Listen for changes
    _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    _isOnline =
        results.isNotEmpty && !results.contains(ConnectivityResult.none);
    debugPrint('Connection status: ${_isOnline ? "Online" : "Offline"}');

    if (_isOnline) {
      _syncPendingData();
    }
  }

  /// Save data for offline sync
  Future<void> saveForOffline({
    required String table,
    required String action, // 'INSERT', 'UPDATE', 'DELETE'
    required Map<String, dynamic> data,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final pendingKey = 'pending_sync_$table';
    final pendingJson = prefs.getString(pendingKey);

    List<Map<String, dynamic>> pending = [];
    if (pendingJson != null) {
      pending = List<Map<String, dynamic>>.from(jsonDecode(pendingJson));
    }

    pending.add({
      'action': action,
      'data': data,
      'timestamp': DateTime.now().toIso8601String(),
    });

    await prefs.setString(pendingKey, jsonEncode(pending));
    debugPrint('Saved $action for $table to offline storage');
  }

  /// Sync all pending data
  Future<void> _syncPendingData() async {
    if (!_isOnline) return;

    final prefs = await SharedPreferences.getInstance();

    // Get all pending keys
    final keys = prefs.getKeys().where((k) => k.startsWith('pending_sync_'));

    for (final key in keys) {
      final table = key.replaceFirst('pending_sync_', '');
      await _syncTable(table);
    }
  }

  Future<void> _syncTable(String table) async {
    final prefs = await SharedPreferences.getInstance();
    final pendingKey = 'pending_sync_$table';
    final pendingJson = prefs.getString(pendingKey);

    if (pendingJson == null) return;

    final pending = List<Map<String, dynamic>>.from(jsonDecode(pendingJson));

    for (final item in pending) {
      try {
        final action = item['action'] as String;
        final data = item['data'] as Map<String, dynamic>;

        switch (action) {
          case 'INSERT':
            await _client.from(table).insert(data);
            break;
          case 'UPDATE':
            await _client.from(table).update(data).eq('id', data['id']);
            break;
          case 'DELETE':
            await _client.from(table).delete().eq('id', data['id']);
            break;
        }

        debugPrint('Synced $action for $table');
      } catch (e) {
        debugPrint('Failed to sync $table: $e');
      }
    }

    // Clear pending after sync
    await prefs.remove(pendingKey);
    debugPrint('Cleared pending sync for $table');
  }

  /// Get count of pending sync items
  Future<int> getPendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('pending_sync_'));

    int total = 0;
    for (final key in keys) {
      final json = prefs.getString(key);
      if (json != null) {
        final list = jsonDecode(json) as List;
        total += list.length;
      }
    }

    return total;
  }

  /// Clear all pending data (for testing)
  Future<void> clearPending() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('pending_sync_'));

    for (final key in keys) {
      await prefs.remove(key);
    }

    debugPrint('Cleared all pending sync data');
  }

  /// Queue attendance for offline sync
  Future<void> queueAttendance({
    required Map<String, dynamic> attendanceData,
  }) async {
    await saveForOffline(
      table: 'attendance',
      action: 'INSERT',
      data: attendanceData,
    );
  }

  /// Queue leave request for offline sync
  Future<void> queueLeaveRequest({
    required Map<String, dynamic> leaveData,
  }) async {
    await saveForOffline(
      table: 'leave_requests',
      action: 'INSERT',
      data: leaveData,
    );
  }
}
