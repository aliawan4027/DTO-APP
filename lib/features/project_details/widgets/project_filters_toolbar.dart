import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/project.dart';
import '../providers/project_details_providers.dart';

/// Sentinel value to represent "No size" in the size filter dropdown.
/// Using null for two items in the same DropdownButton causes an assertion.
const _kNoSize = 'NO_SIZE_SENTINEL';

/// Filters + sort toolbar for Project Details
class ProjectFiltersToolbar extends ConsumerWidget {
  const ProjectFiltersToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sw = MediaQuery.of(context).size.width;
    final filters = ref.watch(projectListFiltersProvider);
    final projectsAsync = ref.watch(projectsStreamProvider);
    final filtered = ref.watch(filteredProjectsProvider);
    final expandedCards = ref.watch(expandedCardsProvider);

    // Count by status for the dropdown labels
    final statusCounts = <ProjectStatus, int>{};
    projectsAsync.whenData((all) {
      for (final p in all) {
        statusCounts[p.status] = (statusCounts[p.status] ?? 0) + 1;
      }
    });

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // ── Search ──────────────────────────────────────────
            SizedBox(
              width: Responsive.isCompact(sw) ? double.infinity : 260,
              child: TextField(
                onChanged: (v) {
                  ref.read(projectListFiltersProvider.notifier).state = filters
                      .copyWith(searchQuery: v);
                },
                decoration: InputDecoration(
                  hintText: 'Search name, ID, estimator…',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.inputBorder),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),

            // ── Status filter ───────────────────────────────────
            _StyledDropdown<ProjectStatus?>(
              value: filters.statusFilter,
              hint: 'All statuses',
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All statuses'),
                ),
                ...ProjectStatus.values.map(
                  (s) => DropdownMenuItem(
                    value: s,
                    child: Text('${s.displayName} (${statusCounts[s] ?? 0})'),
                  ),
                ),
              ],
              onChanged: (v) {
                ref.read(projectListFiltersProvider.notifier).state = filters
                    .copyWith(statusFilter: v);
              },
            ),

            // ── Size filter ─────────────────────────────────────
            // Use a String sentinel so each item has a unique value.
            _StyledDropdown<String>(
              value: filters.sizeFilter != null
                  ? filters.sizeFilter!.name
                  : (filters.noSizeFilter ? _kNoSize : ''),
              hint: 'All sizes',
              items: [
                const DropdownMenuItem(value: '', child: Text('All sizes')),
                ...ProjectSize.values.map(
                  (s) => DropdownMenuItem(
                    value: s.name,
                    child: Text(s.displayName),
                  ),
                ),
                const DropdownMenuItem(value: _kNoSize, child: Text('No size')),
              ],
              onChanged: (v) {
                if (v == null || v == '') {
                  ref.read(projectListFiltersProvider.notifier).state = filters
                      .copyWith(clearSizeFilter: true, clearNoSizeFilter: true);
                } else if (v == _kNoSize) {
                  ref.read(projectListFiltersProvider.notifier).state = filters
                      .copyWith(clearSizeFilter: true, noSizeFilter: true);
                } else {
                  ref.read(projectListFiltersProvider.notifier).state = filters
                      .copyWith(
                        sizeFilter: ProjectSize.values.byName(v),
                        clearNoSizeFilter: true,
                      );
                }
              },
            ),

            // ── Sort by ─────────────────────────────────────────
            _StyledDropdown<String>(
              value: filters.sortBy,
              hint: 'Sort by',
              items: const [
                DropdownMenuItem(value: 'id', child: Text('Project ID')),
                DropdownMenuItem(value: 'name', child: Text('Project Name')),
                DropdownMenuItem(value: 'status', child: Text('Status')),
                DropdownMenuItem(value: 'size', child: Text('Size')),
                DropdownMenuItem(value: 'estimator', child: Text('Estimator')),
                DropdownMenuItem(value: 'price', child: Text('Price')),
                DropdownMenuItem(value: 'dueDate', child: Text('Due Date')),
                DropdownMenuItem(
                  value: 'submittedDate',
                  child: Text('Submitted Date'),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  ref.read(projectListFiltersProvider.notifier).state = filters
                      .copyWith(sortBy: v);
                }
              },
            ),

            // ── Sort direction toggle ────────────────────────────
            SafeTooltip(
              message: filters.sortAscending ? 'Ascending' : 'Descending',
              child: InkWell(
                onTap: () {
                  ref.read(projectListFiltersProvider.notifier).state = filters
                      .copyWith(sortAscending: !filters.sortAscending);
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    filters.sortAscending
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),

            // ── Active-filters chip ──────────────────────────────
            if (filters.hasActiveFilters)
              ActionChip(
                onPressed: () {
                  ref.read(projectListFiltersProvider.notifier).state =
                      const ProjectListFilters();
                },
                label: const Text('Clear filters'),
                avatar: const Icon(Icons.close, size: 14),
                backgroundColor: AppColors.warning.withValues(alpha: 0.12),
                side: const BorderSide(color: AppColors.warning),
                labelStyle: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                ),
              ),

            // ── Expand / Collapse all ────────────────────────────
            TextButton.icon(
              onPressed: () {
                if (expandedCards.isEmpty) {
                  expandAllCards(ref, filtered);
                } else {
                  collapseAllCards(ref);
                }
              },
              icon: Icon(
                expandedCards.isEmpty ? Icons.unfold_more : Icons.unfold_less,
                size: 16,
              ),
              label: Text(
                expandedCards.isEmpty ? 'Expand all' : 'Collapse all',
                style: const TextStyle(fontSize: 13),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A thin wrapper that gives every dropdown a consistent look.
class _StyledDropdown<T> extends StatelessWidget {
  final T value;
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _StyledDropdown({
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
        color: AppColors.surface,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          hint: Text(
            hint,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          items: items,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
