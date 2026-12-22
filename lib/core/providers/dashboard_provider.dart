import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/project.dart';

/// Sort options for dashboard tables
enum SortOption {
  sizeLowtohigh,
  sizeHighToLow,
  countHighToLow,
  countLowToHigh,
  sizeNameAZ;

  String get displayName {
    switch (this) {
      case SortOption.sizeLowtohigh:
        return 'Project size: Low to High';
      case SortOption.sizeHighToLow:
        return 'Project size: High to Low';
      case SortOption.countHighToLow:
        return 'Count: High to Low';
      case SortOption.countLowToHigh:
        return 'Count: Low to High';
      case SortOption.sizeNameAZ:
        return 'Size name A-Z';
    }
  }
}

/// Active status filter
final activeStatusFilterProvider = StateProvider<ProjectStatus?>((ref) => null);

/// Active sort option - DEFAULT TO SIZE HIGH TO LOW
final activeSortOptionProvider = StateProvider<SortOption>(
  (ref) => SortOption.sizeHighToLow,
);

/// Helper to sort size rows based on sort option
List<MapEntry<ProjectSize, int>> sortSizeRows(
  Map<ProjectSize, int> sizeMap,
  SortOption sortOption,
) {
  final entries = sizeMap.entries.toList();

  switch (sortOption) {
    case SortOption.sizeLowtohigh:
      entries.sort((a, b) => a.key.sortOrder.compareTo(b.key.sortOrder));
      break;
    case SortOption.sizeHighToLow:
      entries.sort((a, b) => b.key.sortOrder.compareTo(a.key.sortOrder));
      break;
    case SortOption.countHighToLow:
      entries.sort((a, b) => b.value.compareTo(a.value));
      break;
    case SortOption.countLowToHigh:
      entries.sort((a, b) => a.value.compareTo(b.value));
      break;
    case SortOption.sizeNameAZ:
      entries.sort((a, b) => a.key.displayName.compareTo(b.key.displayName));
      break;
  }

  return entries;
}
