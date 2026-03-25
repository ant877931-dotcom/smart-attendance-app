import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================================
/// Theme Service - Manages Light/Dark Mode persistence
/// ============================================================
class ThemeService {
  static const String _themeKey = 'theme_mode';

  /// Get saved theme mode from local storage
  static Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedTheme = prefs.getString(_themeKey);

    switch (savedTheme) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }

  /// Save theme mode to local storage
  static Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    String themeValue;

    switch (mode) {
      case ThemeMode.dark:
        themeValue = 'dark';
        break;
      case ThemeMode.light:
        themeValue = 'light';
        break;
      case ThemeMode.system:
        themeValue = 'system';
        break;
    }

    await prefs.setString(_themeKey, themeValue);
  }
}
