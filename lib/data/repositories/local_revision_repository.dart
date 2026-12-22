import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/project_revision.dart';
import 'revision_repository.dart';

/// Local implementation of RevisionRepository
class LocalRevisionRepository implements RevisionRepository {
  static const String _revisionsKey = 'project_revisions';

  final _uuid = const Uuid();
  final _revisionsController =
      StreamController<Map<String, List<ProjectRevision>>>.broadcast();
  Map<String, List<ProjectRevision>>? _cachedRevisions;

  Future<Map<String, List<ProjectRevision>>> _loadRevisions() async {
    if (_cachedRevisions != null) {
      return Map.from(_cachedRevisions!);
    }

    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_revisionsKey);

    if (json == null) {
      _cachedRevisions = {};
      return {};
    }

    final Map<String, dynamic> data = jsonDecode(json);
    final result = <String, List<ProjectRevision>>{};

    for (final entry in data.entries) {
      result[entry.key] = (entry.value as List)
          .map((r) => ProjectRevision.fromJson(r as Map<String, dynamic>))
          .toList();
    }

    _cachedRevisions = result;
    return Map.from(result);
  }

  Future<void> _saveRevisions(
    Map<String, List<ProjectRevision>> revisions,
  ) async {
    _cachedRevisions = revisions;
    final prefs = await SharedPreferences.getInstance();

    final Map<String, dynamic> data = {};
    for (final entry in revisions.entries) {
      data[entry.key] = entry.value.map((r) => r.toJson()).toList();
    }

    await prefs.setString(_revisionsKey, jsonEncode(data));
    _revisionsController.add(Map.from(revisions));
  }

  @override
  Future<List<ProjectRevision>> listRevisions(String projectKey) async {
    final revisions = await _loadRevisions();
    final projectRevisions = List<ProjectRevision>.from(
      revisions[projectKey] ?? const [],
    )..sort((a, b) => a.revision.compareTo(b.revision));
    return projectRevisions;
  }

  @override
  Future<ProjectRevision?> getRevision(
    String projectKey,
    String revision,
  ) async {
    final revisions = await _loadRevisions();
    final projectRevisions = revisions[projectKey] ?? [];

    try {
      return projectRevisions.firstWhere((r) => r.revision == revision);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>> captureSnapshot({
    required String projectKey,
    required Map<String, dynamic> projectData,
  }) async => {'project': projectData, 'collections': <String, dynamic>{}};

  @override
  Future<void> restoreSnapshot(
    String projectKey,
    Map<String, dynamic> snapshot,
  ) async {}

  @override
  Future<ProjectRevision> createRevision({
    required String projectKey,
    required String revision,
    required String displayId,
    required String editedBy,
    required String editorName,
    required double localPrice,
    required double osPrice,
    required double hrs,
    required double crs,
    required double ratePerTon,
    required double zp,
    required double hdg,
    required Map<String, dynamic> changes,
    required Map<String, dynamic> snapshot,
  }) async {
    final revisions = await _loadRevisions();

    final newRevision = ProjectRevision(
      id: _uuid.v4(),
      projectKey: projectKey,
      revision: revision,
      displayId: displayId,
      isCurrent: true, // New revision is always current
      savedAt: DateTime.now(),
      editedBy: editedBy,
      editorName: editorName,
      localPrice: localPrice,
      osPrice: osPrice,
      hrs: hrs,
      crs: crs,
      ratePerTon: ratePerTon,
      zp: zp,
      hdg: hdg,
      changes: changes,
      snapshot: snapshot,
    );

    final projectRevisions = revisions[projectKey] ?? [];

    // Mark all other revisions as not current
    for (int i = 0; i < projectRevisions.length; i++) {
      projectRevisions[i] = projectRevisions[i].copyWith(isCurrent: false);
    }

    projectRevisions.add(newRevision);
    revisions[projectKey] = projectRevisions;

    await _saveRevisions(revisions);
    return newRevision;
  }

  @override
  Future<void> setAcceptedRevision(String projectKey, String revision) async {
    final revisions = await _loadRevisions();
    final projectRevisions = revisions[projectKey] ?? [];

    for (int i = 0; i < projectRevisions.length; i++) {
      projectRevisions[i] = projectRevisions[i].copyWith(
        isCurrent: projectRevisions[i].revision == revision,
      );
    }

    revisions[projectKey] = projectRevisions;
    await _saveRevisions(revisions);
  }

  @override
  String getNextRevision(String current) {
    if (current.isEmpty) return 'A';

    final code = current.codeUnitAt(0);
    if (code >= 65 && code < 90) {
      // A-Y
      return String.fromCharCode(code + 1);
    }

    return 'Z'; // Max reached
  }

  void dispose() {
    _revisionsController.close();
  }
}
