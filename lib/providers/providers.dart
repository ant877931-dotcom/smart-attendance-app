import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/models/user_profile.dart';
import 'package:smart_attendance/core/services/theme_service.dart';

/// ============================================================
/// Core Providers - Riverpod State Management
/// ============================================================

/// Supabase Client Provider
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Auth State Provider
final authStateProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

/// Current User Provider
final currentUserProvider = Provider<User?>((ref) {
  return Supabase.instance.client.auth.currentUser;
});

/// Is Authenticated Provider
final isAuthenticatedProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user != null;
});

/// ============================================================
/// User Profile Providers
/// ============================================================

/// User Profile Provider
final userProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final response = await Supabase.instance.client
      .from('user_profiles')
      .select()
      .eq('id', user.id)
      .maybeSingle();

  if (response == null) return null;
  return UserProfile.fromMap(response);
});

/// User Role Provider
final userRoleProvider = FutureProvider<String?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final response = await Supabase.instance.client
      .from('user_profiles')
      .select('role')
      .eq('id', user.id)
      .maybeSingle();

  return response?['role']?.toString();
});

/// ============================================================
/// Attendance Providers
/// ============================================================

/// Today's Attendance Provider
final todayAttendanceProvider = FutureProvider<Map<String, dynamic>?>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final today = DateTime.now().toIso8601String().split('T')[0];

  final response = await Supabase.instance.client
      .from('attendance')
      .select()
      .eq('user_id', user.id)
      .like('check_in_time', '$today%')
      .maybeSingle();

  return response;
});

/// Attendance History Provider
final attendanceHistoryProvider =
    FutureProvider.family<List<Map<String, dynamic>>, int>((ref, limit) async {
      final user = ref.watch(currentUserProvider);
      if (user == null) return [];

      final response = await Supabase.instance.client
          .from('attendance')
          .select()
          .eq('user_id', user.id)
          .order('check_in_time', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    });

/// ============================================================
/// Activity Providers
/// ============================================================

/// Today's Activities Provider
final todayActivitiesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final today = DateTime.now().toIso8601String().split('T')[0];

  final response = await Supabase.instance.client
      .from('activities')
      .select()
      .eq('date', today)
      .eq('is_active', true)
      .order('start_time', ascending: true);

  return List<Map<String, dynamic>>.from(response);
});

/// ============================================================
/// Notification Providers
/// ============================================================

/// Unread Notifications Count
final unreadNotificationCountProvider = FutureProvider<int>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return 0;

  final response = await Supabase.instance.client
      .from('notifications')
      .select('id')
      .eq('user_id', user.id)
      .eq('is_read', false);

  return (response as List).length;
});

/// Recent Notifications Provider
final recentNotificationsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];

  final response = await Supabase.instance.client
      .from('notifications')
      .select()
      .eq('user_id', user.id)
      .order('created_at', ascending: false)
      .limit(20);

  return List<Map<String, dynamic>>.from(response);
});

/// ============================================================
/// Theme Provider - Riverpod Version
/// ============================================================

/// Theme Mode Provider
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _loadTheme();
    // Return a default value; the UI will rebuild once _loadTheme completes.
    return ThemeMode.system;
  }

  Future<void> _loadTheme() async {
    state = await ThemeService.getThemeMode();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state != mode) {
      state = mode;
      await ThemeService.setThemeMode(mode);
    }
  }

  Future<void> toggleTheme() async {
    if (state == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }
}
