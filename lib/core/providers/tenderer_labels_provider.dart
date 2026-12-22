import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/tenderer_label_repository.dart';
import 'repositories_provider.dart';

/// Provider for tenderer labels list
final tendererLabelsProvider = FutureProvider<List<String>>((ref) async {
  final repository = ref.watch(tendererLabelRepositoryProvider);
  return repository.listLabels();
});

/// Provider for tenderer labels stream (real-time updates)
final tendererLabelsStreamProvider = StreamProvider<List<String>>((ref) {
  final repository = ref.watch(tendererLabelRepositoryProvider);
  return repository.watchLabels();
});

/// Provider for managing tenderer labels
final tendererLabelsControllerProvider = Provider((ref) {
  final repository = ref.watch(tendererLabelRepositoryProvider);
  return TendererLabelsController(repository, ref);
});

class TendererLabelsController {
  final TendererLabelRepository _repository;
  final Ref _ref;

  TendererLabelsController(this._repository, this._ref);

  Future<void> addLabel(String label) async {
    await _repository.addLabel(label);

    // Invalidate cache to refresh UI
    _ref.invalidate(tendererLabelsProvider);
  }

  Future<void> deleteLabel(String label) async {
    await _repository.deleteLabel(label);

    // Invalidate cache to refresh UI
    _ref.invalidate(tendererLabelsProvider);
  }

  Future<bool> labelExists(String label) async {
    return _repository.labelExists(label);
  }
}
