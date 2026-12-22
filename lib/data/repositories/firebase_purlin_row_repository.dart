import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/purlin/purlin_row.dart';
import 'purlin_row_repository.dart';

/// Firebase implementation of PurlinRowRepository
/// Stores purlin data in Firestore for real-time multi-user sync
class FirebasePurlinRowRepository implements PurlinRowRepository {
  final FirebaseFirestore _firestore;

  FirebasePurlinRowRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Collection path for purlin rows
  String _rowsPath(String projectKey) => 'projects/$projectKey/purlin_rows';

  @override
  Stream<List<PurlinRow>> watchProjectRows(String projectKey) async* {
    final query = _firestore
        .collection(_rowsPath(projectKey))
        .orderBy('createdAt', descending: false);
    List<PurlinRow> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs.map((doc) {
          final data = doc.data();
          return PurlinRow.fromMap({
            ...data,
            'id': doc.id,
            'createdAt':
                (data['createdAt'] as Timestamp?)?.toDate().toIso8601String() ??
                DateTime.now().toIso8601String(),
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
        debugPrint('Error polling purlin rows: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<void> saveEntry({
    required String projectKey,
    required List<PurlinRow> rows,
    required String userUid,
  }) async {
    final batch = _firestore.batch();
    final timestamp = DateTime.now();

    for (final row in rows) {
      final updatedRow = row.copyWith(
        projectKey: projectKey,
        createdBy: userUid,
        updatedBy: userUid,
        createdAt: row.createdAt,
        updatedAt: timestamp,
      );

      // Convert to Firestore format with Timestamps
      final rowMap = updatedRow.toMap();
      rowMap['createdAt'] = Timestamp.fromDate(updatedRow.createdAt);
      rowMap['updatedAt'] = Timestamp.fromDate(timestamp);

      final docRef = _firestore
          .collection(_rowsPath(projectKey))
          .doc(updatedRow.id);

      batch.set(docRef, rowMap);
    }

    await batch.commit();
  }

  @override
  Future<void> updateRow({
    required PurlinRow before,
    required PurlinRow after,
    required String userUid,
  }) async {
    final timestamp = DateTime.now();
    final updatedRow = after.copyWith(updatedAt: timestamp, updatedBy: userUid);

    // Convert to Firestore format with Timestamps
    final rowMap = updatedRow.toMap();
    rowMap['createdAt'] = Timestamp.fromDate(updatedRow.createdAt);
    rowMap['updatedAt'] = Timestamp.fromDate(timestamp);

    await _firestore
        .collection(_rowsPath(before.projectKey))
        .doc(updatedRow.id)
        .set(rowMap);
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
  Future<void> deleteEntry({
    required String projectKey,
    required String entryId,
    required String userUid,
  }) async {
    // Query all rows with this entryId
    final snapshot = await _firestore
        .collection(_rowsPath(projectKey))
        .where('entryId', isEqualTo: entryId)
        .get();

    // Delete in batch
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}
