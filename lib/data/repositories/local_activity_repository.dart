import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/activity_entry.dart';
import 'activity_repository.dart';

/// Local implementation of ActivityRepository
class LocalActivityRepository implements ActivityRepository {
  static const String _activityKey = 'project_activity';

  final _uuid = const Uuid();
  final _activityController =
      StreamController<Map<String, List<ActivityEntry>>>.broadcast();
  Map<String, List<ActivityEntry>>? _cachedActivity;

  Future<Map<String, List<ActivityEntry>>> _loadActivity() async {
    if (_cachedActivity != null) {
      return Map.from(_cachedActivity!);
    }

    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_activityKey);

    if (json == null) {
      _cachedActivity = {};
      return {};
    }

    final Map<String, dynamic> data = jsonDecode(json);
    final result = <String, List<ActivityEntry>>{};

    for (final entry in data.entries) {
      result[entry.key] = (entry.value as List)
          .map((a) => ActivityEntry.fromJson(a as Map<String, dynamic>))
          .toList();
    }

    _cachedActivity = result;
    return Map.from(result);
  }

  Future<void> _saveActivity(Map<String, List<ActivityEntry>> activity) async {
    _cachedActivity = activity;
    final prefs = await SharedPreferences.getInstance();

    final Map<String, dynamic> data = {};
    for (final entry in activity.entries) {
      data[entry.key] = entry.value.map((a) => a.toJson()).toList();
    }

    await prefs.setString(_activityKey, jsonEncode(data));
    _activityController.add(Map.from(activity));
  }

  @override
  Stream<List<ActivityEntry>> watchActivity(String projectKey) {
    _loadActivity().then((activity) {
      _activityController.add(activity);
    });

    return _activityController.stream.map((allActivity) {
      final entries = allActivity[projectKey] ?? [];
      // Sort by timestamp descending (newest first)
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    });
  }

  @override
  Future<ActivityEntry> addEntry({
    required String projectKey,
    required String displayId,
    required String action,
    String? field,
    String? previousValue,
    String? nextValue,
    required String userUid,
    required String userName,
  }) async {
    final activity = await _loadActivity();

    final entry = ActivityEntry(
      id: _uuid.v4(),
      projectKey: projectKey,
      displayId: displayId,
      action: action,
      field: field,
      previousValue: previousValue,
      nextValue: nextValue,
      userUid: userUid,
      userName: userName,
      timestamp: DateTime.now(),
    );

    final projectActivity = activity[projectKey] ?? [];
    projectActivity.add(entry);
    activity[projectKey] = projectActivity;

    await _saveActivity(activity);
    return entry;
  }

  @override
  Future<List<ActivityEntry>> addBatch({
    required String projectKey,
    required String displayId,
    required List<Map<String, String?>> entries,
    required String userUid,
    required String userName,
  }) async {
    final activity = await _loadActivity();
    final projectActivity = activity[projectKey] ?? [];
    final result = <ActivityEntry>[];
    final now = DateTime.now();

    for (final e in entries) {
      final entry = ActivityEntry(
        id: _uuid.v4(),
        projectKey: projectKey,
        displayId: displayId,
        action: e['action']!,
        field: e['field'],
        previousValue: e['previousValue'],
        nextValue: e['nextValue'],
        userUid: userUid,
        userName: userName,
        timestamp: now,
      );

      projectActivity.add(entry);
      result.add(entry);
    }

    activity[projectKey] = projectActivity;
    await _saveActivity(activity);

    return result;
  }

  void dispose() {
    _activityController.close();
  }
}
