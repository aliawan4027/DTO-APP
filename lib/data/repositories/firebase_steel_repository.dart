import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/steel/steel_entry.dart';
import '../../domain/steel/steel_row.dart';
import 'steel_repository.dart';

/// Firebase implementation of SteelRepository
/// Stores steel tonnage data in Firestore for real-time multi-user sync
class FirebaseSteelRepository implements SteelRepository {
  final FirebaseFirestore _firestore;

  FirebaseSteelRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Collection path for steel entries
  String _entriesPath(String projectKey) =>
      'projects/$projectKey/steel_entries';

  /// Collection path for steel rows
  String _rowsPath(String projectKey) => 'projects/$projectKey/steel_rows';

  @override
  Stream<List<SteelEntry>> watchEntries(String projectKey) async* {
    final query = _firestore
        .collection(_entriesPath(projectKey))
        .orderBy('savedAt', descending: true);
    List<SteelEntry> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs.map((doc) {
          final data = doc.data();
          return SteelEntry.fromMap({
            ...data,
            'id': doc.id,
            'savedAt':
                (data['savedAt'] as Timestamp?)?.toDate().toIso8601String() ??
                DateTime.now().toIso8601String(),
          });
        }).toList();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map(parse);
      return;
    }
    while (true) {
      try {
        yield parse(await query.get());
      } catch (error) {
        debugPrint('Error polling steel entries: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Stream<List<SteelRow>> watchRows(String projectKey) async* {
    final query = _firestore
        .collection(_rowsPath(projectKey))
        .orderBy('updatedAt', descending: true);
    List<SteelRow> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs.map((doc) {
          final data = doc.data();
          return SteelRow.fromMap({
            ...data,
            'id': doc.id,
            'updatedAt':
                (data['updatedAt'] as Timestamp?)?.toDate().toIso8601String() ??
                DateTime.now().toIso8601String(),
          });
        }).toList();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map(parse);
      return;
    }
    while (true) {
      try {
        yield parse(await query.get());
      } catch (error) {
        debugPrint('Error polling steel rows: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<SteelEntry> saveEntry({
    required String projectKey,
    required List<SteelRow> rows,
    required String userUid,
  }) async {
    final timestamp = DateTime.now();
    final entryId = 'entry_${timestamp.millisecondsSinceEpoch}';

    // Create entry
    final entry = SteelEntry(
      id: entryId,
      projectKey: projectKey,
      savedAt: timestamp,
      savedBy: userUid,
      rowCount: rows.length,
      totalsSnapshot: {}, // Calculate totals if needed
    );

    // Convert entry to Firestore format with Timestamp
    final entryMap = entry.toMap();
    entryMap['savedAt'] = Timestamp.fromDate(timestamp);

    // Save entry
    await _firestore
        .collection(_entriesPath(projectKey))
        .doc(entryId)
        .set(entryMap);

    // Save rows in batch
    final batch = _firestore.batch();
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final updatedRow = row.copyWith(
        entryId: entryId,
        projectKey: projectKey,
        orderIndex: i,
        updatedAt: timestamp,
        updatedBy: userUid,
        version: 1,
      );

      // Convert row to Firestore format with Timestamp
      final rowMap = updatedRow.toMap();
      rowMap['updatedAt'] = Timestamp.fromDate(timestamp);

      final docRef = _firestore
          .collection(_rowsPath(projectKey))
          .doc(updatedRow.id);

      batch.set(docRef, rowMap);
    }

    await batch.commit();
    return entry;
  }

  @override
  Future<void> updateRow({
    required SteelRow before,
    required SteelRow after,
    required String userUid,
  }) async {
    final docRef = _firestore
        .collection(_rowsPath(before.projectKey))
        .doc(before.id);

    // Get current document for version check
    final doc = await docRef.get();
    if (!doc.exists) {
      throw ConcurrencyException('Row no longer exists');
    }

    final currentData = doc.data()!;
    final currentVersion = currentData['version'] as int? ?? 1;

    if (currentVersion != before.version) {
      throw ConcurrencyException(
        'Row was modified by another user. Expected version ${before.version}, found $currentVersion',
      );
    }

    final timestamp = DateTime.now();
    // Update with new version
    final updatedRow = after.copyWith(
      updatedAt: timestamp,
      updatedBy: userUid,
      version: currentVersion + 1,
    );

    // Convert to Firestore format with Timestamp
    final rowMap = updatedRow.toMap();
    rowMap['updatedAt'] = Timestamp.fromDate(timestamp);

    await docRef.set(rowMap);
  }

  @override
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  }) async {
    await _firestore.collection(_rowsPath(projectKey)).doc(rowId).delete();
  }

  @override
  Future<SteelRowPage> pageRows({
    String? projectKey,
    SteelPageCursor? cursor,
    int limit = 50,
    String? drawingRev,
    String? searchToken,
  }) async {
    // Note: This is a basic implementation
    // For production, you'd want more sophisticated pagination
    if (projectKey == null) {
      // Cannot paginate across all projects efficiently in Firestore
      return const SteelRowPage(rows: [], hasMore: false);
    }

    Query query = _firestore
        .collection(_rowsPath(projectKey))
        .orderBy('updatedAt', descending: true)
        .limit(limit + 1);

    if (cursor?.lastTimestamp != null) {
      query = query.startAfter([Timestamp.fromDate(cursor!.lastTimestamp!)]);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final hasMore = docs.length > limit;
    final rows = docs.take(limit).map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return SteelRow.fromMap({
        ...data,
        'id': doc.id,
        'updatedAt':
            (data['updatedAt'] as Timestamp?)?.toDate().toIso8601String() ??
            DateTime.now().toIso8601String(),
      });
    }).toList();

    SteelPageCursor? nextCursor;
    if (hasMore && rows.isNotEmpty) {
      final lastRow = rows.last;
      nextCursor = SteelPageCursor(
        lastRowId: lastRow.id,
        lastTimestamp: lastRow.updatedAt,
      );
    }

    return SteelRowPage(rows: rows, hasMore: hasMore, nextCursor: nextCursor);
  }
}
