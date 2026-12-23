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
import '../../../core/providers/repositories_provider.dart';
import '../../../core/providers/purlin_providers.dart';
import '../../../data/models/project.dart';
import '../../../domain/purlin/purlin_row.dart';
import '../../dashboard/widgets/project_live_summary_card.dart';
import '../../steel/presentation/widgets/project_selector.dart';
import 'widgets/purlin_calculator_widget.dart';
import 'widgets/saved_purlin_entries_card.dart';

/// Purlins Calculator - main screen matching Steel Tonnage architecture
class PurlinsScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey;

  const PurlinsScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<PurlinsScreen> createState() => _PurlinsScreenState();
}

class _PurlinsScreenState extends ConsumerState<PurlinsScreen> {
  String? _selectedProjectKey;
  final List<PurlinRow> _unsavedRows = [];
  String? _currentBuilding; // Track current building label
  double _installRate = 10.0; // Default install rate
  bool _isEditingInstallRate = false; // Track edit mode
  late TextEditingController _installRateController;

  @override
  void initState() {
    super.initState();
    _installRateController = TextEditingController(
      text: _installRate.toStringAsFixed(2),
    );
    _addBlankRow();
  }

  @override
  void dispose() {
    _installRateController.dispose();
    super.dispose();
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
              _installRate = project.purlinInstallRate ?? 10;
              _installRateController.text = _installRate.toStringAsFixed(2);

              // Initialize building from project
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

  void _addBlankRow() {
    final newRow = PurlinRow(
      id: 'unsaved_${DateTime.now().millisecondsSinceEpoch}',
      entryId: 'unsaved',
      projectKey: _selectedProjectKey ?? '',
      inputs: {},
      calculatedSnapshot: {},
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      createdBy: 'current',
      updatedBy: 'current',
      buildingLabel: _currentBuilding, // Assign current building
    );
    setState(() {
      _unsavedRows.add(newRow);
    });
  }

  void _updateRow(int index, PurlinRow updatedRow) {
    setState(() {
      _unsavedRows[index] = updatedRow;
    });
  }

  void _deleteRow(int index) {
    setState(() {
      _unsavedRows.removeAt(index);
    });
  }

  void _clearUnsavedRows() {
    setState(() {
      _unsavedRows.clear();
      _addBlankRow();
    });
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
    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/purlins',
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
                      Text(
                        'Purlins',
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
    final projects =
        ref.read(watchProjectsProvider).valueOrNull ?? const <Project>[];
    final project = projects.cast<Project?>().firstWhere(
      (candidate) => candidate?.projectKey == projectKey,
      orElse: () => null,
    );
    setState(() {
      _selectedProjectKey = projectKey;
      _installRate = project?.purlinInstallRate ?? 10;
      _installRateController.text = _installRate.toStringAsFixed(2);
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

  void _refreshSavedData() {
    ref.invalidate(watchProjectsProvider);
    ref.invalidate(purlinSectionsProvider);
    final projectKey = _selectedProjectKey;
    if (projectKey != null) ref.invalidate(purlinRowsProvider(projectKey));
  }

  Widget _buildCalculatorWorkspace(String userId) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (candidate) => candidate?.projectKey == _selectedProjectKey,
          orElse: () => null,
        );
        final projectKey = _selectedProjectKey!;
        final buildingLabels = project?.buildingLabels ?? [];

        return CalculatorReferenceLayout(
          quoteNumber: project?.id ?? projectKey,
          projectPicker: ProjectSelector(
            key: ValueKey('purlin_project_$projectKey'),
            selectedProjectKey: projectKey,
            onProjectSelected: _selectProject,
            includeDisplayId: false,
            showFieldLabel: false,
          ),
          headerActions: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              IconButton.filledTonal(
                tooltip: 'Refresh saved purlin data',
                onPressed: _refreshSavedData,
                icon: const Icon(Icons.refresh),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/steel?projectKey=$projectKey'),
                icon: const Icon(Icons.calculate_outlined, size: 16),
                label: const Text('Calculate Steel Tonnage'),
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
              PurlinCalculatorWidget(
                projectKey: projectKey,
                userId: userId,
                unsavedRows: _unsavedRows,
                onAddRow: _addBlankRow,
                onUpdateRow: _updateRow,
                onDeleteRow: _deleteRow,
                onSaveSuccess: _clearUnsavedRows,
                onBuildingChanged: _setCurrentBuilding,
                onMoveToNextBuilding: () => _moveToNextBuilding(buildingLabels),
                currentBuilding: _currentBuilding,
                installRate: _installRate,
                compactLayout: true,
              ),
            ],
          ),
          memberSchedule: SavedPurlinEntriesCard(
            projectKey: projectKey,
            installRate: _installRate,
          ),
          itemVariables: _buildInstallRateCardInline(),
          projectVariables: _buildProjectVariablesPanel(
            project,
            buildingLabels,
          ),
          liveSummary: ProjectLiveSummaryCard(
            projectKey: projectKey,
            unsavedPurlinRows: _unsavedRows,
            purlinInstallRate: _installRate,
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('Error: $error')),
    );
  }

  Widget _buildProjectVariablesPanel(
    Project? project,
    List<String> buildingLabels,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildProjectVariable('Purlin allowance factor', '1.10'),
        _buildProjectVariable(
          'Current building',
          _currentBuilding ??
              (buildingLabels.isEmpty ? '—' : buildingLabels.first),
        ),
        _buildProjectVariable(
          'Buildings in project',
          buildingLabels.length.toString(),
        ),
        if (project?.name.isNotEmpty ?? false)
          _buildProjectVariable('Project', project!.name),
        const SizedBox(height: 6),
        Text(
          'The allowance factor is applied to calculated quantities.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildProjectVariable(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 10.5),
          ),
          const SizedBox(height: 3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF1A2332)
                  : Colors.white,
              border: Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstallRateCardInline() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.build_outlined, color: AppColors.primaryBlue, size: 18),
            SizedBox(width: AppTheme.spacing8),
            Text(
              'Install Rate',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryBlue,
              ),
            ),
          ],
        ),
        SizedBox(height: AppTheme.spacing4),
        Text(
          'per Linear Meter',
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        SizedBox(height: AppTheme.spacing12),

        // Current Value Display
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Text(
                'Current: ',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              Text(
                '\$${_installRate.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
        ),

        if (_isEditingInstallRate) ...[
          SizedBox(height: AppTheme.spacing12),
          // Edit Input Field
          Row(
            children: [
              Text(
                '\$',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: _installRateController,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    hintText: 'Enter rate',
                  ),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  autofocus: true,
                ),
              ),
            ],
          ),
        ],

        SizedBox(height: AppTheme.spacing12),

        // Action Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_isEditingInstallRate) ...[
              // Cancel button
              TextButton(
                onPressed: () {
                  setState(() {
                    _isEditingInstallRate = false;
                    _installRateController.text = _installRate.toStringAsFixed(
                      2,
                    );
                  });
                },
                child: const Text('Cancel'),
              ),
              SizedBox(width: 8),
              // Save button
              ElevatedButton.icon(
                onPressed: () async {
                  final newRate = double.tryParse(_installRateController.text);
                  if (newRate != null && newRate >= 0) {
                    final projects = ref
                        .read(watchProjectsProvider)
                        .valueOrNull;
                    final project = projects?.cast<Project?>().firstWhere(
                      (p) => p?.projectKey == _selectedProjectKey,
                      orElse: () => null,
                    );
                    final user = ref.read(currentUserProvider).value;
                    if (project == null || user == null) return;
                    try {
                      await ref
                          .read(projectRepositoryProvider)
                          .updateProjectWithVersion(
                            before: project,
                            after: project.copyWith(purlinInstallRate: newRate),
                            userUid: user.id,
                          );
                    } catch (error) {
                      if (mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not save install rate: $error',
                            ),
                          ),
                        );
                      return;
                    }
                    if (!mounted) return;
                    setState(() {
                      _installRate = newRate;
                      _isEditingInstallRate = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Install Rate updated to \$${newRate.toStringAsFixed(2)}',
                        ),
                        backgroundColor: AppColors.success,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Please enter a valid rate'),
                        backgroundColor: AppColors.warning,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.save, size: 16),
                label: const Text('Save'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
            ] else ...[
              // Edit button
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _isEditingInstallRate = true;
                  });
                },
                icon: const Icon(Icons.edit, size: 16),
                label: const Text('Edit'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
