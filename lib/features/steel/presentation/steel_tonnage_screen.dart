import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/calculator_reference_layout.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../data/models/project.dart';
import '../../../domain/steel/steel_row.dart';
import '../../dashboard/widgets/project_live_summary_card.dart';
import 'widgets/project_selector.dart';
import 'widgets/project_rate_config.dart';
import 'widgets/steel_calculator_widget.dart';
import 'widgets/cost_matrix_variables_panel.dart';
import 'widgets/saved_entries_card.dart';

/// Steel Tonnage Calculator - main screen with HTML-inspired styling
class SteelTonnageScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey; // Accept project key from route

  const SteelTonnageScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<SteelTonnageScreen> createState() => _SteelTonnageScreenState();
}

class _SteelTonnageScreenState extends ConsumerState<SteelTonnageScreen> {
  String? _selectedProjectKey;
  final List<SteelRow> _unsavedRows = [];
  String? _currentBuilding; // Track current building label

  @override
  void initState() {
    super.initState();
    _addBlankRow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Auto-select project if initialProjectKey is provided
    if (widget.initialProjectKey != null && _selectedProjectKey == null) {
      // Wait for projects to load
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

              // Initialize building from project
              if (project.buildingLabels != null &&
                  project.buildingLabels!.isNotEmpty) {
                _currentBuilding = project.buildingLabels!.first;
              }

              // Update all unsaved rows with project key and building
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

  void _addBlankRow() {
    final newRow = SteelRow(
      id: 'unsaved_${DateTime.now().millisecondsSinceEpoch}',
      entryId: 'unsaved',
      projectKey: _selectedProjectKey ?? '',
      orderIndex: _unsavedRows.length,
      buildingLabel: _currentBuilding, // Assign current building
      inputs: {},
      updatedAt: DateTime.now(),
      updatedBy: 'current',
    );
    setState(() {
      _unsavedRows.add(newRow);
    });
  }

  void _updateRow(int index, SteelRow updatedRow) {
    setState(() {
      _unsavedRows[index] = updatedRow;
    });
  }

  void _deleteRow(int index) {
    setState(() {
      _unsavedRows.removeAt(index);

      // Reindex remaining rows
      for (var i = 0; i < _unsavedRows.length; i++) {
        _unsavedRows[i] = _unsavedRows[i].copyWith(orderIndex: i);
      }
    });
  }

  void _clearUnsavedRows() {
    setState(() {
      _unsavedRows.clear();
      _addBlankRow();
    });
  }

  /// Down arrow — copy last row's inputs to a new row
  void _copyRowDown(int fromIndex) {
    if (fromIndex < 0 || fromIndex >= _unsavedRows.length) return;
    final source = _unsavedRows[fromIndex];
    final newRow = SteelRow(
      id: 'unsaved_${DateTime.now().millisecondsSinceEpoch}',
      entryId: 'unsaved',
      projectKey: _selectedProjectKey ?? '',
      orderIndex: _unsavedRows.length,
      buildingLabel: _currentBuilding,
      inputs: Map<String, String>.from(source.inputs),
      updatedAt: DateTime.now(),
      updatedBy: 'current',
    );
    setState(() {
      _unsavedRows.add(newRow);
    });
  }

  /// Up arrow — cycle through building labels for specific row (wraps around)
  void _cycleBuildingUp(List<String> buildingLabels, int rowIndex) {
    if (buildingLabels.isEmpty || rowIndex >= _unsavedRows.length) return;

    final currentRowBuilding =
        _unsavedRows[rowIndex].buildingLabel ?? buildingLabels.first;
    final currentIndex = buildingLabels.indexOf(currentRowBuilding);
    final nextIndex =
        (currentIndex + 1) % buildingLabels.length; // wraps A→B→C→A

    setState(() {
      // Only update this specific row's building
      _unsavedRows[rowIndex] = _unsavedRows[rowIndex].copyWith(
        buildingLabel: buildingLabels[nextIndex],
      );
    });
  }

  /// Enter key — trigger save (same as pressing Save Entry button)
  void _saveAllRows(BuildContext context) {
    // Delegate to the calculator widget's save logic via a GlobalKey
    // We just trigger a UI notification here — actual save is in the widget
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Use the Save Entry button to save rows.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _refreshData() {
    // Invalidate providers to force re-fetch from Firebase
    ref.invalidate(watchProjectsProvider);
    ref.invalidate(steelEntriesProvider(_selectedProjectKey!));
    ref.invalidate(steelRowsProvider(_selectedProjectKey!));
    ref.invalidate(steelSectionsProvider);
    ref.invalidate(steelRatesProvider(_selectedProjectKey!));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data refreshed from server'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 2),
      ),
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

    // HTML-inspired styling
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFF33404c)
        : const Color(0xFFcfd6dc);
    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/steel',
      disableScroll: true,
      onRefresh: _selectedProjectKey != null ? _refreshData : null,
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
                        'STRUCTURAL STEEL TENDER CALCULATOR',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                          letterSpacing: 1.5,
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Steel Tonnage Calculator',
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      SizedBox(height: AppTheme.spacing12),
                      SizedBox(
                        width: 400,
                        child: ProjectSelector(
                          selectedProjectKey: _selectedProjectKey,
                          onProjectSelected: _selectProject,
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
          : _buildCalculatorWorkspace(userId),
    );
  }

  void _selectProject(String projectKey) {
    final projectsAsync = ref.read(watchProjectsProvider);
    final projects = projectsAsync.valueOrNull ?? const <Project>[];
    final project = projects.cast<Project?>().firstWhere(
      (candidate) => candidate?.projectKey == projectKey,
      orElse: () => null,
    );
    setState(() {
      _selectedProjectKey = projectKey;
      if (project?.buildingLabels?.isNotEmpty ?? false) {
        _currentBuilding = project!.buildingLabels!.first;
      }
      for (var i = 0; i < _unsavedRows.length; i++) {
        _unsavedRows[i] = _unsavedRows[i].copyWith(
          projectKey: projectKey,
          buildingLabel: _currentBuilding,
        );
      }
    });
  }

  Widget _buildCalculatorWorkspace(String userId) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == _selectedProjectKey,
          orElse: () => null,
        );

        final buildingLabels = project?.buildingLabels ?? [];
        final projectKey = _selectedProjectKey!;

        return CalculatorReferenceLayout(
          quoteNumber: project?.id ?? projectKey,
          projectPicker: ProjectSelector(
            key: ValueKey('steel_project_$projectKey'),
            selectedProjectKey: projectKey,
            onProjectSelected: _selectProject,
            includeDisplayId: false,
            showFieldLabel: false,
          ),
          headerActions: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.go('/purlins?projectKey=$projectKey'),
                icon: const Icon(Icons.calculate_outlined, size: 16),
                label: const Text('Calculate Purlins'),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    context.go('/additional-items?projectKey=$projectKey'),
                icon: const Icon(Icons.view_list_outlined, size: 16),
                label: const Text('Calculate Additional Items'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go(
                  Uri(
                    path: '/extra-costs',
                    queryParameters: {'projectKey': projectKey},
                  ).toString(),
                ),
                icon: const Icon(Icons.attach_money, size: 16),
                label: const Text('Extra Costs'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go(
                  Uri(
                    path: '/project-cost-summary',
                    queryParameters: {'projectKey': projectKey},
                  ).toString(),
                ),
                icon: const Icon(Icons.summarize_outlined, size: 16),
                label: const Text('Project Cost Summary'),
              ),
            ],
          ),
          editor: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SteelCalculatorWidget(
                projectKey: projectKey,
                userId: userId,
                unsavedRows: _unsavedRows,
                onAddRow: _addBlankRow,
                onUpdateRow: _updateRow,
                onDeleteRow: _deleteRow,
                onCopyRowDown: _copyRowDown,
                onCycleBuildingUp: (rowIndex) =>
                    _cycleBuildingUp(buildingLabels, rowIndex),
                onSaveAllRows: () => _saveAllRows(context),
                onSaveSuccess: _clearUnsavedRows,
                onBuildingChanged: _setCurrentBuilding,
                onMoveToNextBuilding: () => _moveToNextBuilding(buildingLabels),
                currentBuilding: _currentBuilding,
                compactLayout: true,
              ),
            ],
          ),
          memberSchedule: SavedEntriesCard(projectKey: projectKey),
          itemVariables: CostMatrixVariablesPanel(
            projectKey: projectKey,
            unsavedSteelRows: _unsavedRows,
          ),
          projectVariables: ProjectRateConfig(projectKey: projectKey),
          liveSummary: ProjectLiveSummaryCard(
            projectKey: projectKey,
            unsavedSteelRows: _unsavedRows,
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}
