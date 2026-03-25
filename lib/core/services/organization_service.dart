import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrganizationService {
  final SupabaseClient _supabase;

  OrganizationService({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  /// Ambil data profil staf berdasarkan hierarki pimpinan
  Future<List<Map<String, dynamic>>> fetchUserProfilesByHierarchy({
    required Map<String, dynamic> leaderProfile,
    String? gender,
    String? education,
    String? ageRange,
  }) async {
    try {
      final String role = (leaderProfile['role'] ?? '')
          .toString()
          .toLowerCase();
      var query = _supabase
          .from('user_profiles')
          .select(
            '*, groups(group_name), teams(team_name), sub_teams(sub_team_name)',
          );

      if (role == 'division_head' || role == 'group_head') {
        query = query.eq('group_id', leaderProfile['group_id']);
      } else if (role == 'team_lead' || role == 'team_head') {
        query = query.eq('team_id', leaderProfile['team_id']);
      } else if (role == 'sub_team_lead') {
        query = query.eq('sub_team_id', leaderProfile['sub_team_id']);
      }

      if (gender != null) query = query.eq('jenis_kelamin', gender);
      if (education != null) query = query.eq('pendidikan', education);
      if (ageRange != null) {
        if (ageRange == "< 20")
          query = query.lt('umur', 20);
        else if (ageRange == "20-30")
          query = query.gte('umur', 20).lte('umur', 30);
        else if (ageRange == "> 30")
          query = query.gt('umur', 30);
      }

      final res = await query.order('full_name', ascending: true);
      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint(
        "❌ Error OrganizationService.fetchUserProfilesByHierarchy: $e",
      );
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchAllRegisteredUsers() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      final profile = await _supabase
          .from('user_profiles')
          .select('role, group_id, team_id, sub_team_id')
          .eq('id', user.id)
          .single();

      final String role = profile['role'];
      var query = _supabase.from('user_profiles').select('''
        *, 
        groups(group_name), 
        teams(team_name), 
        sub_teams(sub_team_name)
      ''');

      if (role == 'division_head') {
        query = query.eq('group_id', profile['group_id']);
      } else if (role == 'team_lead') {
        query = query.eq('team_id', profile['team_id']);
      } else if (role == 'sub_team_lead') {
        query = query.eq('sub_team_id', profile['sub_team_id']);
      } else if (role != 'super_admin') {
        query = query.eq('id', user.id);
      }

      final response = await query.order('full_name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("❌ Error OrganizationService.fetchAllRegisteredUsers: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchGroups() async {
    final response = await _supabase
        .from('groups')
        .select('*, user_profiles(full_name, role)');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateUserProfile({
    required String userId,
    required String role,
    String? groupId,
  }) async {
    await _supabase
        .from('user_profiles')
        .update({'role': role, 'group_id': groupId})
        .eq('id', userId);
  }

  Future<List<Map<String, dynamic>>> fetchAllProfiles() async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select('*, groups(id, group_name)')
          .order('full_name');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Gagal mengambil data profil: $e');
    }
  }

  Future<String?> getCurrentUserGroupId() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    final res = await _supabase
        .from('user_profiles')
        .select('group_id')
        .eq('id', user.id)
        .maybeSingle();
    return res?['group_id'] as String?;
  }

  Future<void> createGroup(String groupName) async {
    final token = _generateRandomToken(8);
    await _supabase.from('groups').insert({
      'group_name': groupName,
      'group_token': token,
      'latitude': 0.0,
      'longitude': 0.0,
      'radius_meters': 100,
    });
  }

  Future<void> updateGroup(String groupId, String newName) async {
    await _supabase
        .from('groups')
        .update({'group_name': newName})
        .eq('id', groupId);
  }

  Future<void> deleteGroup(String groupId) async {
    await _supabase.from('groups').delete().eq('id', groupId);
  }

  Future<List<Map<String, dynamic>>> fetchGroupMembers(String groupId) async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select()
          .eq('group_id', groupId)
          .eq('role', 'user')
          .order('full_name');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      return [];
    }
  }

  String _generateRandomToken(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
      ),
    );
  }
}
