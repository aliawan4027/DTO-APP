import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/additional_item_providers.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../data/models/activity_log.dart';
import '../../../data/models/project.dart';
import '../../../domain/additional_item/additional_item_row.dart';
import '../../dashboard/widgets/project_live_summary_card.dart';
import '../../steel/presentation/widgets/project_selector.dart';
import 'widgets/additional_item_calculator_widget.dart';
import 'widgets/saved_additional_item_entries_card.dart';

/// Additional Items Calculator - main screen matching Steel Tonnage architecture
class AdditionalItemsScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey;

  const AdditionalItemsScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<AdditionalItemsScreen> createState() =>
      _AdditionalItemsScreenState();
}

class _AdditionalItemsScreenState extends ConsumerState<AdditionalItemsScreen> {
  String? _selectedProjectKey;
  String? _currentBuilding;
  final List<AdditionalItemRow> _unsavedRows = [];

  @override
  void initState() {
    super.initState();
    _selectedProjectKey = widget.initialProjectKey;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.initialProjectKey != null && _selectedProjectKey == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final projectsAsync = ref.read(watchProjectsProvider);
        projectsAsync.whenData((projects) {
          final project = projects.cast<Project?>().firstWhere(
            (p) => p?.projectKey == widget.initialProjectKey,
            orElse: () => null,
          );

          if (project != null) {
            setState(() {
              _selectedProjectKey = widget.initialProjectKey;

              if (project.buildingLabels != null &&
                  project.buildingLabels!.isNotEmpty) {
                _currentBuilding = project.buildingLabels!.first;
              }

              for (var i = 0; i < _unsavedRows.length; i++) {
                _unsavedRows[i] = _unsavedRows[i].copyWith(
                  projectKey: widget.initialProjectKey,
                  buildingLabel: _currentBuilding,
                );
              }
            });
          }
        });
      });
    }
  }

  void _setCurrentBuilding(String building) {
    setState(() {
      _currentBuilding = building;
    });
  }

  void _moveToNextBuilding(List<String> buildingLabels) {
    if (_currentBuilding == null || buildingLabels.isEmpty) return;

    final currentIndex = buildingLabels.indexOf(_currentBuilding!);
    if (currentIndex >= 0 && currentIndex < buildingLabels.length - 1) {
      setState(() {
        _currentBuilding = buildingLabels[currentIndex + 1];
      });
    }
  }

  void _addRow() {
    if (_selectedProjectKey == null) return;

    final newRow = AdditionalItemRow.create(
      projectKey: _selectedProjectKey!,
      entryId: DateTime.now().millisecondsSinceEpoch.toString(),
      buildingLabel: _currentBuilding ?? '',
    );

    setState(() {
      _unsavedRows.add(newRow);
    });
  }

  void _updateRow(int index, Map<String, String> inputs) {
    setState(() {
      _unsavedRows[index] = _unsavedRows[index].copyWith(
        inputs: inputs,
        updatedAt: DateTime.now(),
      );
    });
  }

  void _deleteRow(int index) {
    setState(() {
      _unsavedRows.removeAt(index);
    });
  }

  Future<void> _saveEntry() async {
    if (_selectedProjectKey == null || _unsavedRows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one row before saving'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    // Get project name for logging
    String? projectName;
    final projectsAsync = ref.read(watchProjectsProvider);
    projectsAsync.whenData((projects) {
      final project = projects.cast<Project?>().firstWhere(
        (p) => p?.projectKey == _selectedProjectKey,
        orElse: () => null,
      );
      projectName = project?.name;
    });

    try {
      await ref
          .read(additionalItemRowRepositoryProvider)
          .saveRows(
            projectKey: _selectedProjectKey!,
            entryId: DateTime.now().millisecondsSinceEpoch.toString(),
            rows: _unsavedRows,
            userUid: 'current',
          );

      // Log successful creation
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.additionalItemCreated,
            description:
                'Created ${_unsavedRows.length} additional item row(s) in project ${projectName ?? _selectedProjectKey}',
            projectKey: _selectedProjectKey,
            projectName: projectName,
            status: 'Success',
          );

      setState(() {
        _unsavedRows.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Entry saved successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      // Log failed creation
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.additionalItemCreated,
            description:
                'Failed to create additional item rows in project ${projectName ?? _selectedProjectKey}: $e',
            projectKey: _selectedProjectKey,
            projectName: projectName,
            status: 'Failed',
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving entry: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _refreshSavedData() {
    ref.invalidate(watchProjectsProvider);
    final projectKey = _selectedProjectKey;
    if (projectKey != null) {
      ref.invalidate(additionalItemRowsProvider(projectKey));
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Additional item data refreshed.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final currentUserAsync = ref.watch(currentUserProvider);

    final userId = currentUserAsync.when(
      data: (user) => user?.id ?? 'unknown',
      loading: () => 'unknown',
      error: (e, st) => 'unknown',
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFF33404c)
        : const Color(0xFFcfd6dc);
    final isMobile = screenWidth < 1120;

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/additional-items',
      disableScroll: true,
      child: _selectedProjectKey == null
          ? Column(
              children: [
                // Top Header for project selection (always visible)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(Responsive.padding(screenWidth)),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: borderColor, width: 1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PRECISE WAY ENGINEERING',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                          letterSpacing: 1.5,
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Additional Items',
                              style: Theme.of(context).textTheme.displayLarge
                                  ?.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Refresh saved data',
                            onPressed: _refreshSavedData,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                      SizedBox(height: AppTheme.spacing12),
                      SizedBox(
                        width: 400,
                        child: ProjectSelector(
                          selectedProjectKey: _selectedProjectKey,
                          onProjectSelected: (projectKey) {
                            setState(() {
                              _selectedProjectKey = projectKey;

                              final projectsAsync = ref.read(
                                watchProjectsProvider,
                              );
                              projectsAsync.whenData((projects) {
                                final project = projects
                                    .cast<Project?>()
                                    .firstWhere(
                                      (p) => p?.projectKey == projectKey,
                                      orElse: () => null,
                                    );
                                if (project != null &&
                                    project.buildingLabels != null &&
                                    project.buildingLabels!.isNotEmpty) {
                                  _currentBuilding =
                                      project.buildingLabels!.first;
                                }
                              });

                              for (var i = 0; i < _unsavedRows.length; i++) {
                                _unsavedRows[i] = _unsavedRows[i].copyWith(
                                  projectKey: projectKey,
                                  buildingLabel: _currentBuilding,
                                );
                              }
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.folder_outlined,
                          size: 64,
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        SizedBox(height: AppTheme.spacing16),
                        Text(
                          'Select a saved project to begin',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : isMobile
          ? _buildMobileLayout(userId, isDark, borderColor, screenWidth)
          : _buildDesktopGridLayout(userId, isDark, borderColor, screenWidth),
    );
  }

  Widget _buildAdditionalItemsRateConfig() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              Icons.settings_outlined,
              color: AppColors.primaryBlue,
              size: 18,
            ),
            SizedBox(width: AppTheme.spacing8),
            Text(
              'Calculation Rates',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryBlue,
              ),
            ),
          ],
        ),
        SizedBox(height: AppTheme.spacing8),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            'Grouting, HD Bolts, Chemset rates configured per item',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  // Desktop Grid Layout: Header Card + Content on left, Live Summary (Sticky) on right
  Widget _buildDesktopGridLayout(
    String userId,
    bool isDark,
    Color borderColor,
    double screenWidth,
  ) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == _selectedProjectKey,
          orElse: () => null,
        );

        final buildingLabels = project?.buildingLabels ?? [];

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(screenWidth)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Header Card + Calculator + Saved Entries
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card (compact, doesn't take full width)
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacing16),
                      decoration: BoxDecoration(
                        border: Border.all(color: borderColor),
                        borderRadius: BorderRadius.circular(8),
                        color: isDark ? const Color(0xFF1a1f2e) : Colors.white,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PRECISE WAY ENGINEERING',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  letterSpacing: 1.5,
                                  fontSize: 11,
                                ),
                          ),
                          SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Additional Items',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayLarge
                                      ?.copyWith(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: 'Refresh saved data',
                                onPressed: _refreshSavedData,
                                icon: const Icon(Icons.refresh),
                              ),
                            ],
                          ),
                          SizedBox(height: 6),
                          Text(
                            'All amounts in AUD, excluding GST.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                          ),
                          SizedBox(height: AppTheme.spacing12),
                          // Project selector row
                          Row(
                            children: [
                              Flexible(
                                child: SizedBox(
                                  width: 400,
                                  child: ProjectSelector(
                                    selectedProjectKey: _selectedProjectKey,
                                    onProjectSelected: (projectKey) {
                                      setState(() {
                                        _selectedProjectKey = projectKey;

                                        final projectsAsync = ref.read(
                                          watchProjectsProvider,
                                        );
                                        projectsAsync.whenData((projects) {
                                          final project = projects
                                              .cast<Project?>()
                                              .firstWhere(
                                                (p) =>
                                                    p?.projectKey == projectKey,
                                                orElse: () => null,
                                              );
                                          if (project != null &&
                                              project.buildingLabels != null &&
                                              project
                                                  .buildingLabels!
                                                  .isNotEmpty) {
                                            _currentBuilding =
                                                project.buildingLabels!.first;
                                          }
                                        });

                                        for (
                                          var i = 0;
                                          i < _unsavedRows.length;
                                          i++
                                        ) {
                                          _unsavedRows[i] = _unsavedRows[i]
                                              .copyWith(
                                                projectKey: projectKey,
                                                buildingLabel: _currentBuilding,
                                              );
                                        }
                                      });
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              ElevatedButton.icon(
                                onPressed: () {
                                  context.go(
                                    '/extra-costs?projectKey=$_selectedProjectKey',
                                  );
                                },
                                icon: const Icon(
                                  Icons.attach_money_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Extra Costs',
                                  style: TextStyle(fontSize: 12),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: AppTheme.spacing12),
                          // Project Rate Configuration
                          _buildAdditionalItemsRateConfig(),
                        ],
                      ),
                    ),
                    SizedBox(height: AppTheme.spacing16),
                    // Calculator Widget
                    AdditionalItemCalculatorWidget(
                      projectKey: _selectedProjectKey!,
                      currentBuilding: _currentBuilding ?? '',
                      buildingLabels: buildingLabels,
                      unsavedRows: _unsavedRows,
                      onBuildingChanged: _setCurrentBuilding,
                      onMoveToNextBuilding: () =>
                          _moveToNextBuilding(buildingLabels),
                      onAddRow: _addRow,
                      onUpdateRow: _updateRow,
                      onDeleteRow: _deleteRow,
                      onSaveEntry: _saveEntry,
                    ),
                    SizedBox(height: AppTheme.spacing24),
                    // Saved Entries
                    SavedAdditionalItemEntriesCard(
                      projectKey: _selectedProjectKey!,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16), // Gap between columns
              // Right Column: Project Live Summary
              SizedBox(
                width: 320,
                child: ProjectLiveSummaryCard(
                  projectKey: _selectedProjectKey!,
                  unsavedSteelRows: const [],
                  unsavedPurlinRows: const [],
                  unsavedAdditionalItemRows: _unsavedRows,
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }

  // Mobile: Stacked layout
  Widget _buildMobileLayout(
    String userId,
    bool isDark,
    Color borderColor,
    double screenWidth,
  ) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == _selectedProjectKey,
          orElse: () => null,
        );

        final buildingLabels = project?.buildingLabels ?? [];

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(screenWidth)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Project-wide Live Summary (top)
              ProjectLiveSummaryCard(
                projectKey: _selectedProjectKey!,
                unsavedSteelRows: const [],
                unsavedPurlinRows: const [],
                unsavedAdditionalItemRows: _unsavedRows,
              ),
              SizedBox(height: AppTheme.spacing16),
              // Calculator
              AdditionalItemCalculatorWidget(
                projectKey: _selectedProjectKey!,
                currentBuilding: _currentBuilding ?? '',
                buildingLabels: buildingLabels,
                unsavedRows: _unsavedRows,
                onBuildingChanged: _setCurrentBuilding,
                onMoveToNextBuilding: () => _moveToNextBuilding(buildingLabels),
                onAddRow: _addRow,
                onUpdateRow: _updateRow,
                onDeleteRow: _deleteRow,
                onSaveEntry: _saveEntry,
              ),
              SizedBox(height: AppTheme.spacing24),
              // Saved Entries
              SavedAdditionalItemEntriesCard(projectKey: _selectedProjectKey!),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}
