import '../../domain/steel/steel_entry.dart';
import '../../domain/steel/steel_row.dart';

/// Pagination cursor for Details page
class SteelPageCursor {
  final String? lastRowId;
  final DateTime? lastTimestamp;

  const SteelPageCursor({this.lastRowId, this.lastTimestamp});
}

/// Pagination result
class SteelRowPage {
  final List<SteelRow> rows;
  final bool hasMore;
  final SteelPageCursor? nextCursor;

  const SteelRowPage({
    required this.rows,
    required this.hasMore,
    this.nextCursor,
  });
}

/// Exception for concurrency conflicts
class ConcurrencyException implements Exception {
  final String message;
  ConcurrencyException(this.message);

  @override
  String toString() => 'ConcurrencyException: $message';
}

/// Abstract repository for steel tonnage data
abstract class SteelRepository {
  /// Watch all entries for a project
  Stream<List<SteelEntry>> watchEntries(String projectKey);

  /// Watch all rows for a project
  Stream<List<SteelRow>> watchRows(String projectKey);

  /// Save one entry with all its rows atomically
  Future<SteelEntry> saveEntry({
    required String projectKey,
    required List<SteelRow> rows,
    required String userUid,
  });

  /// Update one row with version check
  Future<void> updateRow({
    required SteelRow before,
    required SteelRow after,
    required String userUid,
  });

  /// Delete one row
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  });

  /// Paginate rows across all or one project
  Future<SteelRowPage> pageRows({
    String? projectKey,
    SteelPageCursor? cursor,
    int limit = 50,
    String? drawingRev,
    String? searchToken,
  });
}
