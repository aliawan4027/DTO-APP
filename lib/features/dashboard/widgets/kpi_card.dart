import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';

class KpiCard extends StatelessWidget {
  final int totalQuotes;
  final int successful;
  final int unsuccessful;

  const KpiCard({
    super.key,
    required this.totalQuotes,
    required this.successful,
    required this.unsuccessful,
  });

  @override
  Widget build(BuildContext context) {
    final decided = successful + unsuccessful;
    final winRate = decided > 0
        ? (successful / decided * 100).toStringAsFixed(0)
        : '0';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('TOTAL QUOTES', style: AppTheme.eyebrow),
          const SizedBox(height: 8),
          Text(totalQuotes.toString(), style: AppTheme.heading1),
          const SizedBox(height: 16),
          Divider(color: AppColors.border),
          const SizedBox(height: 16),
          Row(
            children: [
              // Ring indicator
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      value: decided > 0 ? successful / decided : 0,
                      strokeWidth: 6,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.success,
                      ),
                    ),
                  ),
                  Text(
                    '$winRate%',
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WIN RATE',
                      style: AppTheme.caption.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('$successful successful', style: AppTheme.bodySmall),
                    Text(
                      '$unsuccessful unsuccessful',
                      style: AppTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
