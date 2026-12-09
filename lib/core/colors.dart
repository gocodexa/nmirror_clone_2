import 'package:flutter/material.dart';

/// Place this file at: lib/core/theme/colors.dart
///
/// Used by the profile form as:
///   AppColors.primary, AppColors.background, AppColors.error,
///   AppColors.success, AppColors.textPrimary, AppColors.textSecondary
class AppColors {
  AppColors._(); // no instances

  // ── Brand ───────────────────────────────────────────────
  // ──────────────────
  /// Brand green (same family as the home screen's 0xFF00D26A, slightly
  /// darker so white text on buttons / selected steps stays readable).
  static const Color primary = Colors.pink;
  static const Color primaryDark = Color(0xFFC2185B);
  static const Color primaryLight = Colors.pinkAccent;

  // ── Surfaces (light theme used by the profile form) ───────────────────────
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // ── Text ──────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);
  static const Color textOnPrimary = Colors.white;

  // ── Status ────────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  // ── Dark theme (home / player screens) ────────────────────────────────────
  static const Color darkBackground = Color(0xFF111216);
  static const Color darkCard = Color(0xFF1E2028);
  static const Color darkGrey = Color(0xFF8E8E93);
  static const Color darkGreen = Color(0xFF00D26A);
  static const Color ratingStar = Color(0xFFFFC107);
}