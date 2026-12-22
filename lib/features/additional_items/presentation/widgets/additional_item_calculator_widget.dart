import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/additional_item/additional_item_row.dart';
import 'additional_item_table_row.dart';

class AdditionalItemCalculatorWidget extends StatelessWidget {
  final String projectKey;
  final String currentBuilding;
  final List<String> buildingLabels;
  final List<AdditionalItemRow> unsavedRows;
  final Function(String) onBuildingChanged;
  final VoidCallback onMoveToNextBuilding;
  final VoidCallback onAddRow;
  final Function(int, Map<String, String>) onUpdateRow;
  final Function(int) onDeleteRow;
  final VoidCallback onSaveEntry;

  const AdditionalItemCalculatorWidget({
    super.key,
    required this.projectKey,
    required this.currentBuilding,
    required this.buildingLabels,
    required this.unsavedRows,
    required this.onBuildingChanged,
    required this.onMoveToNextBuilding,
    required this.onAddRow,
    required this.onUpdateRow,
    required this.onDeleteRow,
    required this.onSaveEntry,
  });

  bool _hasValidRows() {
    return unsavedRows.any((row) {
      final qty = row.inputs[AdditionalItemRow.qty] ?? '';
      final rate = row.inputs[AdditionalItemRow.rate] ?? '';

      return qty.isNotEmpty &&
          rate.isNotEmpty &&
          (double.tryParse(qty) ?? 0) > 0 &&
          (double.tryParse(rate) ?? 0) > 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with building selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Additional Items - Enter Details',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                // Building selector and Move to Next button
                if (buildingLabels.isNotEmpty)
                  Row(
                    children: [
                      Text(
                        'Building:',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      SizedBox(width: AppTheme.spacing8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppTheme.spacing12,
                          vertical: AppTheme.spacing8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusInput,
                          ),
                          border: Border.all(color: AppColors.primaryBlue),
                        ),
                        child: DropdownButton<String>(
                          value: currentBuilding.isNotEmpty
                              ? currentBuilding
                              : buildingLabels.first,
                          underline: const SizedBox.shrink(),
                          isDense: true,
                          items: buildingLabels.map((label) {
                            return DropdownMenuItem(
                              value: label,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              onBuildingChanged(value);
                            }
                          },
                        ),
                      ),
                      SizedBox(width: AppTheme.spacing8),
                      OutlinedButton.icon(
                        onPressed: onMoveToNextBuilding,
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('Move to Next Building'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryBlue,
                          side: BorderSide(color: AppColors.primaryBlue),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            SizedBox(height: AppTheme.spacing16),

            // Rows
            ...unsavedRows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              return Padding(
                padding: EdgeInsets.only(bottom: AppTheme.spacing12),
                child: AdditionalItemTableRow(
                  key: ValueKey(row.id),
                  row: row,
                  index: index,
                  onUpdate: (inputs) => onUpdateRow(index, inputs),
                  onDelete: () => onDeleteRow(index),
                ),
              );
            }),
            SizedBox(height: AppTheme.spacing16),

            // Action buttons
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onAddRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Row'),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primaryBlue),
                    foregroundColor: AppColors.primaryBlue,
                  ),
                ),
                SizedBox(width: AppTheme.spacing12),
                ElevatedButton.icon(
                  onPressed: _hasValidRows() ? onSaveEntry : null,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Entry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.textSecondary.withValues(
                      alpha: 0.3,
                    ),
                    disabledForegroundColor: Colors.white.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
