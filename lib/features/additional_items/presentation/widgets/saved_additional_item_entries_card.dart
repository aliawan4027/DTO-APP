import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/additional_item_providers.dart';
import '../../../../core/providers/activity_log_provider.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../data/models/activity_log.dart';
import '../../../../domain/additional_item/additional_item_row.dart';
import '../../../../domain/additional_item/additional_item_calculator.dart';

class SavedAdditionalItemEntriesCard extends ConsumerStatefulWidget {
  final String projectKey;

  const SavedAdditionalItemEntriesCard({super.key, required this.projectKey});

  @override
  ConsumerState<SavedAdditionalItemEntriesCard> createState() =>
      _SavedAdditionalItemEntriesCardState();
}

class _SavedAdditionalItemEntriesCardState
    extends ConsumerState<SavedAdditionalItemEntriesCard> {
  @override
  Widget build(BuildContext context) {
    final rowsAsync = ref.watch(additionalItemRowsProvider(widget.projectKey));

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
            SizedBox(height: AppTheme.spacing16),
            rowsAsync.when(
              skipLoadingOnReload: true,
              data: (rows) {
                if (rows.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppTheme.spacing24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 48,
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.5,
                            ),
                          ),
                          SizedBox(height: AppTheme.spacing8),
                          Text(
                            'No saved entries',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Group by building label
                final buildingsMap =
                    <String, Map<String, List<AdditionalItemRow>>>{};
                for (final row in rows) {
                  final building = row.buildingLabel ?? 'No Building';
                  if (!buildingsMap.containsKey(building)) {
                    buildingsMap[building] = {};
                  }
                  if (!buildingsMap[building]!.containsKey(row.entryId)) {
                    buildingsMap[building]![row.entryId] = [];
                  }
                  buildingsMap[building]![row.entryId]!.add(row);
                }

                return Column(
                  children: [
                    ...buildingsMap.entries.map((buildingEntry) {
                      return _buildBuildingGroup(
                        context,
                        ref,
                        buildingEntry.key,
                        buildingEntry.value,
                      );
                    }).toList(),
                    _buildGrandTotalTable(context, rows),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) =>
                  Text('Error: $e', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrandTotalTable(
    BuildContext context,
    List<AdditionalItemRow> allRows,
  ) {
    // Calculate grand totals
    double gtGrouting = 0, gtHDBolts = 0, gtChemset = 0, gtQty = 0, gtCost = 0;

    for (final row in allRows) {
      final grouting =
          double.tryParse(row.inputs[AdditionalItemRow.groutingCost] ?? '0') ??
          0;
      final hdBolts =
          double.tryParse(row.inputs[AdditionalItemRow.hdBoltsCost] ?? '0') ??
          0;
      final chemset =
          double.tryParse(row.inputs[AdditionalItemRow.chemsetCost] ?? '0') ??
          0;
      final qty =
          double.tryParse(row.inputs[AdditionalItemRow.qty] ?? '0') ?? 0;

      gtGrouting += grouting;
      gtHDBolts += hdBolts;
      gtChemset += chemset;
      gtQty += qty;

      final calculated = AdditionalItemCalculator.calculate(inputs: row.inputs);
      if (calculated.cost != null) gtCost += calculated.cost!;
    }

    final hStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      fontSize: 11,
    );
    final vStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 12,
      color: Colors.black87,
    );

    return Padding(
      padding: EdgeInsets.only(
        top: AppTheme.spacing16,
        bottom: AppTheme.spacing32,
      ),
      child: Column(
        children: [
          // Red gradient banner
          Container(
            padding: EdgeInsets.symmetric(vertical: AppTheme.spacing12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFef4444), Color(0xFFb91c1c)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '★  GRAND TOTAL — ALL BUILDINGS  ★',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          SizedBox(height: AppTheme.spacing12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFef4444), width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFdc2626),
                ),
                dataRowColor: WidgetStateProperty.all(const Color(0xFFfee2e2)),
                headingRowHeight: 40,
                dataRowMinHeight: 40,
                columnSpacing: 14,
                horizontalMargin: 12,
                columns: [
                  DataColumn(label: Text('Grouting \$', style: hStyle)),
                  DataColumn(label: Text('HD Bolts \$', style: hStyle)),
                  DataColumn(label: Text('Chemset \$', style: hStyle)),
                  DataColumn(label: Text('Qty', style: hStyle)),
                  DataColumn(
                    label: Text(
                      'TOTAL COST \$',
                      style: hStyle.copyWith(fontSize: 12),
                    ),
                  ),
                ],
                rows: [
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          '\$${gtGrouting.toStringAsFixed(2)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(
                        Text(
                          '\$${gtHDBolts.toStringAsFixed(2)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(
                        Text(
                          '\$${gtChemset.toStringAsFixed(2)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(Text(gtQty.toStringAsFixed(0), style: vStyle)),
                      DataCell(
                        Text(
                          '\$${gtCost.toStringAsFixed(2)}',
                          style: vStyle.copyWith(
                            fontSize: 13,
                            color: const Color(0xFFdc2626),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuildingGroup(
    BuildContext context,
    WidgetRef ref,
    String buildingLabel,
    Map<String, List<AdditionalItemRow>> entriesMap,
  ) {
    // Merge all rows from all entries in this building
    final allRowsInBuilding = <AdditionalItemRow>[];
    for (final rows in entriesMap.values) {
      allRowsInBuilding.addAll(rows);
    }

    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacing24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Building header with edit button
          Container(
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Building $buildingLabel Calculations',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(width: 12),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showEditBuildingLabelDialog(
                      context,
                      ref,
                      buildingLabel,
                      allRowsInBuilding,
                    ),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit, size: 14, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          // Single table for all rows in this building
          _buildBuildingTable(context, ref, allRowsInBuilding),
        ],
      ),
    );
  }

  Widget _buildBuildingTable(
    BuildContext context,
    WidgetRef ref,
    List<AdditionalItemRow> rows,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Calculate totals
    double totalGrouting = 0,
        totalHDBolts = 0,
        totalChemset = 0,
        totalQty = 0,
        totalCost = 0;

    for (final row in rows) {
      final grouting =
          double.tryParse(row.inputs[AdditionalItemRow.groutingCost] ?? '0') ??
          0;
      final hdBolts =
          double.tryParse(row.inputs[AdditionalItemRow.hdBoltsCost] ?? '0') ??
          0;
      final chemset =
          double.tryParse(row.inputs[AdditionalItemRow.chemsetCost] ?? '0') ??
          0;
      final qty =
          double.tryParse(row.inputs[AdditionalItemRow.qty] ?? '0') ?? 0;

      totalGrouting += grouting;
      totalHDBolts += hdBolts;
      totalChemset += chemset;
      totalQty += qty;

      final calculated = AdditionalItemCalculator.calculate(inputs: row.inputs);
      if (calculated.cost != null) totalCost += calculated.cost!;
    }

    final totalStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: Colors.white,
    );

    // Build total row
    final totalRow = DataRow(
      color: WidgetStateProperty.all(const Color(0xFFef4444)),
      cells: [
        _totalCell('TOTAL', totalStyle),
        _totalCell('\$${totalGrouting.toStringAsFixed(2)}', totalStyle),
        _totalCell('\$${totalHDBolts.toStringAsFixed(2)}', totalStyle),
        _totalCell('\$${totalChemset.toStringAsFixed(2)}', totalStyle),
        _totalCell('', totalStyle),
        _totalCell('', totalStyle),
        _totalCell('', totalStyle),
        _totalCell(totalQty.toStringAsFixed(0), totalStyle),
        _totalCell('', totalStyle),
        _totalCell(
          '\$${totalCost.toStringAsFixed(2)}',
          totalStyle.copyWith(fontSize: 12),
        ),
        _totalCell('', totalStyle),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 42,
          dataRowMinHeight: 32,
          dataRowMaxHeight: 32,
          horizontalMargin: 8,
          columnSpacing: 10,
          headingRowColor: WidgetStateProperty.all(const Color(0xFF1e3a8a)),
          border: TableBorder(
            horizontalInside: BorderSide(
              color: isDark ? const Color(0xFF33404c) : const Color(0xFFbfdbfe),
              width: 1,
            ),
          ),
          columns: [
            _buildColumn('Sr#', 62),
            _buildColumn('Grouting \$', 143),
            _buildColumn('HD Bolts \$', 143),
            _buildColumn('Chemset \$', 143),
            _buildColumn('Location', 205),
            _buildColumn('Part No.', 205),
            _buildColumn('Section', 163),
            _buildColumn('Qty', 102),
            _buildColumn('Rate \$', 123),
            _buildColumn('Cost \$', 183),
            _buildColumn('Actions', 143),
          ],
          rows: [
            ...rows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              return _buildDataRow(context, ref, row, index, isDark);
            }).toList(),
            totalRow,
          ],
        ),
      ),
    );
  }

  DataCell _totalCell(String text, TextStyle style) {
    return DataCell(
      Center(
        child: Text(
          text,
          style: style,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  DataColumn _buildColumn(String label, double width) {
    return DataColumn(
      label: SizedBox(
        width: width,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  DataRow _buildDataRow(
    BuildContext context,
    WidgetRef ref,
    AdditionalItemRow row,
    int index,
    bool isDark,
  ) {
    // Calculate
    final calculated = AdditionalItemCalculator.calculate(inputs: row.inputs);

    final cellStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.w600);

    return DataRow(
      color: WidgetStateProperty.all(
        index.isEven
            ? (isDark ? const Color(0xFF0f172a) : const Color(0xFFf0f9ff))
            : (isDark ? const Color(0xFF1e293b) : Colors.white),
      ),
      cells: [
        _buildCell((index + 1).toString(), 59, cellStyle),
        _buildCell(
          row.inputs[AdditionalItemRow.groutingCost] ?? '',
          139,
          cellStyle,
        ),
        _buildCell(
          row.inputs[AdditionalItemRow.hdBoltsCost] ?? '',
          139,
          cellStyle,
        ),
        _buildCell(
          row.inputs[AdditionalItemRow.chemsetCost] ?? '',
          139,
          cellStyle,
        ),
        _buildCell(
          row.inputs[AdditionalItemRow.location] ?? '',
          199,
          cellStyle,
        ),
        _buildCell(row.inputs[AdditionalItemRow.partNo] ?? '', 199, cellStyle),
        _buildCell(row.inputs[AdditionalItemRow.section] ?? '', 159, cellStyle),
        _buildCell(calculated.qty?.toString() ?? '—', 99, cellStyle),
        _buildCell(calculated.rate?.toStringAsFixed(2) ?? '—', 119, cellStyle),
        _buildCell(
          calculated.cost != null
              ? '\$${calculated.cost!.toStringAsFixed(2)}'
              : '—',
          179,
          cellStyle.copyWith(
            color: AppColors.primaryBlue,
            fontWeight: FontWeight.w700,
          ),
        ),
        DataCell(
          SizedBox(
            width: 139,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.edit,
                    size: 14,
                    color: AppColors.primaryBlue,
                  ),
                  onPressed: () => _showEditDialog(context, ref, row),
                  padding: EdgeInsets.all(2),
                  constraints: BoxConstraints(minWidth: 24, minHeight: 24),
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: Icon(Icons.delete, size: 14, color: AppColors.danger),
                  onPressed: () => _deleteRow(context, ref, row),
                  padding: EdgeInsets.all(2),
                  constraints: BoxConstraints(minWidth: 24, minHeight: 24),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  DataCell _buildCell(String value, double width, TextStyle style) {
    return DataCell(
      SafeTooltip(
        message: value,
        waitDuration: const Duration(milliseconds: 500),
        child: SizedBox(
          width: width,
          child: Center(
            child: Text(
              value,
              style: style,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    AdditionalItemRow row,
  ) async {
    // Create controllers with current values
    final controllers = {
      AdditionalItemRow.groutingCost: TextEditingController(
        text: row.inputs[AdditionalItemRow.groutingCost] ?? '',
      ),
      AdditionalItemRow.hdBoltsCost: TextEditingController(
        text: row.inputs[AdditionalItemRow.hdBoltsCost] ?? '',
      ),
      AdditionalItemRow.chemsetCost: TextEditingController(
        text: row.inputs[AdditionalItemRow.chemsetCost] ?? '',
      ),
      AdditionalItemRow.location: TextEditingController(
        text: row.inputs[AdditionalItemRow.location] ?? '',
      ),
      AdditionalItemRow.partNo: TextEditingController(
        text: row.inputs[AdditionalItemRow.partNo] ?? '',
      ),
      AdditionalItemRow.section: TextEditingController(
        text: row.inputs[AdditionalItemRow.section] ?? '',
      ),
      AdditionalItemRow.qty: TextEditingController(
        text: row.inputs[AdditionalItemRow.qty] ?? '',
      ),
      AdditionalItemRow.rate: TextEditingController(
        text: row.inputs[AdditionalItemRow.rate] ?? '',
      ),
    };

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Additional Item Row'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildEditField(
                  'Grouting Cost \$',
                  controllers[AdditionalItemRow.groutingCost]!,
                  true,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'HD Bolts Cost \$',
                  controllers[AdditionalItemRow.hdBoltsCost]!,
                  true,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'Chemset Cost \$',
                  controllers[AdditionalItemRow.chemsetCost]!,
                  true,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'Location',
                  controllers[AdditionalItemRow.location]!,
                  false,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'Part No.',
                  controllers[AdditionalItemRow.partNo]!,
                  false,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'Section',
                  controllers[AdditionalItemRow.section]!,
                  false,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'Qty',
                  controllers[AdditionalItemRow.qty]!,
                  true,
                ),
                SizedBox(height: 12),
                _buildEditField(
                  'Rate \$',
                  controllers[AdditionalItemRow.rate]!,
                  true,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              for (final controller in controllers.values) {
                controller.dispose();
              }
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Create updated row with new values
              final updatedInputs = {
                AdditionalItemRow.groutingCost:
                    controllers[AdditionalItemRow.groutingCost]!.text,
                AdditionalItemRow.hdBoltsCost:
                    controllers[AdditionalItemRow.hdBoltsCost]!.text,
                AdditionalItemRow.chemsetCost:
                    controllers[AdditionalItemRow.chemsetCost]!.text,
                AdditionalItemRow.location:
                    controllers[AdditionalItemRow.location]!.text,
                AdditionalItemRow.partNo:
                    controllers[AdditionalItemRow.partNo]!.text,
                AdditionalItemRow.section:
                    controllers[AdditionalItemRow.section]!.text,
                AdditionalItemRow.qty: controllers[AdditionalItemRow.qty]!.text,
                AdditionalItemRow.rate:
                    controllers[AdditionalItemRow.rate]!.text,
              };

              final updatedRow = row.copyWith(
                inputs: updatedInputs,
                updatedAt: DateTime.now(),
              );

              // Get project name for logging
              final projectsAsync = ref.read(watchProjectsProvider);
              String? projectName;
              await projectsAsync.whenData((projects) {
                final project = projects.cast().firstWhere(
                  (p) => p?.projectKey == row.projectKey,
                  orElse: () => null,
                );
                projectName = project?.name;
              });

              // Build changes map
              final changes = <String, dynamic>{};
              row.inputs.forEach((key, oldValue) {
                final newValue = updatedInputs[key];
                if (oldValue != newValue) {
                  changes[key] = {'before': oldValue, 'after': newValue};
                }
              });

              try {
                await ref
                    .read(additionalItemRowRepositoryProvider)
                    .updateRow(
                      before: row,
                      after: updatedRow,
                      userUid: 'current',
                    );

                // Log successful edit
                await ref
                    .read(activityLogControllerProvider.notifier)
                    .logAction(
                      action: ActivityAction.additionalItemEdited,
                      description:
                          'Edited additional item row in project ${projectName ?? row.projectKey}',
                      projectKey: row.projectKey,
                      projectName: projectName,
                      changes: changes,
                      status: 'Success',
                    );

                for (final controller in controllers.values) {
                  controller.dispose();
                }

                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Row updated successfully'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                // Log failed edit
                await ref
                    .read(activityLogControllerProvider.notifier)
                    .logAction(
                      action: ActivityAction.additionalItemEdited,
                      description:
                          'Failed to edit additional item row in project ${projectName ?? row.projectKey}: $e',
                      projectKey: row.projectKey,
                      projectName: projectName,
                      status: 'Failed',
                    );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error updating row: $e'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildEditField(
    String label,
    TextEditingController controller,
    bool isNumeric,
  ) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      keyboardType: isNumeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: isNumeric
          ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
          : null,
    );
  }

  Future<void> _deleteRow(
    BuildContext context,
    WidgetRef ref,
    AdditionalItemRow row,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Row'),
        content: const Text('Are you sure you want to delete this row?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Get project name for logging
      final projectsAsync = ref.read(watchProjectsProvider);
      String? projectName;
      await projectsAsync.whenData((projects) {
        final project = projects.cast().firstWhere(
          (p) => p?.projectKey == row.projectKey,
          orElse: () => null,
        );
        projectName = project?.name;
      });

      try {
        await ref
            .read(additionalItemRowRepositoryProvider)
            .deleteRow(
              projectKey: row.projectKey,
              entryId: row.entryId,
              rowId: row.id,
              userUid: 'current',
            );

        // Log successful deletion
        await ref
            .read(activityLogControllerProvider.notifier)
            .logAction(
              action: ActivityAction.additionalItemDeleted,
              description:
                  'Deleted additional item row from project ${projectName ?? row.projectKey}',
              projectKey: row.projectKey,
              projectName: projectName,
              status: 'Success',
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Row deleted successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        // Log failed deletion
        await ref
            .read(activityLogControllerProvider.notifier)
            .logAction(
              action: ActivityAction.additionalItemDeleted,
              description:
                  'Failed to delete additional item row from project ${projectName ?? row.projectKey}: $e',
              projectKey: row.projectKey,
              projectName: projectName,
              status: 'Failed',
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting row: $e'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  Future<void> _showEditBuildingLabelDialog(
    BuildContext context,
    WidgetRef ref,
    String currentLabel,
    List<AdditionalItemRow> rowsInBuilding,
  ) async {
    // Only edit the label part (e.g., "A", "B", "Shed1"), not "Building X"
    final controller = TextEditingController(text: currentLabel);

    try {
      final newLabel = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.edit, color: AppColors.primaryBlue),
              SizedBox(width: 12),
              Text('Edit Building Label'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update the building label for ${rowsInBuilding.length} rows',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Building Label',
                    hintText: 'e.g., A, B, Shed1, Main Building',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.label),
                    isDense: true,
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Enter only the building label.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Building label cannot be empty'),
                      backgroundColor: AppColors.warning,
                    ),
                  );
                  return;
                }
                Navigator.of(context).pop(trimmed);
              },
              icon: Icon(Icons.save, size: 18),
              label: Text('Update'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );

      if (newLabel != null && newLabel != currentLabel) {
        try {
          // Update all rows in this building with the new label
          for (final row in rowsInBuilding) {
            final updatedRow = row.copyWith(
              buildingLabel: newLabel,
              updatedAt: DateTime.now(),
            );

            await ref
                .read(additionalItemRowRepositoryProvider)
                .updateRow(before: row, after: updatedRow, userUid: 'current');
          }

          // Invalidate the provider to trigger UI refresh
          ref.invalidate(additionalItemRowsProvider(widget.projectKey));

          // Get project name for logging
          final projectsAsync = ref.read(watchProjectsProvider);
          String? projectName;
          if (rowsInBuilding.isNotEmpty) {
            await projectsAsync.whenData((projects) {
              final project = projects.cast().firstWhere(
                (p) => p?.projectKey == widget.projectKey,
                orElse: () => null,
              );
              projectName = project?.name;
            });

            // Log activity
            await ref
                .read(activityLogControllerProvider.notifier)
                .logAction(
                  action: ActivityAction.additionalItemEdited,
                  description:
                      'Changed building label from "$currentLabel" to "$newLabel" (${rowsInBuilding.length} rows) in project ${projectName ?? widget.projectKey}',
                  projectKey: widget.projectKey,
                  projectName: projectName,
                  changes: {
                    'oldLabel': currentLabel,
                    'newLabel': newLabel,
                    'rowCount': rowsInBuilding.length,
                  },
                  status: 'Success',
                );
          }

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Building label updated: "$currentLabel" → "$newLabel"',
                ),
                backgroundColor: AppColors.success,
                duration: Duration(seconds: 3),
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error updating building label: $e'),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        }
      }
    } finally {
      // Always dispose the controller when done
      controller.dispose();
    }
  }
}
