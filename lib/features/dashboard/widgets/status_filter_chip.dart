import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/project.dart';

class StatusFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool isActive;
  final VoidCallback onTap;
  final Color? dotColor;

  const StatusFilterChip({
    super.key,
    required this.label,
    required this.count,
    required this.isActive,
    required this.onTap,
    this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusChip),
          border: Border.all(
            color: isActive ? AppColors.primaryBlue : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.surface : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: isActive ? AppColors.surface : AppColors.textPrimary,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.surface.withValues(alpha: 0.2)
                    : AppColors.textMuted.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count.toString(),
                style: AppTheme.caption.copyWith(
                  color: isActive ? AppColors.surface : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Color getStatusColor(ProjectStatus status) {
    switch (status) {
      case ProjectStatus.open:
        return AppColors.statusOpen;
      case ProjectStatus.rfq:
        return AppColors.statusRfq;
      case ProjectStatus.live:
        return AppColors.statusLive;
      case ProjectStatus.successful:
        return AppColors.statusSuccessful;
      case ProjectStatus.unsuccessful:
        return AppColors.statusUnsuccessful;
      case ProjectStatus.postTenderRevision:
        return AppColors.statusPostTenderRevision;
      case ProjectStatus.onHold:
        return AppColors.statusOnHold;
    }
  }
}
