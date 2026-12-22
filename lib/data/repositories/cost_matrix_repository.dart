import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/steel/cost_matrix.dart';

class CostMatrixRepository {
  final FirebaseFirestore _firestore;

  CostMatrixRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _document =>
      _firestore.collection('app_settings').doc('cost_matrix');

  Stream<CostMatrix> watch() async* {
    CostMatrix parse(DocumentSnapshot<Map<String, dynamic>> snapshot) {
      final data = snapshot.data();
      return data == null ? CostMatrix.defaults() : CostMatrix.fromMap(data);
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* _document.snapshots().map(parse);
      return;
    }
    while (true) {
      try {
        yield parse(await _document.get());
      } catch (error) {
        debugPrint('Error polling cost matrix: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  Future<void> save(CostMatrix matrix) => _document.set({
    ...matrix.toMap(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}
