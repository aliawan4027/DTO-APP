import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/purlin_providers.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/activity_log_provider.dart';
import '../../../../data/models/project.dart';
import '../../../../data/models/activity_log.dart';
import '../../../../domain/purlin/purlin_row.dart';
import 'purlin_table_row.dart';

class PurlinCalculatorWidget extends ConsumerWidget {
  final String projectKey;
  final String userId;
  final List<PurlinRow> unsavedRows;
  final VoidCallback onAddRow;
  final Function(int index, PurlinRow updatedRow) onUpdateRow;
  final Function(int index) onDeleteRow;
  final VoidCallback? onSaveSuccess;
  final Function(String building)? onBuildingChanged;
  final VoidCallback? onMoveToNextBuilding;
  final String? currentBuilding;
  final double installRate; // Add install rate parameter
  final bool compactLayout;

  const PurlinCalculatorWidget({
    super.key,
    required this.projectKey,
    required this.userId,
    required this.unsavedRows,
    required this.onAddRow,
    required this.onUpdateRow,
    required this.onDeleteRow,
    this.onSaveSuccess,
    this.onBuildingChanged,
    this.onMoveToNextBuilding,
    this.currentBuilding,
    this.installRate = 10.0, // Default value
    this.compactLayout = false,
  });

  Future<void> _onSaveEntry(BuildContext context, WidgetRef ref) async {
    // Validate rows
    final validRows = unsavedRows.where((row) {
      final section = row.inputs[PurlinRow.section] ?? '';
      final length = row.inputs[PurlinRow.length] ?? '';

      return section.isNotEmpty && length.isNotEmpty;
    }).toList();

    if (validRows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please add at least one valid row (Section and Length required)',
          ),
          backgroundColor: AppColors.warning,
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
          .read(purlinRowRepositoryProvider)
          .saveEntry(projectKey: projectKey, rows: rowsToSave, userUid: userId);

      // Log activity
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.purlinsCreated,
            description:
                'Created ${rowsToSave.length} purlin row(s) in project ${projectName ?? projectKey}',
            projectKey: projectKey,
            projectName: projectName,
            status: 'Success',
          );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${rowsToSave.length} row(s) saved successfully'),
          backgroundColor: AppColors.success,
        ),
      );

      onSaveSuccess?.call();
    } catch (e) {
      // Log failure
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.purlinsCreated,
            description: 'Failed to create purlin rows: $e',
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
      final section = row.inputs[PurlinRow.section] ?? '';
      final length = row.inputs[PurlinRow.length] ?? '';
      return section.isNotEmpty && length.isNotEmpty;
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get project to access purlin calculation settings
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        // Find current project by projectKey
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == projectKey,
          orElse: () => null,
        );

        // Extract project-specific settings if available
        Map<String, double>? projectSettings;
        if (project != null) {
          projectSettings = {
            'purlinFactor': 1.10, // 10% allowance
            'installRate': installRate, // Use installRate from widget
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
                if (!compactLayout ||
                    (project?.buildingLabels?.isNotEmpty ?? false))
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (!compactLayout)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Purlin Calculator',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Enter take-off values below. Calculated fields update automatically.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      // Building selector and Move to Next button
                      if (project != null &&
                          project.buildingLabels != null &&
                          project.buildingLabels!.isNotEmpty)
                        Flexible(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                Text(
                                  'Building:',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelMedium,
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
                          ),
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
                    child: PurlinTableRow(
                      key: ValueKey(row.id),
                      row: row,
                      index: index,
                      projectKey: projectKey,
                      onUpdate: (updatedRow) => onUpdateRow(index, updatedRow),
                      onDelete: () => onDeleteRow(index),
                      projectSettings: projectSettings,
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
