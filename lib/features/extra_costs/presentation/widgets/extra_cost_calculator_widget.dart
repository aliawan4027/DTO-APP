import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/extra_cost/extra_cost_catalog.dart';
import '../../../../domain/extra_cost/extra_cost_calculator.dart';
import '../../../../domain/extra_cost/extra_cost_row.dart';

class ExtraCostCalculatorWidget extends StatelessWidget {
  final String projectKey;
  final List<ExtraCostRow> unsavedRows;
  final Function(int, Map<String, String>) onUpdateRow;
  final ValueChanged<String> onAddItem;
  final VoidCallback onSaveEntry;
  final bool showSaveButton;

  const ExtraCostCalculatorWidget({
    super.key,
    required this.projectKey,
    required this.unsavedRows,
    required this.onUpdateRow,
    required this.onAddItem,
    required this.onSaveEntry,
    this.showSaveButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rowsByCategory = <String, List<(int, ExtraCostRow)>>{};
    for (var index = 0; index < unsavedRows.length; index++) {
      final row = unsavedRows[index];
      final category = row.inputs[ExtraCostRow.category] ?? '';
      rowsByCategory.putIfAbsent(category, () => []).add((index, row));
    }

    final grandTotal = unsavedRows.fold<double>(0, (sum, row) {
      return sum +
          (ExtraCostCalculator.calculate(inputs: row.inputs).totalCost ?? 0);
    });

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Extra Costs - Enter Details',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (showSaveButton)
                  ElevatedButton.icon(
                    onPressed: onSaveEntry,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Save Entry'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            for (final category in ExtraCostCatalog.categories) ...[
              _buildCategoryTable(
                context,
                category,
                rowsByCategory[category] ?? const [],
                isDark,
              ),
              const SizedBox(height: 14),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Grand Total: ${_money(grandTotal)}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryTable(
    BuildContext context,
    String category,
    List<(int, ExtraCostRow)> rows,
    bool isDark,
  ) {
    final color = category == ExtraCostCatalog.thirdParty
        ? const Color(0xFF3B82F6)
        : category == ExtraCostCatalog.testing
        ? const Color(0xFFDC2626)
        : category == ExtraCostCatalog.surfaceCoating ||
              category == ExtraCostCatalog.surfaceCoatingContinued
        ? const Color(0xFFF97316)
        : const Color(0xFFEF4444);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    category,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onAddItem(category),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Add item'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                isDark ? const Color(0xFF253348) : color.withValues(alpha: .07),
              ),
              dataRowMinHeight: 48,
              dataRowMaxHeight: 58,
              columnSpacing: 18,
              columns: const [
                DataColumn(label: Text('Serial')),
                DataColumn(label: Text('Item')),
                DataColumn(label: Text('UOM')),
                DataColumn(label: Text('Qty')),
                DataColumn(label: Text('Rate')),
                DataColumn(label: Text('Mark Up 8%')),
                DataColumn(label: Text('Net Rate Incl Mark Up')),
                DataColumn(label: Text('Cost')),
              ],
              rows: [
                ...rows.map((entry) {
                  final index = entry.$1;
                  final row = entry.$2;
                  final calculated = ExtraCostCalculator.calculate(
                    inputs: row.inputs,
                  );
                  final serial = row.inputs[ExtraCostRow.serial] ?? '';
                  final name = row.inputs[ExtraCostRow.itemName] ?? '';
                  final uom = row.inputs[ExtraCostRow.uom] ?? '';
                  final rate = calculated.rate ?? 0;
                  final isCustom =
                      (row.inputs[ExtraCostRow.catalogItemId] ?? '').startsWith(
                        'custom-',
                      );
                  Widget editText(
                    String key,
                    String value, {
                    double width = 150,
                    TextInputType keyboardType = TextInputType.text,
                    List<TextInputFormatter>? inputFormatters,
                  }) => SizedBox(
                    width: width,
                    child: TextFormField(
                      key: ValueKey('$key-${row.id}'),
                      initialValue: value,
                      keyboardType: keyboardType,
                      inputFormatters: inputFormatters,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                      ),
                      onChanged: (value) {
                        final updatedInputs = Map<String, String>.from(
                          row.inputs,
                        )..[key] = value;
                        onUpdateRow(index, updatedInputs);
                      },
                    ),
                  );
                  return DataRow(
                    cells: [
                      DataCell(Text(serial)),
                      DataCell(
                        isCustom
                            ? editText(ExtraCostRow.itemName, name, width: 300)
                            : SizedBox(width: 350, child: Text(name)),
                      ),
                      DataCell(
                        isCustom
                            ? editText(ExtraCostRow.uom, uom, width: 90)
                            : Text(uom),
                      ),
                      DataCell(
                        SizedBox(
                          width: 90,
                          child: TextFormField(
                            key: ValueKey('qty-${row.id}'),
                            initialValue:
                                row.inputs[ExtraCostRow.quantity] ?? '',
                            textAlign: TextAlign.right,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              hintText: '0',
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                            onChanged: (value) => onUpdateRow(index, {
                              ...row.inputs,
                              ExtraCostRow.quantity: value,
                            }),
                          ),
                        ),
                      ),
                      DataCell(
                        isCustom
                            ? editText(
                                ExtraCostRow.rate,
                                row.inputs[ExtraCostRow.rate] ?? '0',
                                width: 110,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.]'),
                                  ),
                                ],
                              )
                            : Text(_money(rate)),
                      ),
                      DataCell(
                        Text(
                          '${(((calculated.markupMultiplier ?? ExtraCostCatalogItem.markupMultiplier) - 1) * 100).toStringAsFixed(0)}%',
                        ),
                      ),
                      DataCell(Text(_money(calculated.netRate ?? 0))),
                      DataCell(
                        Text(
                          _money(calculated.totalCost ?? 0),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                DataRow(
                  color: WidgetStatePropertyAll(
                    isDark
                        ? const Color(0xFF1D2938)
                        : color.withValues(alpha: .06),
                  ),
                  cells: [
                    const DataCell(Text('')),
                    const DataCell(
                      Text(
                        'CATEGORY TOTAL',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    DataCell(
                      Text(
                        _money(
                          rows.fold<double>(0, (sum, entry) {
                            return sum +
                                (ExtraCostCalculator.calculate(
                                      inputs: entry.$2.inputs,
                                    ).totalCost ??
                                    0);
                          }),
                        ),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _money(double value) =>
      '\$${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
}
