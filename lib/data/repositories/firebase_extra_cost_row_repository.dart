import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/extra_cost/extra_cost_row.dart';
import 'extra_cost_row_repository.dart';

/// Stores extra cost lines under the project so calculator, summary and export
/// screens all read the same Firebase data.
class FirebaseExtraCostRowRepository implements ExtraCostRowRepository {
  final FirebaseFirestore _firestore;

  FirebaseExtraCostRowRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _rows(String projectKey) =>
      _firestore
          .collection('projects')
          .doc(projectKey)
          .collection('extra_cost_rows');

  @override
  Stream<List<ExtraCostRow>> watchRows(String projectKey) async* {
    final query = _rows(projectKey);
    List<ExtraCostRow> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs.map((doc) => _fromDocument(doc.id, doc.data())).toList();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map(parse);
      return;
    }
    while (true) {
      try {
        yield parse(await query.get());
      } catch (error) {
        debugPrint('Error polling extra cost rows: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<List<ExtraCostRow>> getRows({required String projectKey}) async {
    final snapshot = await _rows(projectKey).get();
    return snapshot.docs
        .map((doc) => _fromDocument(doc.id, doc.data()))
        .toList();
  }

  ExtraCostRow _fromDocument(String id, Map<String, dynamic> data) {
    DateTime timestamp(dynamic value) => value is Timestamp
        ? value.toDate()
        : DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    return ExtraCostRow.fromMap({
      ...data,
      'id': id,
      'createdAt': timestamp(data['createdAt']).toIso8601String(),
      'updatedAt': timestamp(data['updatedAt']).toIso8601String(),
    });
  }

  Map<String, dynamic> _toDocument(ExtraCostRow row) => {
    ...row.toJson(),
    'createdAt': Timestamp.fromDate(row.createdAt),
    'updatedAt': Timestamp.fromDate(row.updatedAt),
  };

  @override
  Future<void> saveRows({
    required String projectKey,
    required String entryId,
    required List<ExtraCostRow> rows,
    required String userUid,
  }) async {
    final batch = _firestore.batch();
    final now = DateTime.now();
    for (final row in rows) {
      final saved = row.copyWith(
        projectKey: projectKey,
        entryId: entryId,
        updatedAt: now,
      );
      batch.set(_rows(projectKey).doc(saved.id), _toDocument(saved));
    }
    await batch.commit();
  }

  @override
  Future<void> updateRow({
    required ExtraCostRow before,
    required ExtraCostRow after,
    required String userUid,
  }) async {
    final updated = after.copyWith(updatedAt: DateTime.now());
    await _rows(before.projectKey).doc(updated.id).set(_toDocument(updated));
  }

  @override
  Future<void> deleteRow({
    required String projectKey,
    required String entryId,
    required String rowId,
    required String userUid,
  }) => _rows(projectKey).doc(rowId).delete();

  @override
  Future<void> deleteEntry({
    required String projectKey,
    required String entryId,
    required String userUid,
  }) async {
    final snapshot = await _rows(
      projectKey,
    ).where('entryId', isEqualTo: entryId).get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
