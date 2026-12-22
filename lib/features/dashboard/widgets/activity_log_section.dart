import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import 'user_activity_log_table.dart';

/// Pre-built section widget for user dashboard
/// Includes header and activity log table with responsive padding
class ActivityLogSection extends StatelessWidget {
  final double screenWidth;
  final int maxRows;

  const ActivityLogSection({
    super.key,
    required this.screenWidth,
    this.maxRows = 10,
  });

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.padding(screenWidth);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: padding * 0.75,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your Activity', style: AppTheme.heading2),
                  const SizedBox(height: 4),
                  Text(
                    'Recent actions on your projects',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () {
                  // TODO: Navigate to full history page
                },
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Activity Log Table ──────────────────────────────────
          UserActivityLogTable(maxRows: maxRows),
        ],
      ),
    );
  }
}
