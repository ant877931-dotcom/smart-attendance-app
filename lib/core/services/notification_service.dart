import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Notification Service - Handles push notifications
/// ============================================================
class NotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Send notification to a user
  Future<void> sendNotification({
    required String recipientId,
    required String title,
    required String body,
  }) async {
    try {
      await _supabase.from('notifications').insert({
        'user_id': recipientId,
        'title': title,
        'body': body,
        'is_read': false,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint("Failed to send notification: $e");
    }
  }

  /// Stream real-time notifications for current user
  Stream<List<Map<String, dynamic>>> streamMyNotifications() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const Stream.empty();

    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false);
  }

  /// Mark notification as read
  Future<void> markAsRead(int notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (e) {
      debugPrint("Failed to mark as read: $e");
    }
  }

  /// Get direct superior ID (chain of command)
  Future<String?> getDirectSuperiorId(String userId) async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select('parent_id')
          .eq('id', userId)
          .maybeSingle();

      return response?['parent_id'];
    } catch (e) {
      debugPrint("Error finding superior: $e");
      return null;
    }
  }

  /// Get count of unread notifications
  Future<int> getUnreadCount() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final response = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false)
          .count(CountOption.exact);

      return response.count;
    } catch (e) {
      return 0;
    }
  }
}
