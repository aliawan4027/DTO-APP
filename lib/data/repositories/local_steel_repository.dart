import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/steel/steel_entry.dart';
import '../../domain/steel/steel_row.dart';
import 'steel_repository.dart';

/// Local in-memory implementation of SteelRepository with JSON file persistence
class LocalSteelRepository implements SteelRepository {
  final _entriesMap =
      <String, Map<String, SteelEntry>>{}; // projectKey -> { entryId: entry }
  final _rowsMap =
      <String, Map<String, SteelRow>>{}; // projectKey -> { rowId: row }
  final _entriesController = StreamController<List<SteelEntry>>.broadcast();
  final _rowsController = StreamController<List<SteelRow>>.broadcast();

  late Directory _appDocDir;
  late File _entriesFile;
  late File _rowsFile;
  bool _initialized = false;

  LocalSteelRepository();

  /// Initialize file paths and load persisted data
  Future<void> _init() async {
    if (_initialized) return;

    _appDocDir = await getApplicationDocumentsDirectory();
    _entriesFile = File('${_appDocDir.path}/steel_entries.json');
    _rowsFile = File('${_appDocDir.path}/steel_rows.json');

    // Load existing data from files
    await _loadFromFiles();
    _initialized = true;
  }

  /// Load data from JSON files
  Future<void> _loadFromFiles() async {
    try {
      if (await _entriesFile.exists()) {
        final content = await _entriesFile.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        for (final projectKey in json.keys) {
          final entries = (json[projectKey] as Map<String, dynamic>).map(
            (id, data) =>
                MapEntry(id, SteelEntry.fromMap(data as Map<String, dynamic>)),
          );
          _entriesMap[projectKey] = entries;
        }
      }

      if (await _rowsFile.exists()) {
        final content = await _rowsFile.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        for (final projectKey in json.keys) {
          final rows = (json[projectKey] as Map<String, dynamic>).map(
            (id, data) =>
                MapEntry(id, SteelRow.fromMap(data as Map<String, dynamic>)),
          );
          _rowsMap[projectKey] = rows;
        }
      }
    } catch (e) {
      print('Error loading steel data from files: $e');
    }
  }

  /// Save entries to JSON file
  Future<void> _saveEntries() async {
    try {
      final json = <String, dynamic>{};
      for (final entry in _entriesMap.entries) {
        json[entry.key] = entry.value.map((id, e) => MapEntry(id, e.toMap()));
      }
      await _entriesFile.writeAsString(jsonEncode(json));
    } catch (e) {
      print('Error saving steel entries: $e');
    }
  }

  /// Save rows to JSON file
  Future<void> _saveRows() async {
    try {
      final json = <String, dynamic>{};
      for (final row in _rowsMap.entries) {
        json[row.key] = row.value.map((id, r) => MapEntry(id, r.toMap()));
      }
      await _rowsFile.writeAsString(jsonEncode(json));
    } catch (e) {
      print('Error saving steel rows: $e');
    }
  }

  @override
  Stream<List<SteelEntry>> watchEntries(String projectKey) async* {
    await _init();

    // Yield current value first
    final current = _entriesMap[projectKey]?.values.toList() ?? [];
    yield current;

    // Then stream updates
    yield* _entriesController.stream.map(
      (entries) => entries.where((e) => e.projectKey == projectKey).toList(),
    );
  }

  @override
  Stream<List<SteelRow>> watchRows(String projectKey) async* {
    await _init();

    // Yield current value first
    final current = _rowsMap[projectKey]?.values.toList() ?? [];
    yield current;

    // Then stream updates
    yield* _rowsController.stream.map(
      (rows) => rows.where((r) => r.projectKey == projectKey).toList(),
    );
  }

  @override
  Future<SteelEntry> saveEntry({
    required String projectKey,
    required List<SteelRow> rows,
    required String userUid,
  }) async {
    await _init();

    _entriesMap.putIfAbsent(projectKey, () => {});
    _rowsMap.putIfAbsent(projectKey, () => {});

    // Create entry
    final entryId = DateTime.now().millisecondsSinceEpoch.toString();
    final entry = SteelEntry(
      id: entryId,
      projectKey: projectKey,
      savedAt: DateTime.now(),
      savedBy: userUid,
      rowCount: rows.length,
      totalsSnapshot: {},
    );

    _entriesMap[projectKey]![entryId] = entry;

    // Save rows
    for (final row in rows) {
      _rowsMap[projectKey]![row.id] = row;
    }

    await _saveEntries();
    await _saveRows();
    _notifyChanges();
    return entry;
  }

  @override
  Future<void> updateRow({
    required SteelRow before,
    required SteelRow after,
    required String userUid,
  }) async {
    await _init();

    final projectKey = before.projectKey;
    _rowsMap.putIfAbsent(projectKey, () => {});

    if (before.version != _rowsMap[projectKey]![before.id]?.version) {
      throw ConcurrencyException('Row was changed by someone else');
    }

    _rowsMap[projectKey]![after.id] = after.copyWith(
      version: after.version + 1,
    );

    await _saveRows();
    _notifyChanges();
  }

  @override
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  }) async {
    await _init();

    _rowsMap[projectKey]?.remove(rowId);

    await _saveRows();
    _notifyChanges();
  }

  @override
  Future<SteelRowPage> pageRows({
    String? projectKey,
    SteelPageCursor? cursor,
    int limit = 50,
    String? drawingRev,
    String? searchToken,
  }) async {
    await _init();

    var rows = <SteelRow>[];

    // Get all rows
    if (projectKey != null) {
      rows = _rowsMap[projectKey]?.values.toList() ?? [];
    } else {
      rows = _rowsMap.values.expand((m) => m.values).toList();
    }

    // Filter by drawingRev
    if (drawingRev != null && drawingRev.isNotEmpty) {
      rows = rows.where((r) => r.drawingRev == drawingRev).toList();
    }

    // Filter by searchToken
    if (searchToken != null && searchToken.isNotEmpty) {
      final token = searchToken.toLowerCase();
      rows = rows
          .where((r) => r.searchTokens.any((t) => t.contains(token)))
          .toList();
    }

    // Sort by projectKey + orderIndex
    rows.sort((a, b) {
      final cmp = a.projectKey.compareTo(b.projectKey);
      if (cmp != 0) return cmp;
      return a.orderIndex.compareTo(b.orderIndex);
    });

    // Paginate
    final startIdx = cursor != null && cursor.lastRowId != null
        ? rows.indexWhere((r) => r.id == cursor.lastRowId) + 1
        : 0;
    final endIdx = (startIdx + limit).clamp(0, rows.length);
    final pageRows = rows.sublist(startIdx, endIdx);
    final hasMore = endIdx < rows.length;

    final nextCursor = hasMore && pageRows.isNotEmpty
        ? SteelPageCursor(
            lastRowId: pageRows.last.id,
            lastTimestamp: pageRows.last.updatedAt,
          )
        : null;

    return SteelRowPage(
      rows: pageRows,
      hasMore: hasMore,
      nextCursor: nextCursor,
    );
  }

  void _notifyChanges() {
    _entriesController.add(_entriesMap.values.expand((m) => m.values).toList());
    _rowsController.add(_rowsMap.values.expand((m) => m.values).toList());
  }

  void dispose() {
    _entriesController.close();
    _rowsController.close();
  }
}
