import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/additional_item/additional_item_row.dart';
import 'additional_item_row_repository.dart';

/// Firebase implementation of AdditionalItemRowRepository
/// Stores additional item data in Firestore for real-time multi-user sync
class FirebaseAdditionalItemRowRepository
    implements AdditionalItemRowRepository {
  final FirebaseFirestore _firestore;

  FirebaseAdditionalItemRowRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Collection path for additional item rows
  String _rowsPath(String projectKey) =>
      'projects/$projectKey/additional_item_rows';

  @override
  Stream<List<AdditionalItemRow>> watchRows(String projectKey) async* {
    final query = _firestore
        .collection(_rowsPath(projectKey))
        .orderBy('createdAt', descending: false);
    List<AdditionalItemRow> parse(
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) => snapshot.docs.map((doc) {
      final data = doc.data();
      return AdditionalItemRow.fromMap({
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
        debugPrint('Error polling additional item rows: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<void> saveRows({
    required String projectKey,
    required String entryId,
    required List<AdditionalItemRow> rows,
    required String userUid,
  }) async {
    final batch = _firestore.batch();
    final timestamp = DateTime.now();

    for (final row in rows) {
      final updatedRow = row.copyWith(
        projectKey: projectKey,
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
    required AdditionalItemRow before,
    required AdditionalItemRow after,
    required String userUid,
  }) async {
    final timestamp = DateTime.now();
    final updatedRow = after.copyWith(updatedAt: timestamp);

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
