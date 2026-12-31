import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/purlin_providers.dart';
import '../../../../domain/purlin/purlin_row.dart';
import '../../../../domain/purlins/purlin_section.dart';
import '../../../../domain/purlin/purlin_calculator.dart';

class PurlinLiveSummaryCard extends ConsumerWidget {
  final String projectKey;
  final List<PurlinRow> unsavedRows;

  const PurlinLiveSummaryCard({
    super.key,
    required this.projectKey,
    required this.unsavedRows,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedRowsAsync = ref.watch(purlinRowsProvider(projectKey));
    final sectionsAsync = ref.watch(purlinSectionsProvider);

    return savedRowsAsync.when(
      skipLoadingOnReload: true,
      data: (savedRows) => sectionsAsync.when(
        skipLoadingOnReload: true,
        data: (sections) {
          // Combine saved and unsaved rows
          final allRows = [...savedRows, ...unsavedRows];

          // Calculate totals
          double totalLM = 0.0;
          double totalSupplyCost = 0.0;
          double totalInstallCost = 0.0;

          for (final row in allRows) {
            final sectionName = row.inputs[PurlinRow.section] ?? '';
            final section = sections.cast<PurlinSection?>().firstWhere(
              (s) => s?.section == sectionName,
              orElse: () => null,
            );

            final calculated = PurlinCalculator.calculateFromPurlinSection(
              inputs: row.inputs,
              section: section,
              projectSettings: {'purlinFactor': 1.10, 'installRate': 10.0},
            );

            totalLM += calculated.totalLM ?? 0.0;
            totalSupplyCost += calculated.supplyCost ?? 0.0;
            totalInstallCost +=
                (calculated.totalLM ?? 0.0) * (calculated.installRate ?? 0.0);
          }

          final totalCost = totalSupplyCost + totalInstallCost;

          return _buildCard(
            context,
            totalLM,
            totalSupplyCost,
            totalInstallCost,
            totalCost,
          );
        },
        loading: () => _buildCard(context, 0.0, 0.0, 0.0, 0.0),
        error: (e, st) => _buildCard(context, 0.0, 0.0, 0.0, 0.0),
      ),
      loading: () => _buildCard(context, 0.0, 0.0, 0.0, 0.0),
      error: (e, st) => _buildCard(context, 0.0, 0.0, 0.0, 0.0),
    );
  }

  Widget _buildCard(
    BuildContext context,
    double totalLM,
    double supplyCost,
    double installCost,
    double totalCost,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        side: BorderSide(
          color: AppColors.primaryBlue.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryBlue.withValues(alpha: 0.05),
              Colors.white,
            ],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        ),
        child: Padding(
          padding: EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryBlue,
                      AppColors.primaryBlue.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.bar_chart, color: Colors.white, size: 20),
                    SizedBox(width: AppTheme.spacing8),
                    Text(
                      'SUMMARY - PURLINS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppTheme.spacing16),
              _buildSummaryRow(
                'Total LM',
                totalLM.toStringAsFixed(3),
                Icons.straighten,
                const Color(0xFF3b82f6),
              ),
              _buildSummaryRow(
                'Supply Cost',
                '\$${_formatNumber(supplyCost)}',
                Icons.shopping_cart,
                const Color(0xFF10b981),
              ),
              _buildSummaryRow(
                'Install Cost',
                '\$${_formatNumber(installCost)}',
                Icons.build,
                const Color(0xFFf59e0b),
              ),
              Divider(height: AppTheme.spacing24, thickness: 2),
              _buildSummaryRow(
                'TOTAL COST',
                '\$${_formatNumber(totalCost)}',
                Icons.attach_money,
                const Color(0xFFef4444),
                isTotal: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value,
    IconData icon,
    Color color, {
    bool isTotal = false,
  }) {
    return SafeTooltip(
      message: '$label: $value',
      waitDuration: const Duration(milliseconds: 500),
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, color: Colors.white, size: isTotal ? 20 : 16),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: isTotal ? 14 : 13,
                  fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            Flexible(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: isTotal ? 18 : 15,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(double value) {
    return value
        .toStringAsFixed(2)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
  }
}
