import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/app_colors.dart';

class SizeChip extends StatelessWidget {
  final String size;

  const SizeChip({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final config = _getSizeConfig(size);
    final isDarkText = size == 'low';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.color,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      ),
      child: Text(
        config.label,
        style: AppTheme.caption.copyWith(
          color: isDarkText ? AppColors.textPrimary : AppColors.surface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  _SizeConfig _getSizeConfig(String size) {
    switch (size.toLowerCase()) {
      case 'very_low':
        return _SizeConfig('Very Low', AppColors.sizeVeryLow);
      case 'low':
        return _SizeConfig('Low', AppColors.sizeLow);
      case 'medium':
        return _SizeConfig('Medium', AppColors.sizeMedium);
      case 'large':
        return _SizeConfig('Large', AppColors.sizeLarge);
      case 'significant':
        return _SizeConfig('Significant', AppColors.sizeSignificant);
      case 'bumper':
        return _SizeConfig('Bumper', AppColors.sizeBumper);
      default:
        return _SizeConfig(size, AppColors.textSecondary);
    }
  }
}

class _SizeConfig {
  final String label;
  final Color color;

  _SizeConfig(this.label, this.color);
}
