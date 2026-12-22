import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/app_colors.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final bool isActive;

  const StatusChip({super.key, required this.status, this.isActive = false});

  @override
  Widget build(BuildContext context) {
    final config = _getStatusConfig(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacing12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: isActive ? config.color : config.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isActive ? AppColors.surface : config.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            config.label,
            style: AppTheme.caption.copyWith(
              color: isActive ? AppColors.surface : config.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  _StatusConfig _getStatusConfig(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return _StatusConfig('Open', AppColors.statusOpen);
      case 'rfq':
      case 'under_process':
        return _StatusConfig('RFQ / Under Process', AppColors.statusRfq);
      case 'live':
        return _StatusConfig('Live', AppColors.statusLive);
      case 'successful':
        return _StatusConfig('Successful', AppColors.statusSuccessful);
      case 'unsuccessful':
        return _StatusConfig('Unsuccessful', AppColors.statusUnsuccessful);
      case 'post_tender_revision':
        return _StatusConfig(
          'Post Tender Revision',
          AppColors.statusPostTenderRevision,
        );
      case 'on_hold':
        return _StatusConfig('On Hold', AppColors.statusOnHold);
      default:
        return _StatusConfig(status, AppColors.textSecondary);
    }
  }
}

class _StatusConfig {
  final String label;
  final Color color;

  _StatusConfig(this.label, this.color);
}
