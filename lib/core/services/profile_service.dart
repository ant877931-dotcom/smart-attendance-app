import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Profile Service - Handles user profile operations
/// ============================================================
class ProfileService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Fetch current user role
  Future<String?> fetchUserRole() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from('user_profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      if (response == null) return 'employee';
      return response['role']?.toString().toLowerCase();
    } catch (e) {
      debugPrint("Error fetching role: $e");
      return null;
    }
  }

  /// Fetch complete user profile with hierarchy data
  Future<Map<String, dynamic>?> fetchUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from('user_profiles')
          .select('''
            *,
            groups(group_name),
            teams(team_name),
            sub_teams(sub_team_name)
          ''')
          .eq('id', user.id)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      return null;
    }
  }

  /// Update user profile data
  Future<String?> updateUserProfile({
    required String fullName,
    required int umur,
    required String jenisKelamin,
    required String pendidikan,
    required String statusPernikahan,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return "User tidak ditemukan.";

    try {
      await _client
          .from('user_profiles')
          .update({
            'full_name': fullName,
            'umur': umur,
            'jenis_kelamin': jenisKelamin,
            'pendidikan': pendidikan,
            'status_pernikahan': statusPernikahan,
          })
          .eq('id', user.id);

      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}
