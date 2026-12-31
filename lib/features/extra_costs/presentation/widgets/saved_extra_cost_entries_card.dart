import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/extra_cost_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/extra_cost/extra_cost_calculator.dart';
import '../../../../domain/extra_cost/extra_cost_row.dart';

class SavedExtraCostEntriesCard extends ConsumerWidget {
  final String projectKey;

  const SavedExtraCostEntriesCard({super.key, required this.projectKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rowsAsync = ref.watch(extraCostRowsProvider(projectKey));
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
              'Saved Entries',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            rowsAsync.when(
              skipLoadingOnReload: true,
              data: (rows) {
                final active = rows.where((row) {
                  final calculated = ExtraCostCalculator.calculate(
                    inputs: row.inputs,
                  );
                  return row.inputs.containsKey(ExtraCostRow.catalogItemId)
                      ? (calculated.quantity ?? 0) > 0
                      : (calculated.totalCost ?? 0) > 0;
                }).toList();
                if (active.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('No saved extra cost items')),
                  );
                }

                final byBuilding = <String, List<ExtraCostRow>>{};
                for (final row in active) {
                  byBuilding
                      .putIfAbsent(
                        row.buildingLabel?.isNotEmpty == true
                            ? row.buildingLabel!
                            : 'Project',
                        () => [],
                      )
                      .add(row);
                }
                final grandTotal = active.fold<double>(
                  0,
                  (sum, row) =>
                      sum +
                      (ExtraCostCalculator.calculate(
                            inputs: row.inputs,
                          ).totalCost ??
                          0),
                );
                return Column(
                  children: [
                    for (final building in byBuilding.entries)
                      _buildingGroup(
                        context,
                        ref,
                        building.key,
                        building.value,
                      ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Saved Extra Costs Total: ${_money(grandTotal)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Text(
                'Could not load saved extra costs: $error',
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildingGroup(
    BuildContext context,
    WidgetRef ref,
    String building,
    List<ExtraCostRow> rows,
  ) {
    final categories = <String, List<ExtraCostRow>>{};
    for (final row in rows) {
      categories
          .putIfAbsent(
            row.inputs[ExtraCostRow.category] ?? 'Extra Costs',
            () => [],
          )
          .add(row);
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Building $building',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final group in categories.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 3),
              child: Text(
                group.key,
                style: TextStyle(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final row in group.value) _savedRow(context, ref, row),
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Category total: ${_money(group.value.fold<double>(0, (sum, row) => sum + (ExtraCostCalculator.calculate(inputs: row.inputs).totalCost ?? 0)))}',
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _savedRow(BuildContext context, WidgetRef ref, ExtraCostRow row) {
    final calculated = ExtraCostCalculator.calculate(inputs: row.inputs);
    final quantity = calculated.quantity ?? 0;
    final itemName = row.inputs[ExtraCostRow.itemName] ?? 'Extra cost item';
    final rate = calculated.rate ?? 0;
    final netRate = calculated.netRate ?? rate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$itemName  •  Qty $quantity ${row.inputs[ExtraCostRow.uom] ?? ''}',
            ),
          ),
          Text('Rate ${_money(rate)}  ·  Net ${_money(netRate)}'),
          const SizedBox(width: 12),
          Text(
            _money(calculated.totalCost ?? 0),
            style: TextStyle(
              color: AppColors.primaryBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
          IconButton(
            tooltip: 'Edit quantity',
            icon: const Icon(Icons.edit_outlined, size: 17),
            onPressed: () => _editQuantity(context, ref, row),
          ),
          IconButton(
            tooltip: 'Delete item',
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.danger,
              size: 18,
            ),
            onPressed: () => _deleteRow(context, ref, row),
          ),
        ],
      ),
    );
  }

  Future<void> _editQuantity(
    BuildContext context,
    WidgetRef ref,
    ExtraCostRow row,
  ) async {
    final controller = TextEditingController(
      text: row.inputs[ExtraCostRow.quantity] ?? '',
    );
    final quantity = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit quantity'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: const InputDecoration(labelText: 'Quantity'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (quantity == null) return;
    await ref
        .read(extraCostRowRepositoryProvider)
        .updateRow(
          before: row,
          after: row.copyWith(
            inputs: {...row.inputs, ExtraCostRow.quantity: quantity},
            updatedAt: DateTime.now(),
          ),
          userUid: 'current',
        );
  }

  Future<void> _deleteRow(
    BuildContext context,
    WidgetRef ref,
    ExtraCostRow row,
  ) async {
    await ref
        .read(extraCostRowRepositoryProvider)
        .deleteRow(
          projectKey: projectKey,
          entryId: row.entryId,
          rowId: row.id,
          userUid: 'current',
        );
  }

  String _money(double value) =>
      '\$${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')}';
}
