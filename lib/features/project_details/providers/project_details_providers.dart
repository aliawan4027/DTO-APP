import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/providers/project_provider.dart';
import '../../../data/models/project.dart';
import '../../../data/models/project_comment.dart';
import '../../../data/models/project_revision.dart';
import '../../../data/models/activity_log.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/providers/activity_log_provider.dart';

/// Shared project stream, automatically limited to the active workspace.
final projectsStreamProvider = watchProjectsProvider;

/// Watch a single project by projectKey
final projectByKeyProvider = StreamProvider.family<Project?, String>((
  ref,
  projectKey,
) {
  final repository = ref.watch(projectRepositoryProvider);
  return repository.watchProjectByKey(projectKey);
});

/// Watch comments for a project
final projectCommentsProvider =
    StreamProvider.family<List<ProjectComment>, String>((ref, projectKey) {
      final repository = ref.watch(commentRepositoryProvider);
      return repository.watchComments(projectKey);
    });

/// Watch comment count for a project
final projectCommentCountProvider = StreamProvider.family<int, String>((
  ref,
  projectKey,
) {
  final repository = ref.watch(commentRepositoryProvider);
  return repository.watchCommentCount(projectKey);
});

/// Watch activity for a project
final projectActivityProvider =
    StreamProvider.family<List<ActivityLog>, String>((ref, projectKey) {
      final repository = ref.watch(activityLogRepositoryProvider);
      return repository.watchLogsByProject(projectKey);
    });

/// Load revision metadata without fetching calculator snapshots.
final projectRevisionsProvider =
    FutureProvider.family<List<ProjectRevision>, String>((ref, projectKey) {
      final repository = ref.watch(revisionRepositoryProvider);
      return repository.listRevisions(projectKey);
    });

/// Filter and sort state for project list
class ProjectListFilters {
  final String searchQuery;
  final ProjectStatus? statusFilter;
  final ProjectSize? sizeFilter;
  final bool noSizeFilter; // true = show only projects with no size set
  final String sortBy;
  final bool sortAscending;

  const ProjectListFilters({
    this.searchQuery = '',
    this.statusFilter,
    this.sizeFilter,
    this.noSizeFilter = false,
    this.sortBy = 'id',
    this.sortAscending = true,
  });

  bool get hasActiveFilters =>
      searchQuery.isNotEmpty ||
      statusFilter != null ||
      sizeFilter != null ||
      noSizeFilter;

  ProjectListFilters copyWith({
    String? searchQuery,
    ProjectStatus? statusFilter,
    ProjectSize? sizeFilter,
    bool? noSizeFilter,
    String? sortBy,
    bool? sortAscending,
    // Explicit clear flags so callers can null out optional fields
    bool clearSizeFilter = false,
    bool clearStatusFilter = false,
    bool clearNoSizeFilter = false,
  }) => ProjectListFilters(
    searchQuery: searchQuery ?? this.searchQuery,
    statusFilter: clearStatusFilter
        ? null
        : (statusFilter ?? this.statusFilter),
    sizeFilter: clearSizeFilter ? null : (sizeFilter ?? this.sizeFilter),
    noSizeFilter: clearNoSizeFilter
        ? false
        : (noSizeFilter ?? this.noSizeFilter),
    sortBy: sortBy ?? this.sortBy,
    sortAscending: sortAscending ?? this.sortAscending,
  );
}

/// Filter state provider
final projectListFiltersProvider = StateProvider<ProjectListFilters>((ref) {
  return const ProjectListFilters();
});

/// Filtered and sorted projects
final filteredProjectsProvider = Provider<List<Project>>((ref) {
  final projectsAsync = ref.watch(projectsStreamProvider);
  final filters = ref.watch(projectListFiltersProvider);

  return projectsAsync.when(
    data: (projects) {
      // The upstream project list may be immutable (for example, a const empty
      // list or a provider snapshot). Sorting below must work on our own copy.
      var filtered = List<Project>.of(projects);

      // Search filter
      if (filters.searchQuery.isNotEmpty) {
        final query = filters.searchQuery.toLowerCase();
        filtered = filtered.where((p) {
          return p.name.toLowerCase().contains(query) ||
              p.displayId.toLowerCase().contains(query) ||
              p.baseId.toLowerCase().contains(query) ||
              p.estimator.toLowerCase().contains(query) ||
              p.tenderers.any((t) => t.toLowerCase().contains(query)) ||
              (p.size?.displayName.toLowerCase().contains(query) ?? false);
        }).toList();
      }

      // Status filter
      if (filters.statusFilter != null) {
        filtered = filtered
            .where((p) => p.status == filters.statusFilter)
            .toList();
      }

      // Size filter
      if (filters.noSizeFilter) {
        filtered = filtered.where((p) => p.size == null).toList();
      } else if (filters.sizeFilter != null) {
        filtered = filtered.where((p) => p.size == filters.sizeFilter).toList();
      }

      // Sort
      filtered.sort((a, b) {
        int comparison;

        switch (filters.sortBy) {
          case 'name':
            comparison = a.name.compareTo(b.name);
            break;
          case 'status':
            comparison = a.status.index.compareTo(b.status.index);
            break;
          case 'size':
            comparison = (a.size?.sortOrder ?? -1).compareTo(
              b.size?.sortOrder ?? -1,
            );
            break;
          case 'estimator':
            comparison = a.estimator.compareTo(b.estimator);
            break;
          case 'price':
            comparison = (a.localPrice ?? 0).compareTo(b.localPrice ?? 0);
            break;
          case 'dueDate':
            comparison = a.dueOn.compareTo(b.dueOn);
            break;
          case 'submittedDate':
            final aDate = a.submittedOn ?? DateTime(1900);
            final bDate = b.submittedOn ?? DateTime(1900);
            comparison = aDate.compareTo(bDate);
            break;
          case 'id':
          default:
            comparison = a.baseId.compareTo(b.baseId);
            break;
        }

        return filters.sortAscending ? comparison : -comparison;
      });

      return filtered;
    },
    loading: () => [],
    error: (err, stack) => [],
  );
});

/// Expanded cards state (which cards are expanded)
final expandedCardsProvider = StateProvider<Set<String>>((ref) {
  return {};
});

/// Toggle card expansion
void toggleCardExpansion(WidgetRef ref, String projectKey) {
  final expanded = ref.read(expandedCardsProvider);
  final newExpanded = Set<String>.from(expanded);

  if (newExpanded.contains(projectKey)) {
    newExpanded.remove(projectKey);
  } else {
    newExpanded.add(projectKey);
  }

  ref.read(expandedCardsProvider.notifier).state = newExpanded;
}

/// Expand all cards
void expandAllCards(WidgetRef ref, List<Project> projects) {
  ref.read(expandedCardsProvider.notifier).state = projects
      .where((p) => p.projectKey != null)
      .map((p) => p.projectKey!)
      .toSet();
}

/// Collapse all cards
void collapseAllCards(WidgetRef ref) {
  ref.read(expandedCardsProvider.notifier).state = {};
}
