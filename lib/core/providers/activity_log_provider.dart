import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/activity_log.dart';
import '../../data/repositories/firebase_activity_log_repository.dart';
import 'auth_provider.dart';

/// Activity log repository provider
/// Now uses Firebase for real-time synchronization across devices
final activityLogRepositoryProvider = Provider<FirebaseActivityLogRepository>((
  ref,
) {
  return FirebaseActivityLogRepository(FirebaseFirestore.instance);
});

/// Get all activity logs (Future-based with caching)
final allActivityLogsProvider = FutureProvider<List<ActivityLog>>((ref) async {
  final repository = ref.watch(activityLogRepositoryProvider);
  return repository.getAllLogs();
});

/// Stream all activity logs (real-time updates)
final allActivityLogsStreamProvider = StreamProvider<List<ActivityLog>>((ref) {
  final repository = ref.watch(activityLogRepositoryProvider);
  return repository.watchAllLogs();
});

/// Get activity logs for specific user (Future-based)
final userActivityLogsProvider =
    FutureProvider.family<List<ActivityLog>, String>((ref, userId) async {
      final repository = ref.watch(activityLogRepositoryProvider);
      return repository.getLogsByUser(userId);
    });

/// Stream activity logs for specific user (real-time)
final userActivityLogsStreamProvider =
    StreamProvider.family<List<ActivityLog>, String>((ref, userId) {
      final repository = ref.watch(activityLogRepositoryProvider);
      return repository.watchLogsByUser(userId);
    });

/// Get activity logs for specific project
final projectActivityLogsProvider =
    FutureProvider.family<List<ActivityLog>, String>((ref, projectKey) async {
      final repository = ref.watch(activityLogRepositoryProvider);
      return repository.getLogsByProject(projectKey);
    });

/// Controller for managing activity logs
final activityLogControllerProvider =
    StateNotifierProvider<ActivityLogController, AsyncValue<void>>((ref) {
      return ActivityLogController(ref);
    });

class ActivityLogController extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;

  ActivityLogController(this._ref) : super(const AsyncValue.data(null));

  /// Log a user action
  Future<void> logAction({
    required ActivityAction action,
    required String description,
    String? projectKey,
    String? projectName,
    String? targetUserId,
    String? targetUserName,
    Map<String, dynamic>? changes,
    String? ipAddress,
    String? deviceInfo,
    String? status,
  }) async {
    state = const AsyncValue.loading();
    try {
      final currentUser = _ref.read(currentUserProvider).value;
      if (currentUser == null) {
        throw Exception('No user logged in');
      }

      final repository = _ref.read(activityLogRepositoryProvider);

      final log = ActivityLog(
        id: const Uuid().v4(),
        userId: currentUser.id,
        userName: currentUser.username,
        action: action,
        timestamp: DateTime.now(),
        projectKey: projectKey,
        projectName: projectName,
        targetUserId: targetUserId,
        targetUserName: targetUserName,
        description: description,
        changes: changes,
        ipAddress: ipAddress,
        deviceInfo: deviceInfo,
        status: status ?? 'Success',
      );

      await repository.addLog(log);

      // Invalidate Future-based caches
      _ref.invalidate(allActivityLogsProvider);
      _ref.invalidate(userActivityLogsProvider);

      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Delete a log entry
  Future<void> deleteLog(String logId) async {
    state = const AsyncValue.loading();
    try {
      final repository = _ref.read(activityLogRepositoryProvider);
      await repository.deleteLog(logId);

      // Invalidate Future-based caches
      _ref.invalidate(allActivityLogsProvider);

      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Clear all logs
  Future<void> clearAllLogs() async {
    state = const AsyncValue.loading();
    try {
      final repository = _ref.read(activityLogRepositoryProvider);
      await repository.clearAllLogs();

      // Invalidate Future-based caches
      _ref.invalidate(allActivityLogsProvider);

      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
}
