import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/steel/steel_section.dart';
import 'steel_section_repository.dart';

/// Firebase implementation of SteelSectionRepository
/// Syncs steel sections across all users in real-time
class FirebaseSteelSectionRepository implements SteelSectionRepository {
  final FirebaseFirestore _firestore;
  final String _collectionPath = 'steel_sections';

  FirebaseSteelSectionRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<SteelSection>> watchAll() async* {
    final query = _firestore.collection(_collectionPath).orderBy('designation');
    List<SteelSection> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs
            .map(
              (doc) =>
                  SteelSection.fromMap({...doc.data(), 'designation': doc.id}),
            )
            .toList();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map(parse);
      return;
    }
    while (true) {
      try {
        yield parse(await query.get());
      } catch (error) {
        debugPrint('Error polling steel sections: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<SteelSection?> getByDesignation(String designation) async {
    try {
      final doc = await _firestore
          .collection(_collectionPath)
          .doc(designation)
          .get();

      if (!doc.exists) return null;

      return SteelSection.fromMap({...doc.data()!, 'designation': doc.id});
    } catch (e) {
      print('Error getting steel section: $e');
      return null;
    }
  }

  @override
  Future<void> upsert(SteelSection section) async {
    try {
      await _firestore
          .collection(_collectionPath)
          .doc(section.designation)
          .set(section.toMap(), SetOptions(merge: true));
    } catch (e) {
      print('Error upserting steel section: $e');
      rethrow;
    }
  }

  @override
  Future<void> delete(String designation) async {
    try {
      await _firestore.collection(_collectionPath).doc(designation).delete();
    } catch (e) {
      print('Error deleting steel section: $e');
      rethrow;
    }
  }
}
