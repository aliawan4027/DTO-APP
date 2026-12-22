import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/activity_log_provider.dart';
import '../../../../core/providers/project_summary_provider.dart';
import '../../../../core/utils/project_size_sync.dart';
import '../../../../data/models/activity_log.dart';
import '../../../../data/models/project.dart';
import '../../../../domain/steel/steel_row.dart';
import 'steel_table_row.dart';

class SteelCalculatorWidget extends ConsumerWidget {
  final String projectKey;
  final String userId;
  final List<SteelRow> unsavedRows;
  final VoidCallback onAddRow;
  final Function(int index, SteelRow updatedRow) onUpdateRow;
  final Function(int index) onDeleteRow;
  final Function(int index) onCopyRowDown;
  final Function(int index) onCycleBuildingUp;
  final VoidCallback onSaveAllRows;
  final Function(String building)? onBuildingChanged;
  final VoidCallback? onMoveToNextBuilding;
  final String? currentBuilding;
  final VoidCallback? onSaveSuccess;
  final bool compactLayout;

  const SteelCalculatorWidget({
    super.key,
    required this.projectKey,
    required this.userId,
    required this.unsavedRows,
    required this.onAddRow,
    required this.onUpdateRow,
    required this.onDeleteRow,
    required this.onCopyRowDown,
    required this.onCycleBuildingUp,
    required this.onSaveAllRows,
    this.onBuildingChanged,
    this.onMoveToNextBuilding,
    this.currentBuilding,
    this.onSaveSuccess,
    this.compactLayout = false,
  });

  Future<void> _onSaveEntry(BuildContext context, WidgetRef ref) async {
    // Validate that at least one row has valid data
    final validRows = unsavedRows.where((row) {
      final section = row.inputs[SteelRow.steelSection] ?? '';
      final qty = row.inputs[SteelRow.qty] ?? '';
      final length = row.inputs[SteelRow.unitLength] ?? '';

      return section.isNotEmpty &&
          qty.isNotEmpty &&
          length.isNotEmpty &&
          (double.tryParse(qty) ?? 0) > 0 &&
          (double.tryParse(length) ?? 0) > 0;
    }).toList();

    if (validRows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please add at least one valid row before saving (Section, Qty > 0, Length > 0 required)',
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    // Get project name for logging
    final projectsAsync = ref.read(watchProjectsProvider);
    String? projectName;
    await projectsAsync.whenData((projects) {
      final project = projects.cast<Project?>().firstWhere(
        (p) => p?.projectKey == projectKey,
        orElse: () => null,
      );
      projectName = project?.name;
    });

    try {
      // Update all rows with correct entryId before saving
      final timestamp = DateTime.now();
      final entryId = 'entry_${timestamp.millisecondsSinceEpoch}';

      final rowsToSave = validRows.map((row) {
        return row.copyWith(
          entryId: entryId,
          updatedAt: timestamp,
          updatedBy: userId,
        );
      }).toList();

      await ref
          .read(steelRepositoryProvider)
          .saveEntry(projectKey: projectKey, rows: rowsToSave, userUid: userId);

      final projectSize = await syncProjectSizeFromSteelRows(
        ref,
        projectKey: projectKey,
        userUid: userId,
      );

      // Log successful creation
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.steelTonnageCreated,
            description:
                'Created ${rowsToSave.length} steel tonnage row(s) in project ${projectName ?? projectKey}',
            projectKey: projectKey,
            projectName: projectName,
            status: 'Success',
          );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            projectSize == null
                ? '${rowsToSave.length} row(s) saved successfully'
                : '${rowsToSave.length} row(s) saved. Project size updated to ${projectSize.displayName}.',
          ),
          backgroundColor: AppColors.success,
        ),
      );

      onSaveSuccess?.call();
    } catch (e) {
      // Log failed creation
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.steelTonnageCreated,
            description:
                'Failed to create steel tonnage rows in project ${projectName ?? projectKey}: $e',
            projectKey: projectKey,
            projectName: projectName,
            status: 'Failed',
          );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving entry: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  bool _hasValidRows() {
    return unsavedRows.any((row) {
      final section = row.inputs[SteelRow.steelSection] ?? '';
      final qty = row.inputs[SteelRow.qty] ?? '';
      final length = row.inputs[SteelRow.unitLength] ?? '';

      return section.isNotEmpty &&
          qty.isNotEmpty &&
          length.isNotEmpty &&
          (double.tryParse(qty) ?? 0) > 0 &&
          (double.tryParse(length) ?? 0) > 0;
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get project to access steel calculation rates
    final projectsAsync = ref.watch(watchProjectsProvider);
    final summary = ref
        .watch(
          projectSummaryProvider(
            ProjectSummaryParams(
              projectKey: projectKey,
              unsavedSteelRows: unsavedRows,
            ),
          ),
        )
        .valueOrNull;

    return projectsAsync.when(
      data: (projects) {
        // Find current project by projectKey
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == projectKey,
          orElse: () => null,
        );

        // Extract project-specific rates if available
        Map<String, double>? projectRates;
        if (project != null) {
          projectRates = {
            if (project.massIncludingWMultiplier != null)
              'massIncludingW': project.massIncludingWMultiplier!,
            if (project.processingRate != null)
              'processing': project.processingRate!,
            if (project.totalHrsMultiplier != null)
              'totalHrs': project.totalHrsMultiplier!,
            if (project.fabricationComplexity != null)
              'fabricationComplexity': project.fabricationComplexity!,
            if (project.indirectCostRate != null)
              'indirect': project.indirectCostRate!,
            if (project.installationCostRate != null)
              'installationCost': project.installationCostRate!,
          };
        }
        if (summary != null) {
          projectRates = {
            ...?projectRates,
            'processing': summary.matrixRates['processingCost'] ?? 0,
            'indirect': summary.matrixRates['indirectCost'] ?? 0,
            'fabricationRate': summary.matrixRates['fabricationCost'] ?? 0,
            'hrsRate': summary.matrixRates['hrsRate'] ?? 0,
            'zpRate': summary.matrixRates['zp'] ?? 0,
            'hdgRate': summary.matrixRates['hdg'] ?? 0,
            'threeCoatRate': summary.matrixRates['threeCoat'] ?? 0,
            'fireRatingRate': summary.matrixRates['fireRating'] ?? 0,
            'installationCost': summary.matrixRates['installationCost'] ?? 0,
            'installationMarginRate':
                summary.matrixRates['installationMargins'] ?? 0,
            'overallProfitMarginRate':
                summary.matrixRates['overallProfitMargins'] ?? 0,
          };
        }

        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          ),
          child: Padding(
            padding: EdgeInsets.all(AppTheme.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Keep the building controls, but let the shared page header
                // supply the section title in the compact calculator layout.
                if (!compactLayout ||
                    (project?.buildingLabels?.isNotEmpty ?? false))
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (!compactLayout)
                        Text(
                          'Steel Members - Enter Details',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      // Building selector and Move to Next button
                      if (project != null &&
                          project.buildingLabels != null &&
                          project.buildingLabels!.isNotEmpty)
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
                                color: AppColors.primaryBlue.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusInput,
                                ),
                                border: Border.all(
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                              child: DropdownButton<String>(
                                value:
                                    currentBuilding ??
                                    project.buildingLabels!.first,
                                underline: SizedBox.shrink(),
                                isDense: true,
                                items: project.buildingLabels!.map((label) {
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
                                  if (value != null &&
                                      onBuildingChanged != null) {
                                    onBuildingChanged!(value);
                                  }
                                },
                              ),
                            ),
                            if (onMoveToNextBuilding != null) ...[
                              SizedBox(width: AppTheme.spacing8),
                              OutlinedButton.icon(
                                onPressed: onMoveToNextBuilding,
                                icon: Icon(Icons.arrow_forward, size: 16),
                                label: Text('Move to Next Building'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryBlue,
                                  side: BorderSide(
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
                if (!compactLayout ||
                    (project?.buildingLabels?.isNotEmpty ?? false))
                  SizedBox(height: AppTheme.spacing16),
                // Rows
                ...unsavedRows.asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(bottom: AppTheme.spacing12),
                    child: SteelTableRow(
                      key: ValueKey(row.id),
                      row: row,
                      index: index,
                      projectKey: projectKey,
                      onUpdate: (updatedRow) => onUpdateRow(index, updatedRow),
                      onDelete: () => onDeleteRow(index),
                      onCopyRowDown: () => onCopyRowDown(index),
                      onCycleBuildingUp: () => onCycleBuildingUp(index),
                      onSaveAllRows: onSaveAllRows,
                      onFocusNextRow: index < unsavedRows.length - 1
                          ? null
                          : () {
                              // Focus will happen after the new row is added
                              // We'll trigger this after the row is in the list
                            },
                      projectRates: projectRates,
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
                      onPressed: _hasValidRows()
                          ? () => _onSaveEntry(context, ref)
                          : null,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Entry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.textSecondary
                            .withValues(alpha: 0.3),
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
      },
      loading: () => const Card(child: CircularProgressIndicator()),
      error: (e, st) => Card(child: Text('Error loading project: $e')),
    );
  }
}
