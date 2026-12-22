import '../../domain/purlin/purlin_row.dart';

/// Abstract repository for purlin rows
abstract class PurlinRowRepository {
  /// Watch all rows for a project
  Stream<List<PurlinRow>> watchProjectRows(String projectKey);

  /// Save multiple rows as an entry
  Future<void> saveEntry({
    required String projectKey,
    required List<PurlinRow> rows,
    required String userUid,
  });

  /// Update a single row
  Future<void> updateRow({
    required PurlinRow before,
    required PurlinRow after,
    required String userUid,
  });

  /// Delete a row
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  });

  /// Delete an entire entry (all rows with same entryId)
  Future<void> deleteEntry({
    required String projectKey,
    required String entryId,
    required String userUid,
  });
}
