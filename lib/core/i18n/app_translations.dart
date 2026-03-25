import 'package:flutter/material.dart';

/// ============================================================
/// INTERNATIONALIZATION (i18n)
///
/// Multi-language support for the app
/// ============================================================

/// Available locales
enum AppLocale {
  indonesian('id', 'Bahasa Indonesia'),
  english('en', 'English');

  final String code;
  final String name;
  const AppLocale(this.code, this.name);
}

/// Translations data
class AppTranslations {
  final Locale locale;

  AppTranslations(this.locale);

  static AppTranslations? _current;
  static Locale _currentLocale = const Locale('id');

  static AppTranslations get current =>
      _current ??= AppTranslations(_currentLocale);

  static void setLocale(Locale locale) {
    _currentLocale = locale;
    _current = AppTranslations(locale);
  }

  /// Get translated string
  static String tr(String key) {
    return current._translate(key);
  }

  String _translate(String key) {
    // Indonesian translations
    final id = <String, String>{
      // Auth
      'login': 'Masuk',
      'logout': 'Keluar',
      'register': 'Daftar',
      'email': 'Email',
      'password': 'Kata Sandi',
      'confirm_password': 'Konfirmasi Kata Sandi',
      'forgot_password': 'Lupa Kata Sandi?',
      'reset_password': 'Atur Ulang Kata Sandi',

      // Common
      'save': 'Simpan',
      'cancel': 'Batal',
      'delete': 'Hapus',
      'edit': 'Edit',
      'search': 'Cari',
      'filter': 'Filter',
      'loading': 'Memuat...',
      'error': 'Terjadi Kesalahan',
      'success': 'Berhasil',
      'confirm': 'Konfirmasi',
      'yes': 'Ya',
      'no': 'Tidak',

      // Attendance
      'check_in': 'Absen Masuk',
      'check_out': 'Absen Pulang',
      'attendance': 'Kehadiran',
      'history': 'Riwayat',
      'status': 'Status',
      'present': 'Hadir',
      'absent': 'Tidak Hadir',
      'late': 'Terlambat',
      'leave': 'Cuti',

      // Dashboard
      'dashboard': 'Dasbor',
      'overview': 'Ringkasan',
      'statistics': 'Statistik',
      'reports': 'Laporan',

      // Profile
      'profile': 'Profil',
      'settings': 'Pengaturan',
      'notifications': 'Notifikasi',
      'security': 'Keamanan',
      'change_password': 'Ubah Kata Sandi',
      'two_factor': 'Verifikasi Dua Faktor',

      // Errors
      'network_error': 'Kesalahan Jaringan',
      'server_error': 'Kesalahan Server',
      'unauthorized': 'Tidak Authorized',
      'not_found': 'Tidak Ditemukan',

      // Validation
      'required': 'Wajib Diisi',
      'invalid_email': 'Email Tidak Valid',
      'invalid_password': 'Kata Sandi Lemah',
      'password_mismatch': 'Kata Sandi Tidak Cocok',
      'min_length': 'Minimal {min} karakter',
    };

    // English translations
    final en = <String, String>{
      // Auth
      'login': 'Login',
      'logout': 'Logout',
      'register': 'Register',
      'email': 'Email',
      'password': 'Password',
      'confirm_password': 'Confirm Password',
      'forgot_password': 'Forgot Password?',
      'reset_password': 'Reset Password',

      // Common
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'search': 'Search',
      'filter': 'Filter',
      'loading': 'Loading...',
      'error': 'An Error Occurred',
      'success': 'Success',
      'confirm': 'Confirm',
      'yes': 'Yes',
      'no': 'No',

      // Attendance
      'check_in': 'Check In',
      'check_out': 'Check Out',
      'attendance': 'Attendance',
      'history': 'History',
      'status': 'Status',
      'present': 'Present',
      'absent': 'Absent',
      'late': 'Late',
      'leave': 'Leave',

      // Dashboard
      'dashboard': 'Dashboard',
      'overview': 'Overview',
      'statistics': 'Statistics',
      'reports': 'Reports',

      // Profile
      'profile': 'Profile',
      'settings': 'Settings',
      'notifications': 'Notifications',
      'security': 'Security',
      'change_password': 'Change Password',
      'two_factor': 'Two-Factor Authentication',

      // Errors
      'network_error': 'Network Error',
      'server_error': 'Server Error',
      'unauthorized': 'Unauthorized',
      'not_found': 'Not Found',

      // Validation
      'required': 'Required',
      'invalid_email': 'Invalid Email',
      'invalid_password': 'Weak Password',
      'password_mismatch': 'Password Mismatch',
      'min_length': 'Minimum {min} characters',
    };

    final translations = locale.languageCode == 'id' ? id : en;
    return translations[key] ?? key;
  }
}

/// Extension for easy translation
extension TranslateExtension on String {
  String get tr => AppTranslations.tr(this);
}

/// Language selector widget
class LanguageSelector extends StatelessWidget {
  final Locale? currentLocale;
  final ValueChanged<Locale> onChanged;

  const LanguageSelector({
    super.key,
    this.currentLocale,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButton<Locale>(
      value: currentLocale ?? AppTranslations.current.locale,
      items: AppLocale.values.map((locale) {
        return DropdownMenuItem(
          value: Locale(locale.code),
          child: Text(locale.name),
        );
      }).toList(),
      onChanged: (locale) {
        if (locale != null) {
          onChanged(locale);
        }
      },
    );
  }
}
