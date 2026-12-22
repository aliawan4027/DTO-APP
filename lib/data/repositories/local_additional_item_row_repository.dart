import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/additional_item/additional_item_row.dart';
import 'additional_item_row_repository.dart';

class LocalAdditionalItemRowRepository implements AdditionalItemRowRepository {
  final Map<String, StreamController<List<AdditionalItemRow>>> _controllers =
      {};

  StreamController<List<AdditionalItemRow>> _getController(String projectKey) {
    if (!_controllers.containsKey(projectKey)) {
      _controllers[projectKey] =
          StreamController<List<AdditionalItemRow>>.broadcast();
      _loadAndEmit(projectKey);
    }
    return _controllers[projectKey]!;
  }

  @override
  Stream<List<AdditionalItemRow>> watchRows(String projectKey) {
    return _getController(projectKey).stream;
  }

  Future<File> _getFile(String projectKey) async {
    final dir = await getApplicationDocumentsDirectory();
    final projectDir = Directory(
      '${dir.path}/projects/$projectKey/additional_items',
    );
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }
    return File('${projectDir.path}/rows.json');
  }

  Future<void> _loadAndEmit(String projectKey) async {
    try {
      final file = await _getFile(projectKey);
      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> jsonList = json.decode(content);
        final rows = jsonList
            .map((j) => AdditionalItemRow.fromJson(j))
            .toList();
        _getController(projectKey).add(rows);
      } else {
        _getController(projectKey).add([]);
      }
    } catch (e) {
      _getController(projectKey).add([]);
    }
  }

  Future<void> _saveToFile(
    String projectKey,
    List<AdditionalItemRow> rows,
  ) async {
    final file = await _getFile(projectKey);
    final jsonList = rows.map((r) => r.toJson()).toList();
    await file.writeAsString(json.encode(jsonList));
  }

  @override
  Future<void> saveRows({
    required String projectKey,
    required String entryId,
    required List<AdditionalItemRow> rows,
    required String userUid,
  }) async {
    final file = await _getFile(projectKey);
    List<AdditionalItemRow> existing = [];

    if (await file.exists()) {
      final content = await file.readAsString();
      final List<dynamic> jsonList = json.decode(content);
      existing = jsonList.map((j) => AdditionalItemRow.fromJson(j)).toList();
    }

    existing.addAll(rows);
    await _saveToFile(projectKey, existing);
    _getController(projectKey).add(existing);
  }

  @override
  Future<void> updateRow({
    required AdditionalItemRow before,
    required AdditionalItemRow after,
    required String userUid,
  }) async {
    final file = await _getFile(before.projectKey);
    if (!await file.exists()) return;

    final content = await file.readAsString();
    final List<dynamic> jsonList = json.decode(content);
    final rows = jsonList.map((j) => AdditionalItemRow.fromJson(j)).toList();

    final index = rows.indexWhere((r) => r.id == before.id);
    if (index != -1) {
      rows[index] = after;
      await _saveToFile(before.projectKey, rows);
      _getController(before.projectKey).add(rows);
    }
  }

  @override
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  }) async {
    final file = await _getFile(projectKey);
    if (!await file.exists()) return;

    final content = await file.readAsString();
    final List<dynamic> jsonList = json.decode(content);
    final rows = jsonList.map((j) => AdditionalItemRow.fromJson(j)).toList();

    rows.removeWhere((r) => r.id == rowId);
    await _saveToFile(projectKey, rows);
    _getController(projectKey).add(rows);
  }

  @override
  Future<void> deleteEntry({
    required String projectKey,
    required String entryId,
    required String userUid,
  }) async {
    final file = await _getFile(projectKey);
    if (!await file.exists()) return;

    final content = await file.readAsString();
    final List<dynamic> jsonList = json.decode(content);
    final rows = jsonList.map((j) => AdditionalItemRow.fromJson(j)).toList();

    rows.removeWhere((r) => r.entryId == entryId);
    await _saveToFile(projectKey, rows);
    _getController(projectKey).add(rows);
  }

  void dispose() {
    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
  }
}
