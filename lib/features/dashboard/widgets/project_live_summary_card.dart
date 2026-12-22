import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/project_summary_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/steel/project_summary_calculator.dart';
import '../../../domain/steel/steel_row.dart';
import '../../../domain/purlin/purlin_row.dart';
import '../../../domain/additional_item/additional_item_row.dart';
import '../../../domain/additional_item/additional_item_calculator.dart';
import '../../../domain/extra_cost/extra_cost_row.dart';
import '../../../domain/extra_cost/extra_cost_calculator.dart';

/// Shared project summary shown on Steel, Purlins, Additional Items and
/// Extra Costs. It uses the same project-wide totals on each calculator page.
class ProjectLiveSummaryCard extends ConsumerStatefulWidget {
  final String projectKey;
  final List<SteelRow> unsavedSteelRows;
  final List<PurlinRow> unsavedPurlinRows;
  final List<AdditionalItemRow> unsavedAdditionalItemRows;
  final List<ExtraCostRow> unsavedExtraCostRows;
  final bool isCompact;
  final double purlinInstallRate;
  final double purlinFactor;

  const ProjectLiveSummaryCard({
    super.key,
    required this.projectKey,
    this.unsavedSteelRows = const [],
    this.unsavedPurlinRows = const [],
    this.unsavedAdditionalItemRows = const [],
    this.unsavedExtraCostRows = const [],
    this.isCompact = false,
    this.purlinInstallRate = 10.0,
    this.purlinFactor = 1.10,
  });

  @override
  ConsumerState<ProjectLiveSummaryCard> createState() =>
      _ProjectLiveSummaryCardState();
}

class _ProjectLiveSummaryCardState
    extends ConsumerState<ProjectLiveSummaryCard> {
  ProjectSummary? _lastSummary;
  String? _cachedProjectKey;

  @override
  Widget build(BuildContext context) {
    if (_cachedProjectKey != widget.projectKey) {
      _cachedProjectKey = widget.projectKey;
      _lastSummary = null;
    }

    final params = ProjectSummaryParams(
      projectKey: widget.projectKey,
      unsavedSteelRows: widget.unsavedSteelRows,
      unsavedPurlinRows: widget.unsavedPurlinRows,
      unsavedAdditionalItemRows: widget.unsavedAdditionalItemRows,
      unsavedExtraCostRows: widget.unsavedExtraCostRows,
      purlinInstallRate: widget.purlinInstallRate,
      purlinFactor: widget.purlinFactor,
    );
    final summaryAsync = ref.watch(projectSummaryProvider(params));

    return summaryAsync.when(
      data: (summary) {
        _lastSummary = summary;
        return _buildSummary(context, summary);
      },
      loading: () => _lastSummary == null
          ? _buildLoading(context)
          : _buildSummary(context, _lastSummary!),
      error: (error, stackTrace) => _lastSummary == null
          ? _buildError(context)
          : _buildSummary(context, _lastSummary!),
    );
  }

  Widget _buildSummary(BuildContext context, ProjectSummary summary) {
    if (widget.isCompact) {
      return _buildCompactSummary(context, summary);
    }

    final includedExtraCosts = summary.extraCostRows
        .map((row) => (row, ExtraCostCalculator.calculate(inputs: row.inputs)))
        .where(
          (entry) => entry.$1.inputs.containsKey(ExtraCostRow.catalogItemId)
              ? (entry.$2.quantity ?? 0) > 0
              : (entry.$2.totalCost ?? 0) > 0,
        )
        .toList();
    final includedAdditionalItems = summary.additionalItemRows
        .map(
          (row) =>
              (row, AdditionalItemCalculator.calculate(inputs: row.inputs)),
        )
        .where((entry) => (entry.$2.cost ?? 0) > 0)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 9),
            child: Text(
              'Project Live Summary',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _summarySection(
            context,
            title: 'Steel',
            color: AppColors.primaryBlue,
            headerTextColor: Colors.white,
            rows: [
              _SummaryRow('Pro+Fab', summary.steelProcessingFabrication),
              _SummaryRow(
                'Mass (T) (1.15)',
                summary.steelMassIncludingW,
                suffix: ' T',
              ),
              _SummaryRow('Material Cost', summary.steelCost),
              _SummaryRow('Surface Coating', summary.steelSurfaceCoating),
              _SummaryRow('Indirect Cost', summary.steelIndirectCost),
              _SummaryRow('Transport', summary.steelTransport),
              _SummaryRow('Subtotal', summary.steelTotal, emphasize: true),
            ],
          ),
          _summarySection(
            context,
            title: 'Purlins',
            color: const Color(0xFF8BC34A),
            headerTextColor: Colors.black87,
            rows: [
              _SummaryRow('Supply Cost', summary.purlinsCost),
              _SummaryRow(
                'Install Rate',
                summary.purlinsInstallRate,
                suffix: ' / LM',
                currency: true,
              ),
              _SummaryRow('Total Cost', summary.purlinsInstallationCost),
              _SummaryRow(
                'Wastage',
                summary.purlinsWastageLM,
                suffix:
                    ' LM (${_formatQuantity(summary.purlinWastagePercent)}%)',
              ),
              _SummaryRow('Sub Total', summary.purlinsTotal, emphasize: true),
            ],
          ),
          _summarySection(
            context,
            title: 'Additional Items',
            color: const Color(0xFFFFC107),
            headerTextColor: Colors.black87,
            rows: [
              if (includedAdditionalItems.isEmpty)
                _SummaryRow('Total Cost', summary.additionalItemsCost)
              else ...[
                for (final entry in includedAdditionalItems)
                  _SummaryRow(
                    '${entry.$1.inputs['name'] ?? 'Additional Item'} × ${_formatQuantity(entry.$2.qty ?? 0)}',
                    entry.$2.cost ?? 0,
                  ),
                _SummaryRow(
                  'Total Cost',
                  summary.additionalItemsCost,
                  emphasize: true,
                ),
              ],
            ],
          ),
          _summarySection(
            context,
            title: 'Extra Costs',
            color: const Color(0xFF9C27B0),
            headerTextColor: Colors.white,
            rows: [
              if (includedExtraCosts.isEmpty)
                _SummaryRow('Total Cost', summary.extraCostTotal)
              else ...[
                for (final entry in includedExtraCosts)
                  _SummaryRow(
                    '${entry.$1.inputs[ExtraCostRow.itemName] ?? 'Extra Cost'} × ${_formatQuantity(entry.$2.quantity ?? 0)}',
                    entry.$2.totalCost ?? 0,
                  ),
                _SummaryRow(
                  'Total Cost',
                  summary.extraCostTotal,
                  emphasize: true,
                ),
              ],
            ],
          ),
          _summarySection(
            context,
            title: 'Grand Total · ${summary.tonnageCategory}',
            color: const Color(0xFF607D8B),
            headerTextColor: Colors.white,
            rows: [
              _SummaryRow('Materials Cost', summary.materialsCost),
              _SummaryRow('Labor Cost', summary.laborCost),
              _SummaryRow('Extra Costs', summary.extraCostTotal),
              _SummaryRow(
                'TOTAL PROJECT COST',
                summary.totalCost,
                emphasize: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatQuantity(double quantity) => quantity.ceil().toString();

  Widget _summarySection(
    BuildContext context, {
    required String title,
    required Color color,
    required Color headerTextColor,
    required List<_SummaryRow> rows,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Text(
              title,
              style: TextStyle(
                color: headerTextColor,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
          Container(
            color: isDark
                ? const Color(0xFF1A2332)
                : color.withValues(alpha: .06),
            padding: const EdgeInsets.fromLTRB(9, 7, 9, 5),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  _summaryLine(context, rows[i]),
                  if (i < rows.length - 1)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border.withValues(alpha: .8),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(BuildContext context, _SummaryRow row) {
    final roundedValue = row.value.ceil();
    final value = row.currency
        ? '${_formatCurrency(row.value)}${row.suffix ?? ''}'
        : row.suffix == null
        ? _formatCurrency(row.value)
        : '$roundedValue${row.suffix}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.label,
              style: TextStyle(
                fontSize: row.emphasize ? 11 : 10.5,
                fontWeight: row.emphasize ? FontWeight.w700 : FontWeight.w400,
                color: row.emphasize
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: row.emphasize ? 11.5 : 10.5,
              fontWeight: row.emphasize ? FontWeight.w700 : FontWeight.w500,
              color: row.emphasize
                  ? AppColors.primaryBlue
                  : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactSummary(BuildContext context, ProjectSummary summary) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      padding: const EdgeInsets.all(12),
      child: _summaryLine(
        context,
        _SummaryRow('TOTAL PROJECT COST', summary.totalCost, emphasize: true),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(6),
    ),
    padding: const EdgeInsets.all(12),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Project Live Summary',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 10),
        LinearProgressIndicator(minHeight: 2),
      ],
    ),
  );

  Widget _buildError(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(6),
    ),
    padding: const EdgeInsets.all(12),
    child: Text(
      'Live summary is unavailable.',
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
    ),
  );

  String _formatCurrency(double value) =>
      '\$${value.ceil().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')}';
}

class _SummaryRow {
  final String label;
  final double value;
  final String? suffix;
  final bool currency;
  final bool emphasize;

  const _SummaryRow(
    this.label,
    this.value, {
    this.suffix,
    this.currency = false,
    this.emphasize = false,
  });
}
