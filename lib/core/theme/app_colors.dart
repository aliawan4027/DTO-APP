import 'package:flutter/material.dart';

/// Design tokens - all colors used in the app
/// DO NOT use hard-coded colors in screens - always use these constants
class AppColors {
  // Primary colors
  static Color _accent = const Color(0xFF1C75BC);

  static Color get primaryBlue => _accent;
  static Color get primaryDark => Color.lerp(_accent, Colors.black, 0.18)!;
  static Color get focusBorder => _accent;
  static Color get focusRing => _accent.withValues(alpha: 0.25);

  static void setAccent(Color color) => _accent = color;

  // Surface colors - LIGHT MODE
  static const Color sidebarDark = Color(0xFF23272E);
  static const Color pageBackground = Color(
    0xFFFFFFFF,
  ); // Pure white for light mode
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);

  // Surface colors - DARK MODE
  static const Color darkNavyBlue = Color(
    0xFF1A2332,
  ); // Dark Navy Blue for scaffold and tables
  static const Color darkSurface = Color(
    0xFF233244,
  ); // Slightly lighter for cards
  static const Color darkBorder = Color(0xFF3D4B5F);
  static const Color darkSidebarDark = Color(0xFF0F1419);

  // Text colors - LIGHT MODE
  static const Color textPrimary = Color(0xFF1F2933);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Text colors - DARK MODE
  static const Color darkTextPrimary = Color(
    0xFFFFFFFF,
  ); // Pure white for maximum contrast
  static const Color darkTextSecondary = Color(0xFFD1D9E6);
  static const Color darkTextMuted = Color(0xFF9BA8BC);

  // Semantic colors
  static const Color danger = Color(0xFFE8412C);
  static const Color success = Color(0xFF00C875);
  static const Color warning = Color(0xFFF59E0B);

  // Status colors
  static const Color statusOpen = Color(0xFF64748B);
  static const Color statusRfq = Color(0xFF7C3AED);
  static const Color statusLive = Color(0xFF2563EB);
  static const Color statusSuccessful = Color(0xFF15803D);
  static const Color statusUnsuccessful = Color(0xFFD97706);
  static const Color statusPostTenderRevision = Color(0xFFEA580C);
  static const Color statusOnHold = Color(0xFF0F766E);

  // Project size chip colors (NEW values per requirements)
  static const Color sizeVeryLow = Color(0xFFF5A623); // Orange
  static const Color sizeLow = Color(0xFFFDD835); // Yellow (dark text needed)
  static const Color sizeMedium = Color(0xFF1E5BD7); // Blue
  static const Color sizeLarge = Color(0xFFF36CAE); // Pink
  static const Color sizeSignificant = Color(0xFFE53935); // RED
  static const Color sizeBumper = Color(0xFF2DBE60); // Green

  // Hover and focus states
  static const Color hoverBackground = Color(0xFFF8FAFC);
  // Input colors
  static const Color inputBorder = Color(0xFFCBD5E1);
  static const Color inputBackground = surface;

  // Toast/SnackBar
  static const Color toastBackground = Color(0xFF1A2433);

  // Table
  static const Color tableHeader = Color(0xFFF8FAFC);
  static const Color tableRowHover = hoverBackground;
  static const Color tableTotalRow = Color(0xFFEFF6FF);
}
