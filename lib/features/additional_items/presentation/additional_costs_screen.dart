import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/providers/additional_item_providers.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../data/models/activity_log.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../data/models/project.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../steel/presentation/widgets/project_selector.dart';
import '../../../domain/additional_item/cost_category.dart';
import '../../../domain/additional_item/cost_item.dart';
import '../../../domain/additional_item/additional_item_row.dart';
import 'widgets/cost_category_card.dart';

/// New Additional Costs Screen with 5 Cost Category Cards
class AdditionalCostsScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey;

  const AdditionalCostsScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<AdditionalCostsScreen> createState() =>
      _AdditionalCostsScreenState();
}

class _AdditionalCostsScreenState extends ConsumerState<AdditionalCostsScreen> {
  String? _selectedProjectKey;
  late List<CostCategory> _categories;
  List<AdditionalItemRow> _unsavedRows = [];
  bool _hasLocalEdits = false;
  bool _isEditingRates = false;
  bool _isSavingRates = false;
  Map<String, double> _rateEditSnapshot = const {};
  String? _hydratedProjectKey;
  String? _hydratedRowsSignature;

  @override
  void initState() {
    super.initState();
    _selectedProjectKey = widget.initialProjectKey;
    _initializeCategories();
  }

  void _initializeCategories() {
    _categories = List.generate(5, (index) {
      final categoryNumber = index + 1;
      final categoryNames = [
        'INDIRECT COSTS',
        'HOT ROLLED STEEL SUPPLY',
        'ADDITIONAL SCOPE ITEMS',
        'SITE INSTALLATION',
        'COLD ROLLED STEEL SUPPLY',
      ];

      return CostCategory(
        id: 'cat_$categoryNumber',
        categoryNumber: categoryNumber,
        categoryName: categoryNames[index],
        categoryColor: _getCategoryColorHex(categoryNumber),
        items: CostCategory.getDefaultItems(categoryNumber),
        margin: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    });
  }

  String _getCategoryColorHex(int categoryNumber) {
    switch (categoryNumber) {
      case 1:
        return '#EF4444'; // Red
      case 2:
        return '#3B82F6'; // Blue
      case 3:
        return '#F97316'; // Orange
      case 4:
        return '#22C55E'; // Green
      case 5:
        return '#A855F7'; // Purple
      default:
        return '#1e3a8a';
    }
  }

  void _updateCategory(CostCategory updatedCategory) {
    setState(() {
      final index = _categories.indexWhere((c) => c.id == updatedCategory.id);
      if (index >= 0) {
        _categories[index] = updatedCategory;
      }
    });
    // Update unsaved rows for Live Summary
    _updateUnsavedRows();
  }

  Map<String, double> _currentRateOverrides() => {
    for (final category in _categories)
      for (final item in category.items) item.id: item.rate,
  };

  Future<void> _saveProjectRates() async {
    final projectKey = _selectedProjectKey;
    if (projectKey == null || _isSavingRates) return;

    setState(() => _isSavingRates = true);
    try {
      final projects = await ref.read(watchProjectsProvider.future);
      final project = projects.cast<Project?>().firstWhere(
        (candidate) => candidate?.projectKey == projectKey,
        orElse: () => null,
      );
      if (project == null) throw Exception('Selected project was not found.');

      final changedRates = Map<String, double>.fromEntries(
        _currentRateOverrides().entries.where(
          (entry) => _rateEditSnapshot[entry.key] != entry.value,
        ),
      );
      final updatedProject = project.copyWith(
        additionalItemRateOverrides: {
          ...?project.additionalItemRateOverrides,
          ...changedRates,
        },
        updatedAt: DateTime.now(),
      );
      final userUid =
          ref.read(effectiveCurrentUserProvider).asData?.value?.id ?? 'current';
      await ref
          .read(projectRepositoryProvider)
          .updateProjectWithVersion(
            before: project,
            after: updatedProject,
            userUid: userUid,
          );

      if (!mounted) return;
      setState(() {
        _isEditingRates = false;
        _isSavingRates = false;
        _rateEditSnapshot = const {};
        if (!_hasLocalEdits) _unsavedRows.clear();
        _hydratedProjectKey = projectKey;
        _hydratedRowsSignature = null;
      });
      ref.invalidate(watchProjectsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Rates saved for this project and shared with its users.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSavingRates = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save project rates: $error'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _startRateEditing() {
    setState(() {
      _rateEditSnapshot = _currentRateOverrides();
      _isEditingRates = true;
    });
  }

  void _cancelRateEditing() {
    setState(() {
      _categories = _categories.map((category) {
        return category.copyWith(
          items: category.items.map((item) {
            final originalRate = _rateEditSnapshot[item.id];
            return originalRate == null
                ? item
                : item.copyWith(rate: originalRate);
          }).toList(),
        );
      }).toList();
      _isEditingRates = false;
      _rateEditSnapshot = const {};
    });
    if (_hasLocalEdits) {
      _updateUnsavedRows();
    } else {
      setState(() => _unsavedRows.clear());
    }
  }

  Future<void> _refreshSavedData() async {
    if (_hasLocalEdits || _isEditingRates) {
      final discardEdits = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reload saved additional items?'),
          content: const Text(
            'This will discard the unsaved changes on this page.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reload'),
            ),
          ],
        ),
      );
      if (discardEdits != true || !mounted) return;
    }

    final projectKey = _selectedProjectKey;
    setState(() {
      _initializeCategories();
      _unsavedRows.clear();
      _hasLocalEdits = false;
      _isEditingRates = false;
      _rateEditSnapshot = const {};
      _hydratedProjectKey = null;
      _hydratedRowsSignature = null;
    });
    ref.invalidate(watchProjectsProvider);
    if (projectKey != null) {
      ref.invalidate(additionalItemRowsProvider(projectKey));
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Additional item data refreshed.')),
    );
  }

  void _deleteItem(dynamic item) {
    // Handle item deletion if needed
  }

  double _getGrandTotal() {
    return _categories.fold(0, (sum, category) => sum + category.subtotal);
  }

  /// Convert categories to AdditionalItemRow format for Firebase
  List<AdditionalItemRow> _categoriesToRows({String? entryId}) {
    final batchEntryId =
        entryId ?? DateTime.now().millisecondsSinceEpoch.toString();
    List<AdditionalItemRow> rows = [];
    for (final category in _categories) {
      for (final item in category.items) {
        if (item.quantity > 0 || item.cost > 0) {
          rows.add(
            AdditionalItemRow(
              id: item.id,
              projectKey: _selectedProjectKey!,
              entryId: batchEntryId,
              buildingLabel: null,
              inputs: {
                'code': item.code,
                'name': item.name,
                'rate': item.rate.toString(),
                'quantity': item.quantity.toString(),
                'cost': item.cost.toString(),
                'categoryNumber': category.categoryNumber.toString(),
                'isUserDefined': item.isUserDefined.toString(),
              },
              createdAt: item.createdAt,
              updatedAt: DateTime.now(),
            ),
          );
        }
      }
    }
    return rows;
  }

  /// Save all entries to Firebase
  Future<void> _saveAllEntries() async {
    print('[AdditionalCosts] Save button clicked');

    final projectKey = _selectedProjectKey;
    if (projectKey == null) {
      print('[AdditionalCosts] Error: No project selected');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a project first'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final entryId = DateTime.now().millisecondsSinceEpoch.toString();
    final rows = _categoriesToRows(entryId: entryId);
    print('[AdditionalCosts] Rows to save: ${rows.length}');

    try {
      print('[AdditionalCosts] Starting save to Firebase...');
      print('[AdditionalCosts] Entry ID: $entryId');

      final repository = ref.read(additionalItemRowRepositoryProvider);
      final savedRows = await ref.read(
        additionalItemRowsProvider(projectKey).future,
      );

      // Save the active rows and remove previously saved catalog rows whose
      // quantities were cleared. Other Additional Items rows do not have a
      // categoryNumber and stay untouched.
      if (rows.isNotEmpty) {
        await repository.saveRows(
          projectKey: projectKey,
          entryId: entryId,
          rows: rows,
          userUid: 'current',
        );
      }
      final activeRowIds = rows.map((row) => row.id).toSet();
      for (final savedRow in savedRows) {
        final categoryNumber = int.tryParse(
          savedRow.inputs['categoryNumber'] ?? '',
        );
        if (categoryNumber != null &&
            categoryNumber >= 1 &&
            categoryNumber <= 5 &&
            !activeRowIds.contains(savedRow.id)) {
          await repository.deleteRow(
            projectKey: projectKey,
            entryId: savedRow.entryId,
            rowId: savedRow.id,
            userUid: 'current',
          );
        }
      }

      print('[AdditionalCosts] Successfully saved to Firebase');

      // Get project name
      String? projectName = 'Unknown';
      try {
        final projectsAsync = ref.read(watchProjectsProvider);
        final projects = await projectsAsync.when(
          data: (data) => Future.value(data),
          error: (e, st) => Future.value([]),
          loading: () => Future.value([]),
        );

        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == projectKey,
          orElse: () => null,
        );
        projectName = project?.name ?? 'Unknown';
      } catch (e) {
        print('[AdditionalCosts] Error getting project name: $e');
      }

      // Log successful save
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.additionalItemCreated,
            description:
                'Saved ${rows.length} additional cost item(s) in project $projectName',
            projectKey: projectKey,
            projectName: projectName,
            status: 'Success',
          );

      // Clear unsaved rows and invalidate provider to refresh
      if (mounted && _selectedProjectKey == projectKey) {
        setState(() {
          _unsavedRows.clear();
          _hasLocalEdits = false;
          _hydratedProjectKey = null;
          _hydratedRowsSignature = null;
        });
      }
      ref.invalidate(additionalItemRowsProvider(projectKey));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Successfully saved ${rows.length} item(s)'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      print('[AdditionalCosts] Save completed successfully');
    } catch (e, st) {
      print('[AdditionalCosts] Error saving: $e');
      print('[AdditionalCosts] Stack trace: $st');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.danger,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Update unsaved rows from categories (for Live Summary)
  void _updateUnsavedRows() {
    final rows = _categoriesToRows();
    print('[AdditionalCosts] Update unsaved rows: ${rows.length} items');
    for (final row in rows) {
      print(
        '[AdditionalCosts]   - ${row.inputs['name']}: qty=${row.inputs['quantity']}, rate=${row.inputs['rate']}, cost=${row.inputs['cost']}',
      );
    }
    setState(() {
      _unsavedRows = rows;
    });
  }

  String _rowsSignature(List<AdditionalItemRow> rows) {
    final sortedRows = [...rows]..sort((a, b) => a.id.compareTo(b.id));
    return sortedRows
        .map(
          (row) =>
              '${row.id}:${row.updatedAt.millisecondsSinceEpoch}:${row.inputs}',
        )
        .join('|');
  }

  void _scheduleSavedRowsHydration(
    String projectKey,
    List<AdditionalItemRow> rows,
    Map<String, double> projectRateOverrides,
  ) {
    final signature =
        '${_rowsSignature(rows)}#${_rateOverridesSignature(projectRateOverrides)}';
    if (_hasLocalEdits ||
        _isEditingRates ||
        (_hydratedProjectKey == projectKey &&
            _hydratedRowsSignature == signature)) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _selectedProjectKey != projectKey ||
          _hasLocalEdits ||
          _isEditingRates) {
        return;
      }
      if (_hydratedProjectKey == projectKey &&
          _hydratedRowsSignature == signature) {
        return;
      }
      setState(() {
        _categories = _categoriesWithSavedRows(
          rows,
          projectRateOverrides: projectRateOverrides,
        );
        _hydratedProjectKey = projectKey;
        _hydratedRowsSignature = signature;
      });
    });
  }

  String _rateOverridesSignature(Map<String, double> overrides) {
    final entries = overrides.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries.map((entry) => '${entry.key}:${entry.value}').join('|');
  }

  List<CostCategory> _categoriesWithSavedRows(
    List<AdditionalItemRow> rows, {
    Map<String, double> projectRateOverrides = const {},
  }) {
    final rowsById = <String, AdditionalItemRow>{};
    final rowsByCode = <String, AdditionalItemRow>{};
    for (final row in rows) {
      final categoryNumber = int.tryParse(row.inputs['categoryNumber'] ?? '');
      if (categoryNumber == null || categoryNumber < 1 || categoryNumber > 5) {
        continue;
      }
      rowsById[row.id] = row;
      final code = row.inputs['code'];
      if (code != null && code.isNotEmpty) {
        rowsByCode['$categoryNumber:$code'] = row;
      }
    }

    return _categories.map((category) {
      final defaultItems = CostCategory.getDefaultItems(
        category.categoryNumber,
      );
      final usedRowIds = <String>{};
      final items = defaultItems.map((item) {
        final saved =
            rowsById[item.id] ??
            rowsByCode['${category.categoryNumber}:${item.code}'];
        final projectRate = projectRateOverrides[item.id];
        if (saved == null) {
          return projectRate == null ? item : item.copyWith(rate: projectRate);
        }
        usedRowIds.add(saved.id);
        return item.copyWith(
          name: saved.inputs['name'] ?? item.name,
          rate:
              projectRate ??
              double.tryParse(saved.inputs['rate'] ?? '') ??
              item.rate,
          quantity:
              double.tryParse(saved.inputs['quantity'] ?? '') ?? item.quantity,
          updatedAt: saved.updatedAt,
        );
      }).toList();

      for (final row in rows) {
        final categoryNumber = int.tryParse(row.inputs['categoryNumber'] ?? '');
        if (categoryNumber != category.categoryNumber ||
            usedRowIds.contains(row.id) ||
            row.inputs['code'] == null ||
            row.inputs['name'] == null) {
          continue;
        }
        final isDefaultCode = defaultItems.any(
          (item) => item.code == row.inputs['code'],
        );
        if (isDefaultCode) continue;
        items.add(
          CostItem(
            id: row.id,
            code: row.inputs['code']!,
            name: row.inputs['name']!,
            rate:
                projectRateOverrides[row.id] ??
                double.tryParse(row.inputs['rate'] ?? '') ??
                0,
            quantity: double.tryParse(row.inputs['quantity'] ?? '') ?? 0,
            isUserDefined: true,
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
        );
      }

      return category.copyWith(items: items);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selectedProjectKey = _selectedProjectKey;
    final projectsAsync = ref.watch(watchProjectsProvider);
    final projects = projectsAsync.asData?.value ?? const <Project>[];
    final selectedProject = projects.cast<Project?>().firstWhere(
      (project) => project?.projectKey == selectedProjectKey,
      orElse: () => null,
    );
    final projectRateOverrides =
        selectedProject?.additionalItemRateOverrides ??
        const <String, double>{};
    if (selectedProjectKey != null) {
      final savedRowsAsync = ref.watch(
        additionalItemRowsProvider(selectedProjectKey),
      );
      final savedRows = savedRowsAsync.asData?.value;
      if (savedRows != null) {
        _scheduleSavedRowsHydration(
          selectedProjectKey,
          savedRows,
          projectRateOverrides,
        );
      }
    }
    final screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFF33404c)
        : const Color(0xFFcfd6dc);
    final isMobile = screenWidth < 1120;

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/additional-costs',
      disableScroll: true,
      child: _selectedProjectKey == null
          ? Column(
              children: [
                // Top Header for project selection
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
                          color: Theme.of(context).colorScheme.onSurface,
                          letterSpacing: 1.5,
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Additional Costs - Enter Details',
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
                              _initializeCategories();
                              _unsavedRows.clear();
                              _hasLocalEdits = false;
                              _isEditingRates = false;
                              _rateEditSnapshot = const {};
                              _hydratedProjectKey = null;
                              _hydratedRowsSignature = null;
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
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        SizedBox(height: AppTheme.spacing16),
                        Text(
                          'Select a project to begin',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : isMobile
          ? _buildMobileLayout(screenWidth, isDark, borderColor)
          : _buildDesktopLayout(screenWidth, isDark, borderColor),
    );
  }

  Widget _buildDesktopLayout(
    double screenWidth,
    bool isDark,
    Color borderColor,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(Responsive.padding(screenWidth)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeaderCard(screenWidth, isDark, borderColor),
          SizedBox(height: AppTheme.spacing16),
          _buildCategoriesGrid(),
          SizedBox(height: AppTheme.spacing16),
          _buildGrandTotalSection(),
          SizedBox(height: AppTheme.spacing24),
        ],
      ),
    );
  }

  Widget _buildCategoriesGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the category tables close to the reference proportions on very
        // wide displays instead of stretching each card across oversized cells.
        final gridWidth = constraints.maxWidth;
        final columns = gridWidth >= 1200
            ? 3
            : gridWidth >= 720
            ? 2
            : 1;
        const spacing = 8.0;
        final categoriesByNumber = {
          for (final category in _categories) category.categoryNumber: category,
        };
        const compactTable = true;
        const mobileOrder = [1, 4, 5, 3, 2];

        Widget categoryCard(int categoryNumber, double width) {
          final category = categoriesByNumber[categoryNumber];
          if (category == null) return SizedBox(width: width);
          return SizedBox(
            width: width,
            child: CostCategoryCard(
              key: ValueKey('additional-category-$categoryNumber'),
              category: category,
              allowRateEditing: _isEditingRates,
              compactTable: compactTable,
              onCategoryUpdated: _updateCategory,
              onLocalContentChanged: () {
                setState(() => _hasLocalEdits = true);
              },
              onItemDeleted: _deleteItem,
            ),
          );
        }

        Widget categoryRow(
          List<int?> categoryNumbers, {
          required List<double> weights,
        }) {
          final availableWidth =
              gridWidth - spacing * (categoryNumbers.length - 1);
          final totalWeight = weights.reduce((total, weight) => total + weight);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < categoryNumbers.length; index++) ...[
                if (index > 0) const SizedBox(width: spacing),
                SizedBox(
                  width: availableWidth * weights[index] / totalWeight,
                  child: categoryNumbers[index] == null
                      ? const SizedBox.shrink()
                      : categoryCard(
                          categoryNumbers[index]!,
                          availableWidth * weights[index] / totalWeight,
                        ),
                ),
              ],
            ],
          );
        }

        final grid = columns == 3
            ? Column(
                children: [
                  categoryRow(const [1, 4, 5], weights: const [1.5, 1.2, 1.3]),
                  const SizedBox(height: spacing),
                  categoryRow(const [3, 2], weights: const [1, 2]),
                ],
              )
            : columns == 2
            ? Column(
                children: [
                  categoryRow(const [1, 4], weights: const [1, 1]),
                  const SizedBox(height: spacing),
                  categoryRow(const [5, 3], weights: const [1, 1]),
                  const SizedBox(height: spacing),
                  categoryRow(const [2], weights: const [1]),
                ],
              )
            : Column(
                children: [
                  for (var index = 0; index < mobileOrder.length; index++) ...[
                    if (index > 0) const SizedBox(height: spacing),
                    categoryCard(mobileOrder[index], gridWidth),
                  ],
                ],
              );

        return Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: gridWidth, child: grid),
        );
      },
    );
  }

  Widget _buildMobileLayout(
    double screenWidth,
    bool isDark,
    Color borderColor,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(Responsive.padding(screenWidth)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderCard(screenWidth, isDark, borderColor),
          SizedBox(height: AppTheme.spacing16),
          _buildCategoriesGrid(),
          SizedBox(height: AppTheme.spacing16),
          // Grand Total
          _buildGrandTotalSection(),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(double screenWidth, bool isDark, Color borderColor) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacing16),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(8),
        color: isDark ? const Color(0xFF1a1f2e) : Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PRECISE WAY ENGINEERING',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        letterSpacing: 1.5,
                        fontSize: 11,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Additional Costs - Enter Details',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Refresh saved data',
                onPressed: _isSavingRates ? null : _refreshSavedData,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_isEditingRates) ...[
                OutlinedButton.icon(
                  onPressed: _isSavingRates ? null : _cancelRateEditing,
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Cancel Rates'),
                ),
                ElevatedButton.icon(
                  onPressed: _isSavingRates ? null : _saveProjectRates,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  icon: _isSavingRates
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save, size: 16),
                  label: const Text('Save Rates'),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: _startRateEditing,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit Rates'),
                ),
              ElevatedButton.icon(
                onPressed: _isSavingRates || _isEditingRates
                    ? null
                    : _saveAllEntries,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppTheme.spacing16,
                    vertical: AppTheme.spacing8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                icon: const Icon(Icons.save, size: 16),
                label: const Text('Save Entry', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _headerCalculatorButton('Steel Tonnage', '/steel'),
              _headerCalculatorButton('Purlins', '/purlins'),
              _headerCalculatorButton('Extra Costs', '/extra-costs'),
              _headerCalculatorButton(
                'Project Cost Summary',
                '/project-cost-summary',
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'All amounts in AUD, excluding GST.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 11,
            ),
          ),
          SizedBox(height: AppTheme.spacing12),
          SizedBox(
            width: 400,
            child: ProjectSelector(
              selectedProjectKey: _selectedProjectKey,
              onProjectSelected: (projectKey) {
                setState(() {
                  _selectedProjectKey = projectKey;
                  _initializeCategories();
                  _unsavedRows.clear();
                  _hasLocalEdits = false;
                  _isEditingRates = false;
                  _rateEditSnapshot = const {};
                  _hydratedProjectKey = null;
                  _hydratedRowsSignature = null;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerCalculatorButton(String label, String route) =>
      ElevatedButton.icon(
        onPressed: () => context.push('$route?projectKey=$_selectedProjectKey'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(
            horizontal: AppTheme.spacing16,
            vertical: AppTheme.spacing8,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        icon: const Icon(Icons.calculate_outlined, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 13)),
      );

  Widget _buildGrandTotalSection() {
    final grandTotal = _getGrandTotal();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing16,
        vertical: AppTheme.spacing16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFFEF4444), const Color(0xFFB91C1C)],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Center(
            child: Text(
              '★  GRAND TOTAL — ALL CATEGORIES  ★',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          SizedBox(height: AppTheme.spacing12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Additional Costs:',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '\$${grandTotal.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
