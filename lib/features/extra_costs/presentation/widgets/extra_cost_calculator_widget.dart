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
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1200
                    ? 3
                    : constraints.maxWidth >= 760
                    ? 2
                    : 1;
                const gap = 12.0;
                final categoryWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final category in ExtraCostCatalog.categories)
                      SizedBox(
                        width: categoryWidth,
                        child: _buildCategoryCards(
                          context,
                          category,
                          rowsByCategory[category] ?? const [],
                          isDark,
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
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

  Widget _buildCategoryCards(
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
          Padding(
            padding: const EdgeInsets.all(10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 740
                    ? 3
                    : constraints.maxWidth >= 440
                    ? 2
                    : 1;
                const gap = 10.0;
                final cardWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final entry in rows)
                      SizedBox(
                        width: cardWidth,
                        child: _buildItemCard(
                          context,
                          entry.$1,
                          entry.$2,
                          color,
                          isDark,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: isDark
                ? const Color(0xFF1D2938)
                : color.withValues(alpha: .06),
            child: Text(
              'Category total  ${_money(_categoryTotal(rows))}',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(
    BuildContext context,
    int index,
    ExtraCostRow row,
    Color color,
    bool isDark,
  ) {
    final calculated = ExtraCostCalculator.calculate(inputs: row.inputs);
    final serial = row.inputs[ExtraCostRow.serial] ?? '';
    final name = row.inputs[ExtraCostRow.itemName] ?? '';
    final uom = row.inputs[ExtraCostRow.uom] ?? '';
    final isCustom = (row.inputs[ExtraCostRow.catalogItemId] ?? '').startsWith(
      'custom-',
    );
    final inputFill = isDark ? const Color(0xFF172131) : Colors.white;

    void update(String key, String value) {
      onUpdateRow(index, {...row.inputs, key: value});
    }

    Widget editField(
      String field,
      String value, {
      String? label,
      bool numeric = false,
      TextAlign textAlign = TextAlign.start,
    }) {
      return TextFormField(
        key: ValueKey('$field-${row.id}'),
        initialValue: value,
        textAlign: textAlign,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        inputFormatters: numeric
            ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
            : null,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          filled: true,
          fillColor: inputFill,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 9,
          ),
        ),
        onChanged: (value) => update(field, value),
      );
    }

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2332) : Colors.white,
        border: Border.all(color: color.withValues(alpha: .2)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                serial,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                uom,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (isCustom)
            editField(ExtraCostRow.itemName, name, label: 'Item name')
          else
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          if (isCustom) ...[
            const SizedBox(height: 7),
            editField(ExtraCostRow.uom, uom, label: 'Unit'),
          ],
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: editField(
                  ExtraCostRow.quantity,
                  row.inputs[ExtraCostRow.quantity] ?? '',
                  label: 'Qty',
                  numeric: true,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: isCustom
                    ? editField(
                        ExtraCostRow.rate,
                        row.inputs[ExtraCostRow.rate] ?? '0',
                        label: 'Rate',
                        numeric: true,
                        textAlign: TextAlign.right,
                      )
                    : InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Rate',
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 9,
                          ),
                        ),
                        child: Text(
                          _money(calculated.rate ?? 0),
                          textAlign: TextAlign.right,
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 5,
            children: [
              Text(
                'Markup ${(((calculated.markupMultiplier ?? ExtraCostCatalogItem.markupMultiplier) - 1) * 100).toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Net ${_money(calculated.netRate ?? 0)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Cost ${_money(calculated.totalCost ?? 0)}',
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _categoryTotal(List<(int, ExtraCostRow)> rows) {
    return rows.fold<double>(0, (sum, entry) {
      return sum +
          (ExtraCostCalculator.calculate(inputs: entry.$2.inputs).totalCost ??
              0);
    });
  }

  String _money(double value) =>
      '\$${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
}
