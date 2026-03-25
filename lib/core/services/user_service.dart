import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. AMBIL SEMUA USER DENGAN FILTER ROLE & RELASI
  Future<List<Map<String, dynamic>>> fetchAllUsers() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      // Ambil Profil Pengakses untuk filter data
      final myProfile = await _supabase
          .from('user_profiles')
          .select('role, group_id, team_id, sub_team_id')
          .eq('id', user.id)
          .single();

      final String myRole = myProfile['role'] ?? 'employee';

      // Query Dasar dengan Join Relasi
      var query = _supabase.from('user_profiles').select('''
        *,
        groups(group_name),
        teams(team_name),
        sub_teams(sub_team_name),
        superior:parent_id(full_name)
      ''');

      // Filter berdasarkan Hirarki (Scoping)
      if (myRole == 'division_head') {
        query = query.eq('group_id', myProfile['group_id']);
      } else if (myRole == 'team_lead') {
        query = query.eq('team_id', myProfile['team_id']);
      } else if (myRole == 'sub_team_lead') {
        query = query.eq('sub_team_id', myProfile['sub_team_id']);
      } else if (myRole == 'employee') {
        query = query.eq('id', user.id);
      }

      final response = await query.order('full_name');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("❌ Error UserService.fetchAllUsers: $e");
      return [];
    }
  }

  // 2. UPDATE ROLE & UNIT
  Future<void> updateUserRole({
    required String userId,
    required String newRole,
    String? groupId,
    String? teamId,
    String? subTeamId,
    String? parentId,
  }) async {
    await _supabase
        .from('user_profiles')
        .update({
          'role': newRole,
          'group_id': groupId,
          'team_id': teamId,
          'sub_team_id': subTeamId,
          'parent_id': parentId,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId);
  }

  // 3. FETCH DROPDOWNS
  Future<List<Map<String, dynamic>>> fetchDivisions() async {
    final res = await _supabase
        .from('groups')
        .select('id, group_name')
        .order('group_name');
    return List<Map<String, dynamic>>.from(res);
  }

  // Perbaikan pada file lib/core/services/user_service.dart
  Future<List<Map<String, dynamic>>> fetchTeams(String divId) async {
    try {
      final res = await _supabase
          .from('teams')
          .select('id, team_name')
          // 👇 GANTI 'group_id' MENJADI 'division_id' JIKA ITU NAMA DI DATABASE ANDA
          .eq('division_id', divId)
          .order('team_name');
      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint("❌ Error fetchTeams: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchSubTeams(String teamId) async {
    try {
      final res = await _supabase
          .from('sub_teams')
          .select('id, sub_team_name')
          .eq('team_id', teamId) // Pastikan ini 'team_id' di database
          .order('sub_team_name');
      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint("❌ Error fetchSubTeams: $e");
      return [];
    }
  }

  // Ambil calon atasan (semua kecuali employee biasa)
  Future<List<Map<String, dynamic>>> fetchPotentialSuperiors() async {
    final res = await _supabase
        .from('user_profiles')
        .select('id, full_name')
        .neq('role', 'employee')
        .order('full_name');
    return List<Map<String, dynamic>>.from(res);
  }
}
