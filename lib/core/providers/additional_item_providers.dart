import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/additional_item_row_repository.dart';
import '../../data/repositories/firebase_additional_item_row_repository.dart';
import '../../domain/additional_item/additional_item_row.dart';

// Repository provider - uses Firebase for real-time sync
final additionalItemRowRepositoryProvider =
    Provider<AdditionalItemRowRepository>((ref) {
      return FirebaseAdditionalItemRowRepository();
    });

// Rows stream provider
final additionalItemRowsProvider =
    StreamProvider.family<List<AdditionalItemRow>, String>((ref, projectKey) {
      final repository = ref.watch(additionalItemRowRepositoryProvider);
      return repository.watchRows(projectKey);
    });
