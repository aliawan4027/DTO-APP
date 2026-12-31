import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/active_project_workspace_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../data/models/project.dart';
import 'widgets/live_summary_card.dart';
import 'widgets/details_row_card.dart';

/// View a single entry (route /steel/view/:entryId)
class SteelTonnageViewScreen extends ConsumerWidget {
  final String entryId;

  const SteelTonnageViewScreen({super.key, required this.entryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    final padding = Responsive.padding(screenWidth);
    final user = ref.watch(effectiveCurrentUserProvider).valueOrNull;
    final workspaceKey = user == null || user.isAdmin
        ? null
        : ref.watch(activeProjectWorkspaceProvider(user.id)).valueOrNull;
    final rowsAsync = ref.watch(steelRowsProvider(workspaceKey ?? ''));
    final projectsAsync = ref.watch(watchProjectsProvider);

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/steel/view/$entryId',
      disableScroll: true,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back link
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => ref.read(routerProvider).go('/steel'),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to Steel Tonnage'),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacing24),
              // Title
              Text(
                'Entry #$entryId',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              SizedBox(height: AppTheme.spacing24),
              // Live Summary + Rows
              rowsAsync.when(
                data: (allRows) => projectsAsync.when(
                  data: (projects) {
                    final entryRows = allRows
                        .where((r) => r.entryId == entryId)
                        .toList();

                    if (entryRows.isEmpty) {
                      return Center(
                        child: Text(
                          'Entry not found.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      );
                    }

                    final firstRow = entryRows[0];
                    final projectKey = firstRow.projectKey;
                    final project = projects.findByProjectKey(projectKey);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Live Summary
                        SizedBox(
                          width: 400,
                          child: LiveSummaryCard(projectKey: projectKey),
                        ),
                        SizedBox(height: AppTheme.spacing24),
                        // Rows
                        Text(
                          'Entry Rows',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        SizedBox(height: AppTheme.spacing16),
                        ...entryRows.asMap().entries.map((entry) {
                          final row = entry.value;
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: AppTheme.spacing16,
                            ),
                            child: DetailsRowCard(
                              row: row,
                              project: project,
                              screenWidth: screenWidth,
                            ),
                          );
                        }),
                        SizedBox(height: AppTheme.spacing24),
                        // Edit button
                        ElevatedButton.icon(
                          onPressed: () {
                            // TODO: Load this entry in the calculator
                            ref.read(routerProvider).go('/steel');
                          },
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit entry'),
                        ),
                      ],
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Center(child: Text('Error: $e')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on List<Project> {
  Project? findByProjectKey(String projectKey) {
    for (final project in this) {
      if (project.projectKey == projectKey) {
        return project;
      }
    }
    return null;
  }
}
