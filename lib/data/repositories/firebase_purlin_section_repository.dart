import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/purlins/purlin_section.dart';

class FirebasePurlinSectionRepository {
  final FirebaseFirestore _firestore;
  static const String _collection = 'purlin_sections';

  FirebasePurlinSectionRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get all purlin sections
  Stream<List<PurlinSection>> watchAll() async* {
    final query = _firestore.collection(_collection);
    List<PurlinSection> parse(QuerySnapshot<Map<String, dynamic>> snapshot) {
      final sections = snapshot.docs
          .map((doc) => PurlinSection.fromFirestore(doc))
          .toList();
      sections.sort((a, b) {
        final sortBaseCompare = a.sortBase.compareTo(b.sortBase);
        if (sortBaseCompare != 0) return sortBaseCompare;
        return a.section.compareTo(b.section);
      });
      return sections;
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map(parse);
      return;
    }
    while (true) {
      try {
        yield parse(await query.get());
      } catch (error) {
        debugPrint('Purlin sections polling error: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  /// Get a single purlin section by ID
  Future<PurlinSection?> getById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    if (!doc.exists) return null;
    return PurlinSection.fromFirestore(doc);
  }

  /// Add a new purlin section
  Future<String> add(PurlinSection section) async {
    final now = DateTime.now();
    final data = section.copyWith(createdAt: now, updatedAt: now).toFirestore();

    final docRef = await _firestore.collection(_collection).add(data);
    return docRef.id;
  }

  /// Update an existing purlin section
  Future<void> update(String id, PurlinSection section) async {
    final data = section.copyWith(updatedAt: DateTime.now()).toFirestore();

    await _firestore.collection(_collection).doc(id).update(data);
  }

  /// Delete a purlin section
  Future<void> delete(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }

  /// Batch import purlin sections
  Future<void> batchImport(List<PurlinSection> sections) async {
    final batch = _firestore.batch();
    final now = DateTime.now();

    for (final section in sections) {
      final docRef = _firestore.collection(_collection).doc();
      final data = section
          .copyWith(id: docRef.id, createdAt: now, updatedAt: now)
          .toFirestore();
      batch.set(docRef, data);
    }

    await batch.commit();
  }

  /// Delete all purlin sections
  Future<void> deleteAll() async {
    final snapshot = await _firestore.collection(_collection).get();
    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}
