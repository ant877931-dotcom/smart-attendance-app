import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Audit Service - Tracks user actions for security
/// ============================================================
class AuditService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Log an action to the audit trail
  Future<void> logAction({
    required String action,
    required String tableName,
    String? recordId,
    Map<String, dynamic>? previousData,
    Map<String, dynamic>? newData,
    String? ipAddress,
    String? userAgent,
  }) async {
    try {
      final user = _supabase.auth.currentUser;

      await _supabase.from('audit_logs').insert({
        'user_id': user?.id,
        'action': action,
        'table_name': tableName,
        'record_id': recordId,
        'previous_data': previousData?.toString(),
        'new_data': newData?.toString(),
        'ip_address': ipAddress,
        'user_agent': userAgent,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      // Log error but don't throw - audit should not break app
      debugPrint("Audit Log Error: $e");
    }
  }

  /// Common audit actions
  Future<void> logCreate(
    String tableName,
    String recordId,
    Map<String, dynamic> data,
  ) async {
    await logAction(
      action: 'CREATE',
      tableName: tableName,
      recordId: recordId,
      newData: data,
    );
  }

  Future<void> logUpdate(
    String tableName,
    String recordId,
    Map<String, dynamic> previousData,
    Map<String, dynamic> newData,
  ) async {
    await logAction(
      action: 'UPDATE',
      tableName: tableName,
      recordId: recordId,
      previousData: previousData,
      newData: newData,
    );
  }

  Future<void> logDelete(
    String tableName,
    String recordId,
    Map<String, dynamic> previousData,
  ) async {
    await logAction(
      action: 'DELETE',
      tableName: tableName,
      recordId: recordId,
      previousData: previousData,
    );
  }

  Future<void> logLogin() async {
    await logAction(action: 'LOGIN', tableName: 'auth.users');
  }

  Future<void> logLogout() async {
    await logAction(action: 'LOGOUT', tableName: 'auth.users');
  }

  Future<void> logAttendance(
    String action,
    String attendanceId,
    Map<String, dynamic> data,
  ) async {
    await logAction(
      action: action,
      tableName: 'attendance',
      recordId: attendanceId,
      newData: data,
    );
  }
}
