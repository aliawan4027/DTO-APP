import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';

class PageHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const PageHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final f = Responsive.scaleFactor(sw);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: AppTheme.eyebrow.copyWith(
                  fontSize: (AppTheme.eyebrow.fontSize ?? 11) * f,
                ),
              ),
              SizedBox(height: AppTheme.spacing8 * f),
              Text(
                title,
                style: AppTheme.heading1.copyWith(
                  fontSize: (AppTheme.heading1.fontSize ?? 28) * f,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: AppTheme.spacing4 * f),
                Text(
                  subtitle!,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: (AppTheme.bodyMedium.fontSize ?? 14) * f,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: AppTheme.spacing24 * f),
          trailing!,
        ],
      ],
    );
  }
}
