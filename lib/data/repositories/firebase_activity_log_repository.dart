import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/activity_log.dart';
import 'activity_log_repository.dart';

/// Firebase implementation of ActivityLogRepository using Firestore
class FirebaseActivityLogRepository implements ActivityLogRepository {
  final FirebaseFirestore _firestore;
  final _uuid = const Uuid();

  static const String _logsCollection = 'activity_logs';

  bool get _pollWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  FirebaseActivityLogRepository(this._firestore);

  @override
  Future<List<ActivityLog>> getAllLogs() async {
    try {
      final snapshot = await _firestore
          .collection(_logsCollection)
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ActivityLog.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      print('Error getting all logs: $e');
      return [];
    }
  }

  @override
  Future<List<ActivityLog>> getLogsByUser(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_logsCollection)
          .where('userId', isEqualTo: userId)
          .get();

      final logs = snapshot.docs
          .map((doc) => ActivityLog.fromJson({...doc.data(), 'id': doc.id}))
          .toList();

      // Sort client-side to avoid composite index requirement
      logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return logs;
    } catch (e) {
      print('Error getting logs by user: $e');
      return [];
    }
  }

  @override
  Future<List<ActivityLog>> getLogsByProject(String projectKey) async {
    try {
      final snapshot = await _firestore
          .collection(_logsCollection)
          .where('projectKey', isEqualTo: projectKey)
          .get();

      final logs = snapshot.docs
          .map((doc) => ActivityLog.fromJson({...doc.data(), 'id': doc.id}))
          .toList();

      // Sort client-side to avoid composite index requirement
      logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return logs;
    } catch (e) {
      print('Error getting logs by project: $e');
      return [];
    }
  }

  @override
  Stream<List<ActivityLog>> watchLogsByProject(String projectKey) async* {
    if (!_pollWindows) {
      yield* _firestore
          .collection(_logsCollection)
          .where('projectKey', isEqualTo: projectKey)
          .snapshots()
          .map((snapshot) {
            final logs = snapshot.docs
                .map(
                  (doc) => ActivityLog.fromJson({...doc.data(), 'id': doc.id}),
                )
                .toList();
            logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            return logs;
          });
      return;
    }

    while (true) {
      yield await getLogsByProject(projectKey);
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<void> addLog(ActivityLog log) async {
    try {
      final logId = _uuid.v4();
      await _firestore.collection(_logsCollection).doc(logId).set({
        ...log.toJson(),
        'id': logId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error adding log: $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteLog(String id) async {
    try {
      await _firestore.collection(_logsCollection).doc(id).delete();
    } catch (e) {
      print('Error deleting log: $e');
      rethrow;
    }
  }

  @override
  Future<void> clearAllLogs() async {
    try {
      final batch = _firestore.batch();

      final docs = await _firestore.collection(_logsCollection).get();
      for (final doc in docs.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      print('Error clearing all logs: $e');
      rethrow;
    }
  }

  /// Stream of all activity logs (for real-time updates)
  Stream<List<ActivityLog>> watchAllLogs() async* {
    if (!_pollWindows) {
      yield* _firestore
          .collection(_logsCollection)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => ActivityLog.fromJson({...doc.data(), 'id': doc.id}),
                )
                .toList(),
          );
      return;
    }

    while (true) {
      yield await getAllLogs();
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  /// Stream of activity logs for a specific user
  Stream<List<ActivityLog>> watchLogsByUser(String userId) async* {
    if (!_pollWindows) {
      yield* _firestore
          .collection(_logsCollection)
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
            final logs = snapshot.docs
                .map(
                  (doc) => ActivityLog.fromJson({...doc.data(), 'id': doc.id}),
                )
                .toList();
            logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            return logs;
          });
      return;
    }

    while (true) {
      yield await getLogsByUser(userId);
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }
}
