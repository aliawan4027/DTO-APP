import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/active_project_workspace_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../providers/project_details_providers.dart';
import '../widgets/project_filters_toolbar.dart';
import '../widgets/project_card.dart';

/// Project Details Screen – scrollable list of all projects.
class ProjectDetailsScreen extends ConsumerWidget {
  const ProjectDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(effectiveCurrentUserProvider).valueOrNull;
    final activeKey = user == null || user.isAdmin
        ? null
        : ref.watch(activeProjectWorkspaceProvider(user.id)).valueOrNull;
    final allAsync = ref.watch(projectsStreamProvider);
    final projects = activeKey == null
        ? ref.watch(filteredProjectsProvider)
        : (allAsync.valueOrNull ?? [])
              .where(
                (project) => (project.projectKey ?? project.id) == activeKey,
              )
              .toList();
    final expandedCards = ref.watch(expandedCardsProvider);
    final total = activeKey == null
        ? allAsync.value?.length ?? 0
        : projects.length;

    final sw = MediaQuery.of(context).size.width;
    final p = Responsive.padding(sw);
    final hs = Responsive.headingScale(sw);
    final gap = Responsive.cardGap(sw);

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/projects',
      // disableScroll=true: child owns layout and handles its own scrolling
      disableScroll: true,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Page header ──────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PRECISE WAY ENGINEERING',
                          style: TextStyle(
                            fontSize: 11 * hs,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        SizedBox(height: 4 * hs),
                        Text(
                          'Project Details',
                          style: TextStyle(
                            fontSize: 28 * hs,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 4 * hs),
                        Text(
                          _subtitle(projects.length, total),
                          style: TextStyle(
                            fontSize: 13 * hs,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Refresh project details',
                    onPressed: () {
                      ref.invalidate(projectsStreamProvider);
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),

              SizedBox(height: p * 0.75),

              // ── Filters toolbar ──────────────────────────────────
              if (activeKey == null)
                const ProjectFiltersToolbar()
              else
                Text(
                  'This workspace shows only the project you opened.',
                  style: TextStyle(
                    fontSize: 13 * hs,
                    color: AppColors.textSecondary,
                  ),
                ),

              SizedBox(height: gap),

              // ── Project list (or empty state) ────────────────────
              if (projects.isEmpty)
                _EmptyState()
              else
                Column(
                  children: [
                    for (int i = 0; i < projects.length; i++) ...[
                      ProjectCard(
                        project: projects[i],
                        index: i,
                        isExpanded: expandedCards.contains(
                          projects[i].projectKey ?? '',
                        ),
                        onToggleExpand: () {
                          final key = projects[i].projectKey;
                          if (key != null) toggleCardExpansion(ref, key);
                        },
                        onOpenWorkspace: () async {
                          final projectKey =
                              projects[i].projectKey ?? projects[i].id;
                          if (user != null && !user.isAdmin) {
                            try {
                              final opened = await ref
                                  .read(
                                    activeProjectWorkspaceProvider(
                                      user.id,
                                    ).notifier,
                                  )
                                  .open(projectKey);
                              if (!opened) return;
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not open the project workspace. Please retry.',
                                    ),
                                  ),
                                );
                              }
                              return;
                            }
                          }
                          if (context.mounted) {
                            context.go('/steel?projectKey=$projectKey');
                          }
                        },
                      ),
                      if (i < projects.length - 1) SizedBox(height: gap),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(int shown, int total) {
    if (total == 0) return 'No projects';
    if (shown == total) return '$total project${total == 1 ? '' : 's'}';
    return '$shown of $total project${total == 1 ? '' : 's'}';
  }
}

class _EmptyState extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(projectListFiltersProvider);
    final hasFilters = filters.hasActiveFilters;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasFilters ? Icons.filter_list_off : Icons.folder_open_outlined,
              size: 72,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 20),
            Text(
              hasFilters
                  ? 'No projects match these filters'
                  : 'No projects yet',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Try adjusting your search or filters'
                  : 'Create your first project to get started',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            if (hasFilters)
              OutlinedButton.icon(
                onPressed: () {
                  ref.read(projectListFiltersProvider.notifier).state =
                      const ProjectListFilters();
                },
                icon: const Icon(Icons.clear_all),
                label: const Text('Clear filters'),
              )
            else
              FilledButton.icon(
                onPressed: () => context.go('/create-project'),
                icon: const Icon(Icons.add),
                label: const Text('Create Project'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
