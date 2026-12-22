import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/purlin/purlin_row.dart';
import 'purlin_row_repository.dart';

/// Local JSON-based repository for purlin rows
class LocalPurlinRowRepository implements PurlinRowRepository {
  final Map<String, StreamController<List<PurlinRow>>> _controllers = {};

  StreamController<List<PurlinRow>> _getController(String projectKey) {
    if (!_controllers.containsKey(projectKey)) {
      _controllers[projectKey] = StreamController<List<PurlinRow>>.broadcast();
    }
    return _controllers[projectKey]!;
  }

  Future<File> _getFile(String projectKey) async {
    final dir = await getApplicationDocumentsDirectory();
    final projectDir = Directory('${dir.path}/purlin_entries/$projectKey');
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }
    return File('${projectDir.path}/purlin_rows.json');
  }

  Future<List<PurlinRow>> _loadRows(String projectKey) async {
    try {
      final file = await _getFile(projectKey);
      if (!await file.exists()) {
        return [];
      }

      final content = await file.readAsString();
      if (content.isEmpty) {
        return [];
      }

      final decoded = json.decode(content) as List;
      return decoded
          .map((json) => PurlinRow.fromMap(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('[LocalPurlinRowRepo] Error loading: $e');
      return [];
    }
  }

  void _notifyListeners(String projectKey) async {
    final rows = await _loadRows(projectKey);
    _getController(projectKey).add(rows);
  }

  @override
  Stream<List<PurlinRow>> watchProjectRows(String projectKey) async* {
    yield await _loadRows(projectKey);
    yield* _getController(projectKey).stream;
  }

  @override
  Future<void> saveEntry({
    required String projectKey,
    required List<PurlinRow> rows,
    required String userUid,
  }) async {
    try {
      final file = await _getFile(projectKey);

      // Load existing entries
      List<Map<String, dynamic>> allRows = [];
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.isNotEmpty) {
          final decoded = json.decode(content) as List;
          allRows = decoded.cast<Map<String, dynamic>>();
        }
      }

      // Add new rows
      for (final row in rows) {
        allRows.add(row.toMap());
      }

      // Save back
      await file.writeAsString(json.encode(allRows));
      print('[LocalPurlinRowRepo] Saved ${rows.length} rows to $projectKey');

      // Notify listeners immediately
      _notifyListeners(projectKey);
    } catch (e) {
      print('[LocalPurlinRowRepo] Error saving: $e');
      rethrow;
    }
  }

  @override
  Future<void> updateRow({
    required PurlinRow before,
    required PurlinRow after,
    required String userUid,
  }) async {
    try {
      final file = await _getFile(after.projectKey);
      if (!await file.exists()) {
        throw Exception('No entries found for project ${after.projectKey}');
      }

      final content = await file.readAsString();
      final decoded = json.decode(content) as List;
      final allRows = decoded.cast<Map<String, dynamic>>();

      // Find and update the row
      final index = allRows.indexWhere((r) => r['id'] == after.id);
      if (index >= 0) {
        allRows[index] = after.toMap();
        await file.writeAsString(json.encode(allRows));
        print('[LocalPurlinRowRepo] Updated row ${after.id}');
        _notifyListeners(after.projectKey);
      }
    } catch (e) {
      print('[LocalPurlinRowRepo] Error updating: $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  }) async {
    try {
      final file = await _getFile(projectKey);
      if (!await file.exists()) {
        return;
      }

      final content = await file.readAsString();
      final decoded = json.decode(content) as List;
      final allRows = decoded.cast<Map<String, dynamic>>();

      // Remove the row
      allRows.removeWhere((r) => r['id'] == rowId);
      await file.writeAsString(json.encode(allRows));
      print('[LocalPurlinRowRepo] Deleted row $rowId');
      _notifyListeners(projectKey);
    } catch (e) {
      print('[LocalPurlinRowRepo] Error deleting: $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteEntry({
    required String projectKey,
    required String entryId,
    required String userUid,
  }) async {
    try {
      final file = await _getFile(projectKey);
      if (!await file.exists()) {
        return;
      }

      final content = await file.readAsString();
      final decoded = json.decode(content) as List;
      final allRows = decoded.cast<Map<String, dynamic>>();

      // Remove all rows with this entryId
      allRows.removeWhere((r) => r['entryId'] == entryId);
      await file.writeAsString(json.encode(allRows));
      print('[LocalPurlinRowRepo] Deleted entry $entryId');
      _notifyListeners(projectKey);
    } catch (e) {
      print('[LocalPurlinRowRepo] Error deleting entry: $e');
      rethrow;
    }
  }

  void dispose() {
    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
  }
}
