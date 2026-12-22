import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_summary_calculator.dart';

/// Sticky summary sidebar matching HTML calculator design
class SteelSummarySidebar extends ConsumerWidget {
  final String projectKey;
  final List<SteelRow> unsavedRows;
  final String rowsHash;

  const SteelSummarySidebar({
    super.key,
    required this.projectKey,
    required this.unsavedRows,
    required this.rowsHash,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rowsAsync = ref.watch(steelRowsProvider(projectKey));
    final ratesAsync = ref.watch(steelRatesProvider(projectKey));
    final sectionsAsync = ref.watch(steelSectionsProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFF33404c)
        : const Color(0xFFcfd6dc);
    final surfaceColor = isDark ? const Color(0xFF1b232b) : Colors.white;
    final accentColor = isDark
        ? const Color(0xFF6fb0e8)
        : const Color(0xFF1f4e79);
    final hotColor = isDark ? const Color(0xFFf2c230) : const Color(0xFFe0a100);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(
          left: BorderSide(color: hotColor, width: 4),
          top: BorderSide(color: borderColor, width: 1),
          right: BorderSide(color: borderColor, width: 1),
          bottom: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: rowsAsync.when(
        data: (savedRows) => ratesAsync.when(
          data: (rates) => sectionsAsync.when(
            data: (sections) {
              final allRows = [...savedRows, ...unsavedRows];
              final summary = SteelSummaryCalculator.summarise(
                rows: allRows,
                rates: rates,
                sections: sections,
              );

              return _buildContent(
                context,
                summary,
                isDark,
                borderColor,
                accentColor,
                hotColor,
              );
            },
            loading: () => _buildLoading(context),
            error: (e, st) => _buildError(context, e),
          ),
          loading: () => _buildLoading(context),
          error: (e, st) => _buildError(context, e),
        ),
        loading: () => _buildLoading(context),
        error: (e, st) => _buildError(context, e),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    SteelSummary summary,
    bool isDark,
    Color borderColor,
    Color accentColor,
    Color hotColor,
  ) {
    final total = summary.localTotal;
    final gst = total * 0.1;
    final totalIncGst = total * 1.1;

    return Padding(
      padding: EdgeInsets.all(AppTheme.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tender Estimate (ex GST)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: AppTheme.spacing16),
          // Breakdown lines
          _buildLine(context, 'Material', summary.material, borderColor, false),
          _buildLine(
            context,
            'Fabrication',
            summary.fabrication,
            borderColor,
            false,
          ),
          _buildLine(
            context,
            'Processing',
            summary.processing,
            borderColor,
            false,
          ),
          _buildLine(
            context,
            'Surface coating',
            summary.coating,
            borderColor,
            false,
          ),
          _buildLine(context, 'Delivery', summary.delivery, borderColor, false),
          _buildLine(
            context,
            'Installation',
            summary.installation,
            borderColor,
            false,
          ),
          _buildLine(
            context,
            'Indirect costs',
            summary.indirect,
            borderColor,
            false,
          ),
          SizedBox(height: AppTheme.spacing8),
          _buildLine(
            context,
            'Total ex GST',
            total,
            borderColor,
            true,
            isBold: true,
          ),
          _buildLine(context, 'GST (10%)', gst, borderColor, false),
          _buildLine(context, 'Total inc GST', totalIncGst, borderColor, false),
          SizedBox(height: AppTheme.spacing24),
          // Large total price
          Text(
            _formatCurrency(total),
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: accentColor,
              letterSpacing: -0.5,
            ),
          ),
          SizedBox(height: AppTheme.spacing4),
          Text(
            summary.mass > 0
                ? '${_formatCurrency(total / summary.mass)} per tonne'
                : 'Enter members to calculate',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: AppTheme.spacing24),
          // Breakdown bar
          _buildBreakdownBar(context, summary, hotColor, accentColor),
          SizedBox(height: AppTheme.spacing16),
          // Legend
          _buildLegend(context, summary, hotColor, accentColor),
          SizedBox(height: AppTheme.spacing16),
          // Additional info
          Container(
            padding: EdgeInsets.all(AppTheme.spacing12),
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total tonnage: ${summary.mass.toStringAsFixed(2)} t',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Number of loads: ${summary.loads}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Steel margin: ${_formatCurrency(summary.steelMargin)} (${summary.steelTotal > 0 ? (summary.steelMargin / summary.steelTotal * 100).toStringAsFixed(1) : '0'}%)',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(
    BuildContext context,
    String label,
    double value,
    Color borderColor,
    bool isTotal, {
    bool isBold = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: AppTheme.spacing8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isTotal
                ? Theme.of(context).textTheme.bodyLarge!.color!
                : borderColor,
            width: isTotal ? 2 : 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isBold
                  ? Theme.of(context).textTheme.bodyLarge?.color
                  : AppColors.textSecondary,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
          Text(
            _formatCurrency(value),
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownBar(
    BuildContext context,
    SteelSummary summary,
    Color hotColor,
    Color accentColor,
  ) {
    final total = summary.localTotal;
    if (total <= 0) return SizedBox.shrink();

    final materials = summary.material + summary.bolts;
    final fabricationCost = summary.fabrication;
    final coatings = summary.coating;
    final delivery = summary.delivery;
    final installation = summary.installation;
    final other =
        total -
        materials -
        fabricationCost -
        coatings -
        delivery -
        installation;

    return Container(
      height: 12,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: AppColors.textSecondary.withValues(alpha: 0.1),
      ),
      child: Row(
        children: [
          if (materials > 0)
            Flexible(
              flex: (materials / total * 1000).round(),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF5d7f9e),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(2),
                    bottomLeft: Radius.circular(2),
                  ),
                ),
              ),
            ),
          if (fabricationCost > 0)
            Flexible(
              flex: (fabricationCost / total * 1000).round(),
              child: Container(color: accentColor),
            ),
          if (coatings > 0)
            Flexible(
              flex: (coatings / total * 1000).round(),
              child: Container(color: const Color(0xFF2e7d4f)),
            ),
          if (delivery > 0)
            Flexible(
              flex: (delivery / total * 1000).round(),
              child: Container(color: hotColor),
            ),
          if (installation > 0)
            Flexible(
              flex: (installation / total * 1000).round(),
              child: Container(color: const Color(0xFF8a6d3b)),
            ),
          if (other > 0)
            Flexible(
              flex: (other / total * 1000).round(),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.textSecondary,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(2),
                    bottomRight: Radius.circular(2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLegend(
    BuildContext context,
    SteelSummary summary,
    Color hotColor,
    Color accentColor,
  ) {
    final total = summary.localTotal;
    if (total <= 0) return SizedBox.shrink();

    final items = [
      ('Materials', summary.material + summary.bolts, const Color(0xFF5d7f9e)),
      ('Fabrication', summary.fabrication, accentColor),
      ('Coating', summary.coating, const Color(0xFF2e7d4f)),
      ('Delivery', summary.delivery, hotColor),
      ('Installation', summary.installation, const Color(0xFF8a6d3b)),
    ];

    return Wrap(
      spacing: AppTheme.spacing12,
      runSpacing: AppTheme.spacing8,
      children: items.map((item) {
        final percent = total > 0 ? (item.$2 / total * 100).round() : 0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: item.$3,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            SizedBox(width: 4),
            Text(
              '${item.$1} $percent%',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(AppTheme.spacing16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    return Padding(
      padding: EdgeInsets.all(AppTheme.spacing16),
      child: Text(
        'Error loading summary: $error',
        style: TextStyle(color: AppColors.danger),
      ),
    );
  }

  String _formatCurrency(double value) {
    return '\$${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }
}
