import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/theme/app_colors.dart';

/// Compact readout of the fixed item rates used by the steel calculator.
class SteelItemVariablesPanel extends ConsumerWidget {
  final String projectKey;

  const SteelItemVariablesPanel({super.key, required this.projectKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ratesAsync = ref.watch(steelRatesProvider(projectKey));
    return ratesAsync.when(
      data: (rates) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildVariable(
            context,
            'Waste allowance (%)',
            rates.waste.toStringAsFixed(1),
          ),
          _buildVariable(
            context,
            'Weld allowance',
            rates.weldAllowance.toStringAsFixed(2),
          ),
          _buildVariable(context, 'Bolts rate / tonne', _currency(rates.bolts)),
          _buildVariable(
            context,
            'Processing / tonne',
            _currency(rates.processing),
          ),
          _buildVariable(
            context,
            'Fabrication hours / tonne',
            rates.fabricationHours.toStringAsFixed(1),
          ),
          _buildVariable(
            context,
            'Fabrication rate / hour',
            _currency(rates.fabricationRate),
          ),
          _buildVariable(context, 'Coating 1 / tonne', _currency(rates.coat1)),
          _buildVariable(context, 'Coating 2 / tonne', _currency(rates.coat2)),
          _buildVariable(context, 'Coating 3 / tonne', _currency(rates.coat3)),
          _buildVariable(
            context,
            'Galvanising / tonne',
            _currency(rates.galvShort),
          ),
          _buildVariable(
            context,
            'Indirect / tonne',
            _currency(rates.indirect),
          ),
          const SizedBox(height: 4),
          Text(
            'Rates are managed in Steel Rates.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
      loading: () => const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (error, stackTrace) => Padding(
        padding: const EdgeInsets.all(8),
        child: Text(
          'Unable to load item rates.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
        ),
      ),
    );
  }

  Widget _buildVariable(BuildContext context, String label, String value) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 10.5),
            ),
          ),
          const SizedBox(width: 5),
          Container(
            constraints: const BoxConstraints(minWidth: 64),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1A2332) : Colors.white,
              border: Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(value, style: const TextStyle(fontSize: 10.5)),
          ),
        ],
      ),
    );
  }

  String _currency(double value) => value.toStringAsFixed(2);
}
