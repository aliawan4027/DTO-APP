import '../../domain/additional_item/additional_item_row.dart';

abstract class AdditionalItemRowRepository {
  Stream<List<AdditionalItemRow>> watchRows(String projectKey);

  Future<void> saveRows({
    required String projectKey,
    required String entryId,
    required List<AdditionalItemRow> rows,
    required String userUid,
  });

  Future<void> updateRow({
    required AdditionalItemRow before,
    required AdditionalItemRow after,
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
