import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/steel_providers.dart';

class DetailsFiltersCard extends ConsumerWidget {
  final String selectedProject;
  final Function(String) onProjectChanged;
  final String searchQuery;
  final Function(String) onSearchChanged;
  final String selectedRev;
  final Function(String) onRevChanged;

  const DetailsFiltersCard({
    super.key,
    required this.selectedProject,
    required this.onProjectChanged,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.selectedRev,
    required this.onRevChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(watchProjectsProvider);
    final rowsAsync = ref.watch(steelRowsProvider(''));

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Wrap(
          spacing: AppTheme.spacing16,
          runSpacing: AppTheme.spacing12,
          children: [
            // Project dropdown
            SizedBox(
              width: 300,
              child: projectsAsync.when(
                data: (projects) {
                  final items = [
                    DropdownMenuItem(
                      value: 'All Projects',
                      child: const Text('All Projects'),
                    ),
                    ...projects.map(
                      (p) => DropdownMenuItem(
                        value: p.projectKey,
                        child: Text('${p.displayId} . ${p.name}'),
                      ),
                    ),
                  ];
                  return DropdownButton<String>(
                    value: selectedProject,
                    isExpanded: true,
                    items: items,
                    onChanged: (v) => onProjectChanged(v ?? 'All Projects'),
                  );
                },
                loading: () => const CircularProgressIndicator(),
                error: (e, st) => Text('Error: $e'),
              ),
            ),
            // Search field
            SizedBox(
              width: 250,
              child: TextField(
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search (ID, No., Section...)',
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
            // Rev dropdown
            SizedBox(
              width: 180,
              child: rowsAsync.when(
                data: (rows) {
                  final revs =
                      rows
                          .map((r) => r.drawingRev)
                          .where((r) => r.isNotEmpty)
                          .toSet()
                          .toList()
                        ..sort();

                  final items = [
                    DropdownMenuItem(
                      value: 'All Rev',
                      child: const Text('All Rev'),
                    ),
                    ...revs.map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.isEmpty ? '(none)' : r),
                      ),
                    ),
                  ];

                  return DropdownButton<String>(
                    value: selectedRev,
                    isExpanded: true,
                    items: items,
                    onChanged: (v) => onRevChanged(v ?? 'All Rev'),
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
}
