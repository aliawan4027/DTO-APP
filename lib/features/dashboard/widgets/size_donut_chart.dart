import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/size_helpers.dart';
import '../../../data/models/project.dart';

class SizeDonutChart extends StatelessWidget {
  final String title;
  final List<MapEntry<ProjectSize, int>> sizeData;
  final int total;

  const SizeDonutChart({
    super.key,
    required this.title,
    required this.sizeData,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.heading4),
          const SizedBox(height: 24),
          Expanded(
            child: Row(
              children: [
                // Chart
                Expanded(
                  flex: 2,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 60,
                      sections: sizeData.map((entry) {
                        final size = entry.key;
                        final count = entry.value;
                        final percentage = total > 0
                            ? (count / total * 100)
                            : 0;

                        return PieChartSectionData(
                          color: SizeHelpers.getColor(size),
                          value: count.toDouble(),
                          title: '${percentage.toStringAsFixed(0)}%',
                          radius: 40,
                          titleStyle: AppTheme.caption.copyWith(
                            color: SizeHelpers.needsDarkText(size)
                                ? AppColors.textPrimary
                                : AppColors.surface,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                const SizedBox(width: 24),

                // Legend + Center total
                Expanded(
                  flex: 2,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Total in center
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.pageBackground,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'TOTAL',
                                style: AppTheme.caption.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(total.toString(), style: AppTheme.heading2),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Legend
                        ...sizeData.map((entry) {
                          final size = entry.key;
                          final count = entry.value;
                          final percentage = total > 0
                              ? (count / total * 100)
                              : 0;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: SizeHelpers.getColor(size),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    size.displayName,
                                    style: AppTheme.bodySmall,
                                  ),
                                ),
                                Text(
                                  '$count · ${percentage.toStringAsFixed(0)}%',
                                  style: AppTheme.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
