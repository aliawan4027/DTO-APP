import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/extra_cost_row_repository.dart';
import '../../data/repositories/firebase_extra_cost_row_repository.dart';
import '../../domain/extra_cost/extra_cost_row.dart';

final extraCostRowRepositoryProvider = Provider<ExtraCostRowRepository>(
  (ref) => FirebaseExtraCostRowRepository(),
);

final extraCostRowsProvider = StreamProvider.autoDispose
    .family<List<ExtraCostRow>, String>(
      (ref, projectKey) =>
          ref.watch(extraCostRowRepositoryProvider).watchRows(projectKey),
    );
