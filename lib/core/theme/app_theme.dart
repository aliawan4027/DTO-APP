import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Design tokens - all text styles, spacing, and theme configuration
/// DO NOT use hard-coded styles in screens - always use these constants
class AppTheme {
  static ThemeData applyAccent(ThemeData theme, Color accent) => theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(primary: accent, secondary: accent),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: theme.elevatedButtonTheme.style?.copyWith(
        backgroundColor: WidgetStatePropertyAll(accent),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: theme.textButtonTheme.style?.copyWith(
        foregroundColor: WidgetStatePropertyAll(accent),
      ),
    ),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusInput),
        borderSide: BorderSide(color: accent, width: 2),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? accent : null,
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? accent : null,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? accent : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? accent.withValues(alpha: 0.5)
            : null,
      ),
    ),
  );
  // Spacing scale
  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing32 = 32.0;

  // Border radius
  static const double radiusCard = 12.0;
  static const double radiusInput = 8.0;
  static const double radiusButton = 8.0;
  static const double radiusChip = 100.0; // Fully rounded

  // Component sizes
  static const double inputHeight = 44.0;
  static const double buttonHeightSmall = 36.0;
  static const double buttonHeightMedium = 40.0;
  static const double buttonHeightLarge = 48.0;
  static const double headerHeight = 72.0;
  static const double sidebarWidth = 270.0;
  static const double sidebarCollapsedWidth = 64.0;

  // Minimum window size
  static const double minWindowWidth = 900.0;
  static const double minWindowHeight = 600.0;

  // Text styles - using Inter font via Google Fonts - Increased sizes for better readability
  static TextStyle heading1 = GoogleFonts.inter(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  static TextStyle heading2 = GoogleFonts.inter(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  static TextStyle heading3 = GoogleFonts.inter(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle heading4 = GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static TextStyle caption = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  static TextStyle eyebrow = GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryBlue,
    letterSpacing: 1.2,
  );

  static TextStyle buttonText = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );

  static TextStyle tableHeader = GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
    color: AppColors.textSecondary,
  );

  // Card decoration
  static BoxDecoration cardDecoration = BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(radiusCard),
    border: Border.all(color: AppColors.border, width: 1),
    boxShadow: const [
      BoxShadow(color: Color(0x14101828), blurRadius: 3, offset: Offset(0, 1)),
    ],
  );

  // Input decoration
  static InputDecorationTheme inputDecorationTheme = InputDecorationTheme(
    filled: true,
    fillColor: AppColors.inputBackground,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: spacing12,
      vertical: spacing12,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInput),
      borderSide: const BorderSide(color: AppColors.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInput),
      borderSide: const BorderSide(color: AppColors.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInput),
      borderSide: BorderSide(color: AppColors.focusBorder, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInput),
      borderSide: const BorderSide(color: AppColors.danger),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInput),
      borderSide: const BorderSide(color: AppColors.danger, width: 2),
    ),
    errorStyle: GoogleFonts.inter(fontSize: 11, color: AppColors.danger),
  );

  // Theme data
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.pageBackground,
      colorScheme: ColorScheme.light(
        primary: AppColors.primaryBlue,
        secondary: AppColors.primaryDark,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
      textTheme: GoogleFonts.interTextTheme(
        TextTheme(
          displayLarge: heading1,
          displayMedium: heading2,
          displaySmall: heading3,
          headlineMedium: heading4,
          bodyLarge: bodyLarge,
          bodyMedium: bodyMedium,
          bodySmall: bodySmall,
          labelSmall: caption,
        ),
      ),
      inputDecorationTheme: inputDecorationTheme,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: AppColors.surface,
          minimumSize: const Size(0, buttonHeightMedium),
          padding: const EdgeInsets.symmetric(horizontal: spacing16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(0, buttonHeightMedium),
          padding: const EdgeInsets.symmetric(horizontal: spacing16),
          side: const BorderSide(color: AppColors.inputBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryBlue,
          minimumSize: const Size(0, buttonHeightMedium),
          padding: const EdgeInsets.symmetric(horizontal: spacing16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: buttonText,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.toastBackground,
        contentTextStyle: bodyMedium.copyWith(color: AppColors.surface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusInput),
        ),
      ),
      // Always-visible scrollbars for mouse/non-touch users
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all(true),
        trackVisibility: WidgetStateProperty.all(true),
        thickness: WidgetStateProperty.all(8),
        radius: const Radius.circular(4),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.primaryBlue.withValues(alpha: 0.8);
          }
          return AppColors.primaryBlue.withValues(alpha: 0.4);
        }),
        trackColor: WidgetStateProperty.all(
          AppColors.primaryBlue.withValues(alpha: 0.08),
        ),
        trackBorderColor: WidgetStateProperty.all(
          AppColors.primaryBlue.withValues(alpha: 0.12),
        ),
        interactive: true,
        crossAxisMargin: 2,
        mainAxisMargin: 4,
      ),
    );
  }

  // Dark theme
  static ThemeData get darkTheme {
    final darkHeading1 = heading1.copyWith(color: AppColors.darkTextPrimary);
    final darkHeading2 = heading2.copyWith(color: AppColors.darkTextPrimary);
    final darkHeading3 = heading3.copyWith(color: AppColors.darkTextPrimary);
    final darkHeading4 = heading4.copyWith(color: AppColors.darkTextPrimary);
    final darkBodyLarge = bodyLarge.copyWith(color: AppColors.darkTextPrimary);
    final darkBodyMedium = bodyMedium.copyWith(
      color: AppColors.darkTextPrimary,
    );
    final darkBodySmall = bodySmall.copyWith(
      color: AppColors.darkTextSecondary,
    );
    final darkCaption = caption.copyWith(color: AppColors.darkTextMuted);

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.darkNavyBlue,
      colorScheme: ColorScheme.dark(
        primary: AppColors.primaryBlue,
        secondary: AppColors.primaryDark,
        surface: AppColors.darkSurface,
        error: AppColors.danger,
      ),
      textTheme: GoogleFonts.interTextTheme(
        TextTheme(
          displayLarge: darkHeading1,
          displayMedium: darkHeading2,
          displaySmall: darkHeading3,
          headlineMedium: darkHeading4,
          bodyLarge: darkBodyLarge,
          bodyMedium: darkBodyMedium,
          bodySmall: darkBodySmall,
          labelSmall: darkCaption,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacing12,
          vertical: spacing12,
        ),
        // WHITE TEXT IN DARK MODE
        hintStyle: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.darkTextMuted,
        ),
        labelStyle: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.darkTextSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: BorderSide(color: AppColors.focusBorder, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
        errorStyle: GoogleFonts.inter(fontSize: 11, color: AppColors.danger),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, buttonHeightMedium),
          padding: const EdgeInsets.symmetric(horizontal: spacing16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          backgroundColor: AppColors.darkSurface,
          minimumSize: const Size(0, buttonHeightMedium),
          padding: const EdgeInsets.symmetric(horizontal: spacing16),
          side: const BorderSide(color: AppColors.darkBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryBlue,
          minimumSize: const Size(0, buttonHeightMedium),
          padding: const EdgeInsets.symmetric(horizontal: spacing16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: buttonText,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkSurface,
        contentTextStyle: darkBodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusInput),
        ),
      ),
      // Always-visible scrollbars for dark mode
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all(true),
        trackVisibility: WidgetStateProperty.all(true),
        thickness: WidgetStateProperty.all(8),
        radius: const Radius.circular(4),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.primaryBlue.withValues(alpha: 0.9);
          }
          return AppColors.primaryBlue.withValues(alpha: 0.5);
        }),
        trackColor: WidgetStateProperty.all(
          Colors.white.withValues(alpha: 0.05),
        ),
        trackBorderColor: WidgetStateProperty.all(
          Colors.white.withValues(alpha: 0.08),
        ),
        interactive: true,
        crossAxisMargin: 2,
        mainAxisMargin: 4,
      ),
    );
  }
}
