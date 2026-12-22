import '../../../data/models/project.dart';
import '../../../core/providers/dashboard_provider.dart';

/// Process projects data for dashboard display
class DashboardData {
  final List<Project> allProjects;

  DashboardData(this.allProjects);

  /// Get count by status
  int getStatusCount(ProjectStatus status) {
    return allProjects.where((p) => p.status == status).length;
  }

  /// Get count by status and size
  Map<ProjectSize, int> getStatusSizeCounts(ProjectStatus status) {
    final filtered = allProjects.where(
      (p) => p.status == status && p.size != null,
    );
    final Map<ProjectSize, int> counts = {};

    for (final size in ProjectSize.values) {
      counts[size] = filtered.where((p) => p.size == size).length;
    }

    return counts;
  }

  /// Get live stage counts by size
  Map<ProjectSize, Map<LiveStage, int>> getLiveStageCounts() {
    final liveProjects = allProjects.where(
      (p) => p.status == ProjectStatus.live && p.size != null,
    );

    final Map<ProjectSize, Map<LiveStage, int>> counts = {};

    for (final size in ProjectSize.values) {
      counts[size] = {};
      for (final stage in LiveStage.values) {
        counts[size]![stage] = liveProjects
            .where((p) => p.size == size && p.liveStage == stage)
            .length;
      }
    }

    return counts;
  }

  /// Get sorted size data
  List<MapEntry<ProjectSize, int>> getSortedSizeData(
    Map<ProjectSize, int> sizeMap,
    SortOption sortOption,
  ) {
    // Remove sizes with 0 count unless it's size-based sorting
    final filteredMap = Map<ProjectSize, int>.from(sizeMap);
    if (sortOption == SortOption.countHighToLow ||
        sortOption == SortOption.countLowToHigh) {
      filteredMap.removeWhere((key, value) => value == 0);
    }

    return sortSizeRows(filteredMap, sortOption);
  }

  /// Calculate total for a size map
  int getTotal(Map<ProjectSize, int> sizeMap) {
    return sizeMap.values.fold(0, (sum, count) => sum + count);
  }

  /// Get successful and unsuccessful counts
  Map<String, int> getWinRateData() {
    return {
      'successful': getStatusCount(ProjectStatus.successful),
      'unsuccessful': getStatusCount(ProjectStatus.unsuccessful),
      'total': allProjects.length,
    };
  }

  /// Get all statuses summary by size
  Map<ProjectSize, Map<ProjectStatus, int>> getAllStatusesBySize() {
    final Map<ProjectSize, Map<ProjectStatus, int>> data = {};

    for (final size in ProjectSize.values) {
      data[size] = {};
      for (final status in ProjectStatus.values) {
        data[size]![status] = allProjects
            .where((p) => p.size == size && p.status == status)
            .length;
      }
    }

    return data;
  }
}
