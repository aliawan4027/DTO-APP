import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_summary_calculator.dart';

class LiveSummaryCard extends ConsumerStatefulWidget {
  final String projectKey;
  final List<SteelRow> unsavedRows;

  const LiveSummaryCard({
    super.key,
    required this.projectKey,
    this.unsavedRows = const [],
  });

  @override
  ConsumerState<LiveSummaryCard> createState() => _LiveSummaryCardState();
}

class _LiveSummaryCardState extends ConsumerState<LiveSummaryCard> {
  final Map<String, bool> _expandedSections = {
    'Black Steel': true,
    'Processed Steel': true,
    'Installation': true,
  };

  @override
  Widget build(BuildContext context) {
    final rowsAsync = ref.watch(steelRowsProvider(widget.projectKey));
    final ratesAsync = ref.watch(steelRatesProvider(widget.projectKey));
    final sectionsAsync = ref.watch(steelSectionsProvider);

    return rowsAsync.when(
      skipLoadingOnReload: true,
      data: (savedRows) => ratesAsync.when(
        skipLoadingOnReload: true,
        data: (rates) => sectionsAsync.when(
          skipLoadingOnReload: true,
          data: (sections) {
            // Only use unsaved rows for live summary, filter out rows with no meaningful data
            final nonEmptyUnsavedRows = widget.unsavedRows.where((row) {
              final section = row.inputs[SteelRow.steelSection] ?? '';
              final qty = row.inputs[SteelRow.qty] ?? '';
              final length = row.inputs[SteelRow.unitLength] ?? '';
              // Only include if section AND (qty OR length) are filled
              return section.isNotEmpty &&
                  (qty.isNotEmpty || length.isNotEmpty);
            }).toList();

            // Filter saved rows with meaningful data
            final nonEmptySavedRows = savedRows.where((row) {
              final section = row.inputs[SteelRow.steelSection] ?? '';
              final qty = row.inputs[SteelRow.qty] ?? '';
              final length = row.inputs[SteelRow.unitLength] ?? '';
              return section.isNotEmpty &&
                  (qty.isNotEmpty || length.isNotEmpty);
            }).toList();

            // Include BOTH saved rows and current unsaved rows in live summary
            final allRows = [...nonEmptySavedRows, ...nonEmptyUnsavedRows];

            final summary = SteelSummaryCalculator.summarise(
              rows: allRows,
              rates: rates,
              sections: sections,
            );

            return _buildCard(context, summary);
          },
          loading: () => _buildEmptyState(context),
          error: (err, st) => _buildErrorState(context, err),
        ),
        loading: () => _buildEmptyState(context),
        error: (err, st) => _buildErrorState(context, err),
      ),
      loading: () => _buildEmptyState(context),
      error: (err, st) => _buildErrorState(context, err),
    );
  }

  Widget _buildCard(BuildContext context, SteelSummary summary) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Live Summary',
              style: Theme.of(context).textTheme.displaySmall,
            ),
            SizedBox(height: AppTheme.spacing8),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7C600),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                SizedBox(width: AppTheme.spacing8),
                Text(
                  'includes unsaved entry',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppTheme.spacing24),
            // Three collapsible groups
            _buildGroup(context, 'Black Steel', AppColors.primaryBlue, [
              _buildDetailLine('Mass (T)', summary.mass),
              _buildDetailLine('ZP (T)', summary.zpMass),
              _buildDetailLine('HDG (T)', summary.hdgMass),
              _buildDetailLine('3PS (T)', summary.ps3Mass),
              _buildDetailLine('No of Loads', summary.loads),
              _buildDetailLine('Delivery Cost', summary.delivery),
              _buildDetailLine('Surface Coating', summary.coating),
              Divider(height: AppTheme.spacing16),
              _buildDetailLine(
                'SUB TOTAL (Rate Per Ton Rate)',
                summary.steelTotal,
                isBold: true,
              ),
            ]),
            SizedBox(height: AppTheme.spacing16),
            _buildGroup(context, 'Processed Steel', const Color(0xFF8DC63F), [
              _buildDetailLine('Material Cost \$', summary.material),
              _buildDetailLine('Fabrication Cost \$', summary.fabrication),
              _buildDetailLine('Processing Cost \$', summary.processing),
              _buildDetailLine('Welding \$', summary.welding),
              _buildDetailLine('Surface Coating-ZP \$', summary.coat1),
              _buildDetailLine('Surface Coating-HDG \$', summary.galv),
              _buildDetailLine('Surface Coating-3PS \$', summary.coat3),
              _buildDetailLine('Rolling Cost \$', summary.rolling),
              _buildDetailLine('In-Direct Cost \$', summary.indirect),
              _buildDetailLine('Delivery', summary.delivery),
              _buildDetailLine('Transport to painter', summary.transport),
              _buildDetailLine('Waste 5%', summary.waste),
              _buildDetailLine('Handling', summary.handling),
              _buildDetailLine('Welding test', summary.weldingTest),
              _buildDetailLine('Touch-up 5%', summary.touchup),
              _buildDetailLine('Installation', summary.installation),
              Divider(height: AppTheme.spacing16),
              _buildDetailLine('SUB TOTAL COST', summary.steelSubtotal),
              _buildDetailLine('Margin 15%', summary.steelMargin),
              _buildDetailLine(
                'TOTAL WITH MARGIN',
                summary.steelTotal,
                isBold: true,
              ),
            ]),
            SizedBox(height: AppTheme.spacing16),
            _buildGroup(context, 'Installation', const Color(0xFFF7C600), [
              _buildDetailLine('Installation Cost', summary.installation),
              _buildDetailLine('Cranage Cost', summary.cranage),
              _buildDetailLine('Storage Cost', summary.storage),
              Divider(height: AppTheme.spacing16),
              _buildDetailLine(
                'SUB TOTAL COST',
                summary.installationTotal,
                isBold: true,
              ),
            ]),
            SizedBox(height: AppTheme.spacing24),
            // Breakdown bar (HTML style)
            _buildBreakdownBar(context, summary),
            SizedBox(height: AppTheme.spacing16),
            // Grand Total
            Container(
              padding: EdgeInsets.all(AppTheme.spacing16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryBlue.withValues(alpha: 0.1),
                    AppColors.primaryBlue.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GRAND TOTAL',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  SizedBox(height: AppTheme.spacing8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '\$${_formatNumber(summary.localTotal)}',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        'ex GST',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  SizedBox(height: AppTheme.spacing4),
                  Text(
                    summary.mass > 0
                        ? '${_formatNumber(summary.localTotal / summary.mass)} per tonne'
                        : 'Enter members to calculate',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroup(
    BuildContext context,
    String title,
    Color color,
    List<Widget> lines,
  ) {
    // Determine text color based on background
    final textColor =
        color == const Color(0xFF8DC63F) || color == const Color(0xFFF7C600)
        ? Colors
              .black // Dark text for green and yellow
        : Colors.white; // White text for blue

    final isExpanded = _expandedSections[title] ?? true;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        children: [
          // Header (always solid color)
          InkWell(
            onTap: () {
              setState(() {
                _expandedSections[title] = !isExpanded;
              });
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing16,
                vertical: AppTheme.spacing12,
              ),
              decoration: BoxDecoration(
                color: color, // Always solid color
                borderRadius: isExpanded
                    ? BorderRadius.only(
                        topLeft: Radius.circular(AppTheme.radiusCard - 1),
                        topRight: Radius.circular(AppTheme.radiusCard - 1),
                      )
                    : BorderRadius.circular(AppTheme.radiusCard - 1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: textColor,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          // Content area (light background, only shown when expanded)
          if (isExpanded)
            Container(
              padding: EdgeInsets.all(AppTheme.spacing16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.05), // Light background
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(AppTheme.radiusCard - 1),
                  bottomRight: Radius.circular(AppTheme.radiusCard - 1),
                ),
              ),
              child: Column(children: lines),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailLine(String label, dynamic value, {bool isBold = false}) {
    String formattedValue = '\$${_formatNumber(value)}';

    return SafeTooltip(
      message: '$label: $formattedValue', // Show full value on hover
      waitDuration: const Duration(milliseconds: 500),
      child: Padding(
        padding: EdgeInsets.only(bottom: AppTheme.spacing8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              formattedValue,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownBar(BuildContext context, SteelSummary summary) {
    final total = summary.localTotal;
    if (total <= 0) return SizedBox.shrink();

    // Breakdown categories matching your design
    final drafting = summary.indirect;
    final supplyFab = summary.steelTotal;
    final erection = summary.installationTotal;
    final purlins = 0.0; // Add if you have purlin data
    final additional = 0.0; // Add if you have additional scope data

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 12,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: AppColors.textSecondary.withValues(alpha: 0.1),
          ),
          child: Row(
            children: [
              if (drafting > 0)
                Flexible(
                  flex: (drafting / total * 1000).round(),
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
              if (supplyFab > 0)
                Flexible(
                  flex: (supplyFab / total * 1000).round(),
                  child: Container(color: AppColors.primaryBlue),
                ),
              if (erection > 0)
                Flexible(
                  flex: (erection / total * 1000).round(),
                  child: Container(color: const Color(0xFFF7C600)),
                ),
              if (purlins > 0)
                Flexible(
                  flex: (purlins / total * 1000).round(),
                  child: Container(color: const Color(0xFF2e7d4f)),
                ),
              if (additional > 0)
                Flexible(
                  flex: (additional / total * 1000).round(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF8a6d3b),
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(2),
                        bottomRight: Radius.circular(2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: AppTheme.spacing8),
        // Legend
        Wrap(
          spacing: AppTheme.spacing12,
          runSpacing: AppTheme.spacing8,
          children: [
            _buildLegendItem(
              'Drafting',
              drafting,
              total,
              const Color(0xFF5d7f9e),
            ),
            _buildLegendItem(
              'Supply and fab',
              supplyFab,
              total,
              AppColors.primaryBlue,
            ),
            _buildLegendItem(
              'Erection',
              erection,
              total,
              const Color(0xFFF7C600),
            ),
            if (purlins > 0)
              _buildLegendItem(
                'Purlins',
                purlins,
                total,
                const Color(0xFF2e7d4f),
              ),
            if (additional > 0)
              _buildLegendItem(
                'Additional',
                additional,
                total,
                const Color(0xFF8a6d3b),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(
    String label,
    double value,
    double total,
    Color color,
  ) {
    final percent = total > 0 ? (value / total * 100).round() : 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        SizedBox(width: 4),
        Text(
          '$label $percent%',
          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  String _formatNumber(dynamic val) {
    if (val == null || val == '-') return '0.00';
    final num_ = val is double
        ? val
        : (val is int ? val.toDouble() : double.tryParse(val.toString()) ?? 0);
    return num_
        .toStringAsFixed(2)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
  }

  Widget _buildEmptyState(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Live Summary',
              style: Theme.of(context).textTheme.displaySmall,
            ),
            SizedBox(height: AppTheme.spacing24),
            Text('GRAND TOTAL', style: Theme.of(context).textTheme.labelSmall),
            SizedBox(height: AppTheme.spacing8),
            Text(
              '\$0.00',
              style: Theme.of(
                context,
              ).textTheme.displaySmall?.copyWith(color: AppColors.primaryBlue),
            ),
            SizedBox(height: AppTheme.spacing4),
            Text(
              'Enter members to calculate',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          children: [
            Text(
              'Error loading summary',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
            SizedBox(height: AppTheme.spacing8),
            Text(
              error.toString(),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: AppTheme.spacing16),
            ElevatedButton(
              onPressed: () {
                ref.invalidate(steelRowsProvider(widget.projectKey));
                ref.invalidate(steelRatesProvider(widget.projectKey));
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
