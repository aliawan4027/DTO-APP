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
import '../../../core/providers/extra_cost_providers.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../data/models/activity_log.dart';
import '../../../data/models/project.dart';
import '../../../domain/extra_cost/extra_cost_row.dart';
import '../../../domain/extra_cost/extra_cost_catalog.dart';
import '../../dashboard/widgets/project_live_summary_card.dart';
import '../../steel/presentation/widgets/project_selector.dart';
import 'widgets/extra_cost_calculator_widget.dart';
import 'widgets/saved_extra_cost_entries_card.dart';

/// Extra Costs Calculator - main screen matching Steel Tonnage architecture
class ExtraCostsScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey;

  const ExtraCostsScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<ExtraCostsScreen> createState() => _ExtraCostsScreenState();
}

class _ExtraCostsScreenState extends ConsumerState<ExtraCostsScreen> {
  String? _selectedProjectKey;
  final List<ExtraCostRow> _unsavedRows = [];
  bool _initialProjectResolved = false;

  @override
  void initState() {
    super.initState();
    _selectedProjectKey = widget.initialProjectKey;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.initialProjectKey != null && !_initialProjectResolved) {
      _initialProjectResolved = true;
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
              _resetDraftRows(widget.initialProjectKey!);
            });
          }
        });
      });
    }
  }

  void _resetDraftRows(String projectKey) {
    _unsavedRows
      ..clear()
      ..addAll(_newDraftRows(projectKey));
  }

  void _refreshSavedData() {
    ref.invalidate(watchProjectsProvider);
    final projectKey = _selectedProjectKey;
    if (projectKey != null) ref.invalidate(extraCostRowsProvider(projectKey));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Extra cost data refreshed.')));
  }

  List<ExtraCostRow> _newDraftRows(String projectKey) {
    final draftEntryId = 'draft-${DateTime.now().microsecondsSinceEpoch}';
    return ExtraCostCatalogItem.items
        .map(
          (item) => ExtraCostRow.create(
            id: '$draftEntryId-${item.id}',
            projectKey: projectKey,
            entryId: draftEntryId,
            buildingLabel: null,
            inputs: {
              ExtraCostRow.catalogItemId: item.id,
              ExtraCostRow.category: item.category,
              ExtraCostRow.serial: item.serial.toString(),
              ExtraCostRow.itemName: item.name,
              ExtraCostRow.uom: item.uom,
              ExtraCostRow.quantity: '',
              ExtraCostRow.rate: item.rate.toString(),
              ExtraCostRow.markupMultiplier: ExtraCostCatalogItem
                  .markupMultiplier
                  .toString(),
            },
          ),
        )
        .toList();
  }

  void _updateRow(int index, Map<String, String> inputs) {
    setState(() {
      _unsavedRows[index] = _unsavedRows[index].copyWith(
        inputs: inputs,
        updatedAt: DateTime.now(),
      );
    });
  }

  void _addCustomItem(String category) {
    final serials = _unsavedRows
        .where((row) => row.inputs[ExtraCostRow.category] == category)
        .map((row) => int.tryParse(row.inputs[ExtraCostRow.serial] ?? '') ?? 0);
    final serial =
        serials.fold<int>(
          0,
          (largest, value) => value > largest ? value : largest,
        ) +
        1;
    final now = DateTime.now().microsecondsSinceEpoch;
    setState(() {
      _unsavedRows.add(
        ExtraCostRow.create(
          id: 'custom-$now',
          projectKey: _selectedProjectKey!,
          entryId: 'draft-$now',
          inputs: {
            ExtraCostRow.catalogItemId: 'custom-$now',
            ExtraCostRow.category: category,
            ExtraCostRow.serial: serial.toString(),
            ExtraCostRow.itemName: 'Custom item',
            ExtraCostRow.uom: 'Each',
            ExtraCostRow.quantity: '',
            ExtraCostRow.rate: '0',
            ExtraCostRow.markupMultiplier: ExtraCostCatalogItem.markupMultiplier
                .toString(),
          },
        ),
      );
    });
  }

  Widget _calculatorLink(String label, String route) => ElevatedButton.icon(
    onPressed: () => context.push('$route?projectKey=$_selectedProjectKey'),
    icon: const Icon(Icons.calculate_outlined, size: 15),
    label: Text(label, style: const TextStyle(fontSize: 11)),
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryBlue,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    ),
  );

  Widget _saveButton() => ElevatedButton.icon(
    onPressed: _saveEntry,
    icon: const Icon(Icons.save_outlined, size: 16),
    label: const Text('Save Entry', style: TextStyle(fontSize: 11)),
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryBlue,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    ),
  );

  Future<void> _saveEntry() async {
    final rowsToSave = _unsavedRows.where((row) {
      final quantity = double.tryParse(row.inputs[ExtraCostRow.quantity] ?? '');
      return quantity != null && quantity > 0;
    }).toList();
    if (_selectedProjectKey == null || rowsToSave.isEmpty) {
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
          .read(extraCostRowRepositoryProvider)
          .saveRows(
            projectKey: _selectedProjectKey!,
            entryId: DateTime.now().millisecondsSinceEpoch.toString(),
            rows: rowsToSave,
            userUid: ref.read(currentUserProvider).valueOrNull?.id ?? 'unknown',
          );
      ref.invalidate(extraCostRowsProvider(_selectedProjectKey!));

      // Log successful creation
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.extraCostCreated,
            description:
                'Created ${rowsToSave.length} extra cost row(s) in project ${projectName ?? _selectedProjectKey}',
            projectKey: _selectedProjectKey,
            projectName: projectName,
            status: 'Success',
          );

      setState(() {
        _resetDraftRows(_selectedProjectKey!);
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
            action: ActivityAction.extraCostCreated,
            description:
                'Failed to create extra cost rows in project ${projectName ?? _selectedProjectKey}: $e',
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

  Widget _buildExtraCostRateConfig() {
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
              'Cost Schedule',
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
            'Net Rate = Rate × 1.08. Enter quantities to include items in the project total.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
      ],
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
      currentRoute: '/extra-costs',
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
                              'Extra Costs',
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

                              for (var i = 0; i < _unsavedRows.length; i++) {
                                _unsavedRows[i] = _unsavedRows[i].copyWith(
                                  projectKey: projectKey,
                                  buildingLabel: null,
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

        _ensureDraftRows(project);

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
                                  'Extra Costs',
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 400,
                                child: ProjectSelector(
                                  selectedProjectKey: _selectedProjectKey,
                                  onProjectSelected: (projectKey) {
                                    setState(() {
                                      _selectedProjectKey = projectKey;
                                      _resetDraftRows(projectKey);
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _saveButton(),
                                  _calculatorLink('Steel Tonnage', '/steel'),
                                  _calculatorLink('Purlins', '/purlins'),
                                  _calculatorLink(
                                    'Additional Items',
                                    '/additional-items',
                                  ),
                                  _calculatorLink(
                                    'Project Cost Summary',
                                    '/project-cost-summary',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(height: AppTheme.spacing12),
                          // Cost Rate Configuration
                          _buildExtraCostRateConfig(),
                        ],
                      ),
                    ),
                    SizedBox(height: AppTheme.spacing16),
                    // Keep saved entries directly above the entry form.
                    SavedExtraCostEntriesCard(projectKey: _selectedProjectKey!),
                    SizedBox(height: AppTheme.spacing16),
                    // Calculator Widget
                    ExtraCostCalculatorWidget(
                      projectKey: _selectedProjectKey!,
                      unsavedRows: _unsavedRows,
                      onUpdateRow: _updateRow,
                      onAddItem: _addCustomItem,
                      onSaveEntry: _saveEntry,
                      showSaveButton: false,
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
                  unsavedExtraCostRows: _unsavedRows,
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

        _ensureDraftRows(project);

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(screenWidth)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Project-wide Live Summary (top)
              ProjectLiveSummaryCard(
                projectKey: _selectedProjectKey!,
                unsavedExtraCostRows: _unsavedRows,
              ),
              SizedBox(height: AppTheme.spacing16),
              // Keep saved entries directly above the entry form.
              SavedExtraCostEntriesCard(projectKey: _selectedProjectKey!),
              SizedBox(height: AppTheme.spacing16),
              // Calculator
              ExtraCostCalculatorWidget(
                projectKey: _selectedProjectKey!,
                unsavedRows: _unsavedRows,
                onUpdateRow: _updateRow,
                onAddItem: _addCustomItem,
                onSaveEntry: _saveEntry,
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }

  void _ensureDraftRows(Project? project) {
    final projectKey = project?.projectKey;
    if (projectKey == null || _unsavedRows.isNotEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _selectedProjectKey != projectKey ||
          _unsavedRows.isNotEmpty) {
        return;
      }
      setState(() {
        _resetDraftRows(projectKey);
      });
    });
  }
}
