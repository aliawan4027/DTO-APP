import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/firebase_purlin_section_repository.dart';
import '../../domain/purlins/purlin_section.dart';

// Repository provider
final purlinSectionRepositoryProvider =
    Provider<FirebasePurlinSectionRepository>((ref) {
      return FirebasePurlinSectionRepository();
    });

// Stream provider for all purlin sections
final purlinSectionsProvider = StreamProvider<List<PurlinSection>>((ref) {
  final repository = ref.watch(purlinSectionRepositoryProvider);
  return repository.watchAll();
});

// Provider for filtered purlin sections
final filteredPurlinSectionsProvider =
    Provider.family<List<PurlinSection>, String>((ref, query) {
      final sectionsAsync = ref.watch(purlinSectionsProvider);

      return sectionsAsync.when(
        data: (sections) {
          if (query.isEmpty) return sections;

          final lowerQuery = query.toLowerCase();
          return sections.where((section) {
            return section.section.toLowerCase().contains(lowerQuery) ||
                section.descript.toLowerCase().contains(lowerQuery) ||
                section.base.toLowerCase().contains(lowerQuery) ||
                section.sortBase.toLowerCase().contains(lowerQuery);
          }).toList();
        },
        loading: () => [],
        error: (_, __) => [],
      );
    });
