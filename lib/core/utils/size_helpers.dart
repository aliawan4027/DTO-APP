import 'package:flutter/material.dart';
import '../../data/models/project.dart';
import '../theme/app_colors.dart';

/// Helper functions for project size handling
class SizeHelpers {
  /// Get color for a project size
  static Color getColor(ProjectSize size) {
    switch (size) {
      case ProjectSize.veryLow:
        return AppColors.sizeVeryLow;
      case ProjectSize.low:
        return AppColors.sizeLow;
      case ProjectSize.medium:
        return AppColors.sizeMedium;
      case ProjectSize.large:
        return AppColors.sizeLarge;
      case ProjectSize.significant:
        return AppColors.sizeSignificant;
      case ProjectSize.bumper:
        return AppColors.sizeBumper;
    }
  }

  /// Get row background color (14% opacity for light mode, 25% for dark mode)
  static Color getRowColor(ProjectSize size, [bool isDarkMode = false]) {
    if (isDarkMode) {
      // In dark mode, use more opacity for better visibility on dark navy blue
      return getColor(size).withValues(alpha: 0.25);
    }
    return getColor(size).withValues(alpha: 0.14);
  }

  /// Get row hover color (22% opacity)
  static Color getRowHoverColor(ProjectSize size) {
    return getColor(size).withValues(alpha: 0.22);
  }

  /// Check if size needs dark text (yellow)
  static bool needsDarkText(ProjectSize size) {
    return size == ProjectSize.low; // Yellow needs dark text
  }

  /// Get text color for size row
  static Color getTextColor(ProjectSize size) {
    return needsDarkText(size) ? AppColors.textPrimary : AppColors.textPrimary;
  }

  /// Get all sizes in order
  static List<ProjectSize> getAllSizes() {
    return [
      ProjectSize.veryLow,
      ProjectSize.low,
      ProjectSize.medium,
      ProjectSize.large,
      ProjectSize.significant,
      ProjectSize.bumper,
    ];
  }
}
