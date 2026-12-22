import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../domain/steel/steel_row.dart';
import 'details_row_card.dart';

class DetailsRowsList extends ConsumerStatefulWidget {
  final String projectFilter;
  final String searchQuery;
  final String revFilter;

  const DetailsRowsList({
    super.key,
    required this.projectFilter,
    required this.searchQuery,
    required this.revFilter,
  });

  @override
  ConsumerState<DetailsRowsList> createState() => _DetailsRowsListState();
}

class _DetailsRowsListState extends ConsumerState<DetailsRowsList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<SteelRow> _filterRows(List<SteelRow> rows) {
    var filtered = rows;

    if (widget.projectFilter != 'All Projects') {
      filtered = filtered
          .where((r) => r.projectKey == widget.projectFilter)
          .toList();
    }

    if (widget.searchQuery.isNotEmpty) {
      final query = widget.searchQuery.toLowerCase();
      filtered = filtered
          .where((r) => r.searchTokens.any((t) => t.contains(query)))
          .toList();
    }

    if (widget.revFilter != 'All Rev') {
      filtered = filtered
          .where((r) => r.drawingRev == widget.revFilter)
          .toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final rowsAsync = ref.watch(steelRowsProvider(''));
    final projectsAsync = ref.watch(watchProjectsProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return rowsAsync.when(
      data: (allRows) => projectsAsync.when(
        data: (projects) {
          final projectMap = {for (var p in projects) p.projectKey: p};
          final filtered = _filterRows(allRows);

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

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: const Text('Expand all / Collapse all'),
                    ),
                    _buildHeaderRow(context, screenWidth),
                  ],
                ),
                SizedBox(height: AppTheme.spacing12),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final row = filtered[index];
                      final project = projectMap[row.projectKey];
                      return Padding(
                        padding: EdgeInsets.only(bottom: AppTheme.spacing12),
                        child: DetailsRowCard(
                          row: row,
                          project: project,
                          screenWidth: screenWidth,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }

  Widget _buildHeaderRow(BuildContext context, double screenWidth) {
    return Expanded(
      child: Container(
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
                ),
              ),
            if (screenWidth > 1280)
              Expanded(
                flex: 1,
                child: Text(
                  'MASS (T)',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            Expanded(
              flex: 1,
              child: Text(
                'COST \$',
                style: Theme.of(context).textTheme.labelSmall,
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
      ),
    );
  }
}
