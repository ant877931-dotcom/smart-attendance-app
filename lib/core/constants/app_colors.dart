import 'package:flutter/material.dart';

/// ============================================================
/// App Color Palette - Centralized color definitions
/// ============================================================
class AppColors {
  AppColors._();

  // ============================================
  // PRIMARY COLORS (Light Mode)
  // ============================================
  static const Color emeraldPrimary = Color(0xFF2D5A27);
  static const Color emeraldDark = Color(0xFF1B4332);
  static const Color emeraldLight = Color(0xFF4E8C45);

  // ============================================
  // BACKGROUND COLORS (Light Mode)
  // ============================================
  static const Color creamBg = Color(0xFFFBFBFB);
  static const Color white = Colors.white;
  static const Color black = Colors.black;

  // ============================================
  // TEXT COLORS (Light Mode)
  // ============================================
  static const Color textPrimary = Color(0xFF000000); // Pure black
  static const Color textSecondary = Color(
    0xFF333333,
  ); // Dark gray (bukan abu-abu)
  static const Color textHint = Color(0xFF666666); // Medium gray

  // ============================================
  // STATUS COLORS
  // ============================================
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA726);
  static const Color info = Color(0xFF2196F3);

  // ============================================
  // BORDER & DIVIDER
  // ============================================
  static const Color borderLight = Color(0xFFE0E0E0);
  static const Color divider = Color(0xFFEEEEEE);

  // ============================================
  // GRADIENT (Optional use)
  // ============================================
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [emeraldPrimary, emeraldLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ============================================
  // SHADOW COLORS
  // ============================================
  static Color shadowLight = Colors.black.withOpacity(0.04);
  static Color shadowMedium = Colors.black.withOpacity(0.08);

  // ============================================
  // DARK MODE COLORS
  // ============================================

  // Dark Mode - Background
  static const Color darkBg = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkCard = Color(0xFF2C2C2C);

  // Dark Mode - Text
  static const Color darkTextPrimary = Color(0xFFE1E1E1);
  static const Color darkTextSecondary = Color(0xFFB0B0B0);
  static const Color darkTextHint = Color(0xFF757575);

  // Dark Mode - Border
  static const Color darkBorder = Color(0xFF3D3D3D);
  static const Color darkDivider = Color(0xFF2D2D2D);

  // Dark Mode - Emerald variant (slightly brighter for dark backgrounds)
  static const Color darkEmeraldPrimary = Color(0xFF4CAF50);
  static const Color darkEmeraldLight = Color(0xFF81C784);
}
