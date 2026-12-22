import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../core/providers/project_provider.dart';
import '../../../data/models/project.dart';
import '../../../domain/steel/steel_row.dart';
import 'widgets/export_excel_button.dart';
import 'widgets/details_row_card.dart';

/// Steel Tonnage Details page (route /steel/details)
class SteelTonnageDetailsScreen extends ConsumerStatefulWidget {
  const SteelTonnageDetailsScreen({super.key});

  @override
  ConsumerState<SteelTonnageDetailsScreen> createState() =>
      _SteelTonnageDetailsScreenState();
}

class _SteelTonnageDetailsScreenState
    extends ConsumerState<SteelTonnageDetailsScreen> {
  String _selectedProject = 'All Projects';
  String _searchQuery = '';
  String _selectedRev = 'All Rev';
  bool _expandAll = false;
  final ScrollController _scrollController = ScrollController();
  int _displayLimit = 50;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<SteelRow> _filterRows(List<SteelRow> rows) {
    var filtered = rows;

    if (_selectedProject != 'All Projects') {
      filtered = filtered
          .where((r) => r.projectKey == _selectedProject)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((r) {
        return r.inputs[SteelRow.memberId]?.toLowerCase().contains(query) ==
                true ||
            r.inputs[SteelRow.drgNo]?.toLowerCase().contains(query) == true ||
            r.inputs[SteelRow.steelSection]?.toLowerCase().contains(query) ==
                true ||
            r.inputs[SteelRow.comments]?.toLowerCase().contains(query) ==
                true ||
            r.inputs[SteelRow.qty]?.contains(query) == true ||
            r.projectKey.toLowerCase().contains(query);
      }).toList();
    }

    if (_selectedRev != 'All Rev') {
      filtered = filtered.where((r) => r.drawingRev == _selectedRev).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final padding = Responsive.padding(screenWidth);

    final rowsAsync = ref.watch(steelRowsProvider(''));
    final projectsAsync = ref.watch(watchProjectsProvider);

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/steel/details',
      disableScroll: true,
      child: Column(
        children: [
          // Header - LEFT ALIGNED
          Padding(
            padding: EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PRECISE WAY ENGINEERING',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: AppTheme.spacing12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Steel Tonnage Details',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    ExportExcelButton(
                      projectFilter: _selectedProject,
                      searchQuery: _searchQuery,
                      revFilter: _selectedRev,
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Filters card - FULL WIDTH in one row
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: _buildFiltersCard(context, projectsAsync, rowsAsync),
          ),
          SizedBox(height: AppTheme.spacing16),
          // Status legend
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: _buildStatusLegend(context),
          ),
          SizedBox(height: AppTheme.spacing16),
          // Expand all / Collapse all toggle - RIGHT ALIGNED
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _expandAll = !_expandAll;
                    });
                  },
                  child: Text(_expandAll ? 'Collapse all' : 'Expand all'),
                ),
              ],
            ),
          ),
          SizedBox(height: AppTheme.spacing8),
          // Sticky header
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: _buildStickyHeader(context, screenWidth),
          ),
          SizedBox(height: AppTheme.spacing12),
          // Rows list
          Expanded(
            child: _buildRowsList(
              context,
              padding,
              screenWidth,
              rowsAsync,
              projectsAsync,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersCard(
    BuildContext context,
    AsyncValue projectsAsync,
    AsyncValue rowsAsync,
  ) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Row(
          children: [
            // Project dropdown
            SizedBox(
              width: 300,
              child: projectsAsync.when(
                data: (projects) {
                  final projectsList = projects as List<Project>;
                  return DropdownButtonFormField<String>(
                    initialValue: _selectedProject,
                    decoration: InputDecoration(
                      labelText: 'Project',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing12,
                        vertical: AppTheme.spacing8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusInput,
                        ),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'All Projects',
                        child: const Text('All Projects'),
                      ),
                      ...projectsList.map(
                        (p) => DropdownMenuItem(
                          value: p.projectKey,
                          child: Text('${p.displayId} . ${p.name}'),
                        ),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedProject = v ?? 'All Projects'),
                  );
                },
                loading: () => const CircularProgressIndicator(),
                error: (e, st) => Text('Error: $e'),
              ),
            ),
            SizedBox(width: AppTheme.spacing16),
            // Search field
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  labelText: 'Search',
                  hintText:
                      'Member ID, Drg No., Section, Comments, Qty, Cost, project...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppTheme.spacing12,
                    vertical: AppTheme.spacing8,
                  ),
                ),
              ),
            ),
            SizedBox(width: AppTheme.spacing16),
            // Rev dropdown
            SizedBox(
              width: 180,
              child: rowsAsync.when(
                data: (rows) {
                  final rowsList = rows as List<SteelRow>;
                  final revs =
                      rowsList
                          .map((r) => r.drawingRev)
                          .where((r) => r.isNotEmpty)
                          .toSet()
                          .toList()
                        ..sort();

                  return DropdownButtonFormField<String>(
                    initialValue: _selectedRev,
                    decoration: InputDecoration(
                      labelText: 'Rev',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing12,
                        vertical: AppTheme.spacing8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusInput,
                        ),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'All Rev',
                        child: const Text('All Rev'),
                      ),
                      ...revs.map(
                        (r) => DropdownMenuItem(value: r, child: Text(r)),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedRev = v ?? 'All Rev'),
                  );
                },
                loading: () => const CircularProgressIndicator(),
                error: (e, st) => Text('Error: $e'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusLegend(BuildContext context) {
    final statuses = [
      ('Open', AppColors.statusOpen),
      ('RFQ', AppColors.statusRfq),
      ('Live', AppColors.statusLive),
      ('Successful', AppColors.statusSuccessful),
      ('Unsuccessful', AppColors.statusUnsuccessful),
      ('Post Tender Revision', AppColors.statusPostTenderRevision),
      ('On Hold', AppColors.statusOnHold),
    ];

    return Row(
      children: statuses.map((s) {
        return Padding(
          padding: EdgeInsets.only(right: AppTheme.spacing16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: s.$2, shape: BoxShape.circle),
              ),
              SizedBox(width: AppTheme.spacing8),
              Text(s.$1, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStickyHeader(BuildContext context, double screenWidth) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing16,
        vertical: AppTheme.spacing8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(AppTheme.radiusInput),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text('#', style: Theme.of(context).textTheme.labelSmall),
          ),
          SizedBox(
            width: 180,
            child: Text(
              'PROJECT',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              'MEMBER ID',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          if (screenWidth > 1000)
            Expanded(
              flex: 1,
              child: Text(
                'DRG NO.',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          Expanded(
            flex: 2,
            child: Text(
              'SECTION',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          if (screenWidth > 1000)
            Expanded(
              flex: 1,
              child: Text(
                'QTY',
                style: Theme.of(context).textTheme.labelSmall,
                textAlign: TextAlign.right,
              ),
            ),
          if (screenWidth > 1280)
            Expanded(
              flex: 1,
              child: Text(
                'MASS (T)',
                style: Theme.of(context).textTheme.labelSmall,
                textAlign: TextAlign.right,
              ),
            ),
          Expanded(
            flex: 1,
            child: Text(
              'COST \$',
              style: Theme.of(context).textTheme.labelSmall,
              textAlign: TextAlign.right,
            ),
          ),
          SizedBox(
            width: 100,
            child: Text(
              'ACTIONS',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRowsList(
    BuildContext context,
    double padding,
    double screenWidth,
    AsyncValue rowsAsync,
    AsyncValue projectsAsync,
  ) {
    return rowsAsync.when(
      data: (allRows) => projectsAsync.when(
        data: (projects) {
          final projectsList = projects as List<Project>;
          final projectMap = {for (var p in projectsList) p.projectKey: p};
          final rowsList = allRows as List<SteelRow>;
          final filtered = _filterRows(rowsList);
          final displayed = filtered.take(_displayLimit).toList();

          if (filtered.isEmpty) {
            return Center(
              child: Text(
                'No saved entries match these filters.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  itemCount: displayed.length,
                  itemBuilder: (context, index) {
                    final row = displayed[index];
                    final project = projectMap[row.projectKey];
                    return Padding(
                      padding: EdgeInsets.only(bottom: AppTheme.spacing12),
                      child: DetailsRowCard(
                        row: row,
                        project: project,
                        screenWidth: screenWidth,
                        isExpanded: _expandAll,
                      ),
                    );
                  },
                ),
              ),
              if (filtered.length > _displayLimit)
                Padding(
                  padding: EdgeInsets.all(padding),
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _displayLimit += 50;
                      });
                    },
                    child: const Text('Load more'),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error loading projects: $e')),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error loading rows: $e')),
    );
  }
}
