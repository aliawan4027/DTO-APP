import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/cost_matrix_repository.dart';
import '../../domain/steel/cost_matrix.dart';

final costMatrixRepositoryProvider = Provider<CostMatrixRepository>(
  (ref) => CostMatrixRepository(),
);

final costMatrixProvider = StreamProvider<CostMatrix>((ref) {
  return ref.watch(costMatrixRepositoryProvider).watch();
});

final costMatrixControllerProvider = Provider<CostMatrixController>(
  CostMatrixController.new,
);

class CostMatrixController {
  final Ref _ref;

  CostMatrixController(this._ref);

  Future<void> save(CostMatrix matrix) async {
    await _ref.read(costMatrixRepositoryProvider).save(matrix);
    _ref.invalidate(costMatrixProvider);
  }
}
