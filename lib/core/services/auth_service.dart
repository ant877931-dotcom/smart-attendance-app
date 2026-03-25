import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/models/user_profile.dart';

/// ============================================================
/// Auth Service - Handles authentication operations
/// ============================================================
class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get current authenticated user
  User? getCurrentUser() => _supabase.auth.currentUser;

  /// Sign up new user with registration token
  Future<String?> signUpWithToken({
    required String email,
    required String password,
    required String fullName,
    required String tokenInput,
    required int umur,
    required String jenisKelamin,
    required String pendidikan,
    required String statusPernikahan,
  }) async {
    try {
      String? determinedRole;
      String? determinedGroupId;
      String? determinedTeamId;
      String? determinedSubTeamId;
      bool isFromRegTokenTable = false;

      final cleanToken = tokenInput.trim().toUpperCase();

      // 1. Search in registration_tokens table
      final regTokenData = await _supabase
          .from('registration_tokens')
          .select('role, group_id, team_id, sub_team_id, is_used')
          .eq('token', cleanToken)
          .maybeSingle();

      if (regTokenData != null) {
        if (regTokenData['is_used'] == true) return "Token sudah terpakai.";

        determinedRole = regTokenData['role'];
        determinedGroupId = regTokenData['group_id'];
        determinedTeamId = regTokenData['team_id'];
        determinedSubTeamId = regTokenData['sub_team_id'];
        isFromRegTokenTable = true;
      } else {
        // 2. Search in groups table
        final groupData = await _supabase
            .from('groups')
            .select('id')
            .eq('group_token', cleanToken)
            .maybeSingle();

        if (groupData != null) {
          determinedRole = 'employee';
          determinedGroupId = groupData['id'];
        } else {
          return "Token '$cleanToken' tidak valid.";
        }
      }

      // 3. Create auth user
      final AuthResponse res = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (res.user == null) return "Gagal mendaftarkan akun Auth.";

      // 4. Create user profile
      await _supabase.from('user_profiles').upsert({
        'id': res.user!.id,
        'username': email.split('@')[0],
        'full_name': fullName,
        'role': determinedRole,
        'group_id': determinedGroupId,
        'team_id': determinedTeamId,
        'sub_team_id': determinedSubTeamId,
        'umur': umur,
        'jenis_kelamin': jenisKelamin,
        'pendidikan': pendidikan,
        'status_pernikahan': statusPernikahan,
      }, onConflict: 'id');

      // 5. Update token status
      if (isFromRegTokenTable) {
        await _supabase
            .from('registration_tokens')
            .update({'is_used': true})
            .eq('token', cleanToken);
      }

      return null;
    } on AuthException catch (e) {
      // AuthExceptions are usually safe and informative for the user.
      debugPrint("AuthService (AuthException): ${e.message}");
      return e.message;
    } on PostgrestException catch (e) {
      // PostgrestExceptions contain database-specific details that should not be shown.
      debugPrint("AuthService (PostgrestException): ${e.message}");
      return 'Terjadi kesalahan pada server. Silakan coba lagi nanti.';
    } catch (e) {
      // Catch-all for any other unexpected errors.
      debugPrint("AuthService (Generic): $e");
      return 'Terjadi kesalahan yang tidak terduga. Hubungi dukungan jika masalah berlanjut.';
    }
  }

  /// Fetch current user profile with hierarchy data
  Future<UserProfile?> fetchCurrentUserProfile() async {
    final user = getCurrentUser();
    if (user == null) return null;

    try {
      final response = await _supabase
          .from('user_profiles')
          .select('''
            *,
            groups(group_name),
            teams(team_name),
            sub_teams(sub_team_name)
          ''')
          .eq('id', user.id)
          .maybeSingle();

      if (response == null) return null;
      return UserProfile.fromMap(response);
    } catch (e) {
      debugPrint("Fetch Profile Error: $e");
      return null;
    }
  }

  /// Sign out current user
  Future<void> signOut() async => await _supabase.auth.signOut();
}
