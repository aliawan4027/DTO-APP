import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/project_summary_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/steel/cost_matrix.dart';
import '../../../../domain/steel/project_summary_calculator.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_rates.dart';

class CostMatrixVariablesPanel extends ConsumerWidget {
  final String projectKey;
  final List<SteelRow> unsavedSteelRows;

  const CostMatrixVariablesPanel({
    super.key,
    required this.projectKey,
    this.unsavedSteelRows = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = ProjectSummaryParams(
      projectKey: projectKey,
      unsavedSteelRows: unsavedSteelRows,
    );
    final summaryAsync = ref.watch(projectSummaryProvider(params));

    return summaryAsync.when(
      data: (summary) => _buildValues(context, summary),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Text('Unable to load cost matrix values.'),
    );
  }

  Widget _buildValues(BuildContext context, ProjectSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _value(
          context,
          'PROJECT CATEGORY',
          summary.tonnageCategory,
          emphasize: true,
        ),
        _value(context, 'PROJECT TONNAGE', '${summary.steelMass.ceil()} T'),
        for (final key in CostMatrix.rateKeys)
          _value(
            context,
            CostMatrix.rateLabels[key]!,
            CostMatrix.percentageKeys.contains(key)
                ? '${(summary.matrixRates[key] ?? 0).ceil()}%'
                : _money(summary.matrixRates[key] ?? 0),
          ),
        _value(
          context,
          'SURFACE TREATMENT (TWO COAT SYSTEM)',
          _money(SteelRates.coat2RatePerTonne),
        ),
        _value(
          context,
          'DOUBLE DIP GALV',
          _money(SteelRates.doubleDipGalvRatePerTonne),
        ),
        _value(
          context,
          'GRAND TOTAL',
          _money(summary.totalCost),
          emphasize: true,
        ),
      ],
    );
  }

  Widget _value(
    BuildContext context,
    String label,
    String value, {
    bool emphasize = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 9.5,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 10,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              color: emphasize ? AppColors.primaryBlue : null,
            ),
          ),
        ],
      ),
    );
  }

  String _money(double value) =>
      '\$${value.ceil().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')}';
}
