import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity_log.dart';

/// Repository for activity log operations
abstract class ActivityLogRepository {
  Future<List<ActivityLog>> getAllLogs();
  Future<List<ActivityLog>> getLogsByUser(String userId);
  Future<List<ActivityLog>> getLogsByProject(String projectKey);
  Stream<List<ActivityLog>> watchLogsByProject(String projectKey);
  Future<void> addLog(ActivityLog log);
  Future<void> deleteLog(String id);
  Future<void> clearAllLogs();
}

/// Local implementation using SharedPreferences
class LocalActivityLogRepository implements ActivityLogRepository {
  static const String _logStorageKey = 'activity_logs';
  late final SharedPreferences _prefs;

  LocalActivityLogRepository(this._prefs);

  @override
  Future<List<ActivityLog>> getAllLogs() async {
    final logsJson = _prefs.getStringList(_logStorageKey) ?? [];
    return logsJson.map((log) => ActivityLog.fromJson(jsonDecode(log))).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp)); // Most recent first
  }

  @override
  Future<List<ActivityLog>> getLogsByUser(String userId) async {
    final allLogs = await getAllLogs();
    return allLogs.where((log) => log.userId == userId).toList();
  }

  @override
  Future<List<ActivityLog>> getLogsByProject(String projectKey) async {
    final allLogs = await getAllLogs();
    return allLogs.where((log) => log.projectKey == projectKey).toList();
  }

  @override
  Stream<List<ActivityLog>> watchLogsByProject(String projectKey) async* {
    yield await getLogsByProject(projectKey);
  }

  @override
  Future<void> addLog(ActivityLog log) async {
    final allLogs = await getAllLogs();
    allLogs.add(log);
    final logsJson = allLogs.map((l) => jsonEncode(l.toJson())).toList();
    await _prefs.setStringList(_logStorageKey, logsJson);
  }

  @override
  Future<void> deleteLog(String id) async {
    final allLogs = await getAllLogs();
    allLogs.removeWhere((log) => log.id == id);
    final logsJson = allLogs.map((l) => jsonEncode(l.toJson())).toList();
    await _prefs.setStringList(_logStorageKey, logsJson);
  }

  @override
  Future<void> clearAllLogs() async {
    await _prefs.remove(_logStorageKey);
  }
}
