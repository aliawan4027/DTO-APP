import '../../domain/extra_cost/extra_cost_row.dart';

abstract class ExtraCostRowRepository {
  Stream<List<ExtraCostRow>> watchRows(String projectKey);

  Future<List<ExtraCostRow>> getRows({required String projectKey});

  Future<void> saveRows({
    required String projectKey,
    required String entryId,
    required List<ExtraCostRow> rows,
    required String userUid,
  });

  Future<void> updateRow({
    required ExtraCostRow before,
    required ExtraCostRow after,
    required String userUid,
  });

  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  });

  Future<void> deleteEntry({
    required String projectKey,
    required String entryId,
    required String userUid,
  });
}
