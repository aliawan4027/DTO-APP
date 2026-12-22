import '../models/activity_entry.dart';

/// Abstract repository for activity log (append-only)
abstract class ActivityRepository {
  /// Watch all activity entries for a project
  Stream<List<ActivityEntry>> watchActivity(String projectKey);

  /// Add a new activity entry
  Future<ActivityEntry> addEntry({
    required String projectKey,
    required String displayId,
    required String action,
    String? field,
    String? previousValue,
    String? nextValue,
    required String userUid,
    required String userName,
  });

  /// Add multiple entries in a batch (e.g., multiple field changes in one save)
  Future<List<ActivityEntry>> addBatch({
    required String projectKey,
    required String displayId,
    required List<Map<String, String?>> entries,
    required String userUid,
    required String userName,
  });
}
