import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/local_purlin_row_repository.dart';
import '../../data/repositories/firebase_purlin_row_repository.dart';
import '../../data/repositories/purlin_row_repository.dart';
import '../../domain/purlin/purlin_row.dart';
import '../../domain/purlins/purlin_section.dart';
import 'steel_providers.dart'; // Import steel providers
import 'purlin_section_providers.dart'
    as purlin_admin; // Import purlin section providers

/// Provider for purlin row repository - NOW USES FIREBASE by default
final purlinRowRepositoryProvider = Provider<PurlinRowRepository>((ref) {
  final env = ref.watch(appEnvironmentProvider);

  switch (env) {
    case AppEnvironment.firebase:
      return FirebasePurlinRowRepository();
    case AppEnvironment.local:
      return LocalPurlinRowRepository();
  }
});

/// Provider for purlin sections - NOW USES PURLIN SECTIONS from Admin Management
final purlinSectionsProvider = StreamProvider<List<PurlinSection>>((ref) {
  // Use purlin sections from admin purlin section management
  return ref.watch(purlin_admin.purlinSectionsProvider.stream);
});

/// Provider for purlin rows by project - using stream
final purlinRowsProvider = StreamProvider.family<List<PurlinRow>, String>((
  ref,
  projectKey,
) {
  final repo = ref.watch(purlinRowRepositoryProvider);
  return repo.watchProjectRows(projectKey);
});
