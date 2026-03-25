import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Overtime Service - Manages overtime records
/// ============================================================
class OvertimeService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Request overtime
  Future<String?> requestOvertime({
    required int activityId,
    required DateTime date,
    required DateTime startTime,
    required DateTime endTime,
    required String reason,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return "User tidak ditemukan";

      await _supabase.from('overtime_records').insert({
        'user_id': user.id,
        'activity_id': activityId,
        'date': date.toIso8601String().split('T')[0],
        'start_time': startTime.toUtc().toIso8601String(),
        'end_time': endTime.toUtc().toIso8601String(),
        'duration_minutes': endTime.difference(startTime).inMinutes,
        'reason': reason,
        'status': 'pending',
      });

      return null;
    } catch (e) {
      debugPrint("Overtime request error: $e");
      return "Gagal mengajukan overtime: $e";
    }
  }

  /// Get user's overtime requests
  Future<List<Map<String, dynamic>>> getMyOvertimeRequests() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      final response = await _supabase
          .from('overtime_records')
          .select('*, activities(title)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Get overtime error: $e");
      return [];
    }
  }

  /// Get overtime requests for approval (manager view)
  Future<List<Map<String, dynamic>>> getPendingOvertimeRequests({
    String? groupId,
  }) async {
    try {
      var query = _supabase
          .from('overtime_records')
          .select(
            '*, user_profiles(full_name, groups(group_name)), activities(title)',
          )
          .eq('status', 'pending');

      if (groupId != null) {
        query = query.eq('user_profiles.group_id', groupId);
      }

      final response = await query.order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Get pending overtime error: $e");
      return [];
    }
  }

  /// Approve overtime request
  Future<String?> approveOvertime(String overtimeId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return "User tidak ditemukan";

      await _supabase
          .from('overtime_records')
          .update({
            'status': 'approved',
            'approved_by': user.id,
            'approved_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', overtimeId);

      return null;
    } catch (e) {
      debugPrint("Approve overtime error: $e");
      return "Gagal menyetujui overtime: $e";
    }
  }

  /// Reject overtime request
  Future<String?> rejectOvertime(String overtimeId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return "User tidak ditemukan";

      await _supabase
          .from('overtime_records')
          .update({
            'status': 'rejected',
            'approved_by': user.id,
            'approved_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', overtimeId);

      return null;
    } catch (e) {
      debugPrint("Reject overtime error: $e");
      return "Gagal menolak overtime: $e";
    }
  }

  /// Get overtime statistics for user
  Future<Map<String, int>> getMyOvertimeStats() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null)
        return {'total': 0, 'approved': 0, 'pending': 0, 'rejected': 0};

      final response = await _supabase
          .from('overtime_records')
          .select('status')
          .eq('user_id', user.id);

      final List<dynamic> data = response;
      return {
        'total': data.length,
        'approved': data.where((e) => e['status'] == 'approved').length,
        'pending': data.where((e) => e['status'] == 'pending').length,
        'rejected': data.where((e) => e['status'] == 'rejected').length,
      };
    } catch (e) {
      debugPrint("Get overtime stats error: $e");
      return {'total': 0, 'approved': 0, 'pending': 0, 'rejected': 0};
    }
  }
}
