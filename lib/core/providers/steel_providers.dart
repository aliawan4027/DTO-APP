import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/local_steel_repository.dart';
import '../../data/repositories/firebase_steel_repository.dart';
import '../../data/repositories/local_steel_section_repository.dart';
import '../../data/repositories/firebase_steel_section_repository.dart';
import '../../data/repositories/local_steel_rates_repository.dart';
import '../../data/repositories/steel_repository.dart';
import '../../data/repositories/steel_section_repository.dart';
import '../../data/repositories/steel_rates_repository.dart';
import '../../domain/steel/steel_entry.dart';
import '../../domain/steel/steel_rates.dart';
import '../../domain/steel/steel_row.dart';
import '../../domain/steel/steel_section.dart';

/// App environment: local or firebase
enum AppEnvironment { local, firebase }

/// Current app environment (default: firebase for production)
final appEnvironmentProvider = StateProvider((ref) => AppEnvironment.firebase);

/// Steel repository provider - NOW USES FIREBASE by default
final steelRepositoryProvider = Provider<SteelRepository>((ref) {
  final env = ref.watch(appEnvironmentProvider);

  switch (env) {
    case AppEnvironment.firebase:
      return FirebaseSteelRepository();
    case AppEnvironment.local:
      return LocalSteelRepository();
  }
});

/// Steel section repository provider
final steelSectionRepositoryProvider = Provider<SteelSectionRepository>((ref) {
  final env = ref.watch(appEnvironmentProvider);

  switch (env) {
    case AppEnvironment.firebase:
      return FirebaseSteelSectionRepository();
    case AppEnvironment.local:
      return LocalSteelSectionRepository();
  }
});

/// Steel rates repository provider
final steelRatesRepositoryProvider = Provider<SteelRatesRepository>((ref) {
  // AppEnvironment can be watched here when Firebase is set up
  // For now, always use local
  return LocalSteelRatesRepository();
});

/// Watch all steel sections
final steelSectionsProvider = StreamProvider<List<SteelSection>>((ref) {
  final repo = ref.watch(steelSectionRepositoryProvider);
  return repo.watchAll();
});

/// Watch all steel entries for a project
final steelEntriesProvider = StreamProvider.family<List<SteelEntry>, String>((
  ref,
  projectKey,
) {
  final repo = ref.watch(steelRepositoryProvider);
  return repo.watchEntries(projectKey);
});

/// Watch all steel rows for a project
final steelRowsProvider = StreamProvider.family<List<SteelRow>, String>((
  ref,
  projectKey,
) {
  final repo = ref.watch(steelRepositoryProvider);
  return repo.watchRows(projectKey);
});

/// Watch merged rates for a project
final steelRatesProvider = StreamProvider.family<SteelRates, String>((
  ref,
  projectKey,
) {
  final repo = ref.watch(steelRatesRepositoryProvider);
  return repo.watchFor(projectKey);
});

/// Steel sections controller for admin operations
final steelSectionsControllerProvider = Provider((ref) {
  return SteelSectionsController(ref);
});

class SteelSectionsController {
  final Ref _ref;

  SteelSectionsController(this._ref);

  /// Update a steel section
  Future<void> updateSection(SteelSection section) async {
    final repo = _ref.read(steelSectionRepositoryProvider);
    await repo.upsert(section);
  }
}
