import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project_revision.dart';
import 'revision_repository.dart';

/// Stores revision metadata and calculator snapshots in Firestore.
class FirebaseRevisionRepository implements RevisionRepository {
  final FirebaseFirestore _firestore;

  static const _snapshotCollections = [
    'steel_rows',
    'steel_entries',
    'purlin_rows',
    'additional_item_rows',
    'extra_cost_rows',
  ];

  FirebaseRevisionRepository(this._firestore);

  CollectionReference<Map<String, dynamic>> _revisions(String projectKey) =>
      _firestore.collection('projects').doc(projectKey).collection('revisions');

  @override
  Future<List<ProjectRevision>> listRevisions(String projectKey) async {
    // Read known revision document IDs directly. A collection snapshot here
    // starts a Windows Firestore listener that can fail on a native worker
    // thread in affected cloud_firestore versions.
    final revisions = <ProjectRevision>[];
    for (var code = 65; code <= 90; code++) {
      final letter = String.fromCharCode(code);
      final doc = await _revisions(projectKey).doc(letter).get();
      // Revisions are allocated sequentially (A, B, C...), so the first
      // missing document ends the list and avoids 26 unnecessary round trips.
      if (!doc.exists || doc.data() == null) break;
      revisions.add(ProjectRevision.fromJson({...doc.data()!, 'id': doc.id}));
    }
    revisions.sort((a, b) => a.revision.compareTo(b.revision));
    return revisions;
  }

  @override
  Future<ProjectRevision?> getRevision(
    String projectKey,
    String revision,
  ) async {
    final queryDoc = await _revisions(projectKey).doc(revision).get();
    if (!queryDoc.exists || queryDoc.data() == null) return null;
    // Load snapshot rows from subcollections. Document snapshots do not carry
    // the concrete query type used by _fromDoc, so assemble the same structure.
    final base = ProjectRevision.fromJson({
      ...queryDoc.data()!,
      'id': queryDoc.id,
    });
    final collections = <String, dynamic>{};
    for (final name in _snapshotCollections) {
      final rows = await _revisions(
        projectKey,
      ).doc(revision).collection('snapshot_$name').get();
      collections[name] = rows.docs
          .map((row) => <String, dynamic>{'id': row.id, 'data': row.data()})
          .toList();
    }
    return base.copyWith(
      snapshot: {
        ...base.snapshot,
        'collections': base.snapshot['collections'] ?? collections,
      },
    );
  }

  @override
  Future<Map<String, dynamic>> captureSnapshot({
    required String projectKey,
    required Map<String, dynamic> projectData,
  }) async {
    const collectionNames = [
      'steel_rows',
      'steel_entries',
      'purlin_rows',
      'additional_item_rows',
      'extra_cost_rows',
    ];
    final collections = <String, dynamic>{};
    for (final name in collectionNames) {
      final docs = await _firestore
          .collection('projects')
          .doc(projectKey)
          .collection(name)
          .get();
      collections[name] = docs.docs
          .map((doc) => <String, dynamic>{'id': doc.id, 'data': doc.data()})
          .toList();
    }
    return {'project': projectData, 'collections': collections};
  }

  @override
  Future<void> restoreSnapshot(
    String projectKey,
    Map<String, dynamic> snapshot,
  ) async {
    final collections = Map<String, dynamic>.from(
      snapshot['collections'] as Map? ?? const {},
    );
    for (final entry in collections.entries) {
      final collection = _firestore
          .collection('projects')
          .doc(projectKey)
          .collection(entry.key);
      final existing = await collection.get();
      final desired = (entry.value as List? ?? const [])
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();

      final operations =
          <
            ({
              DocumentReference<Map<String, dynamic>> ref,
              Map<String, dynamic>? data,
            })
          >[];
      for (final doc in existing.docs) {
        operations.add((ref: doc.reference, data: null));
      }
      for (final row in desired) {
        final id = row['id'] as String?;
        final data = Map<String, dynamic>.from(row['data'] as Map? ?? const {});
        if (id != null && id.isNotEmpty) {
          operations.add((ref: collection.doc(id), data: data));
        }
      }

      for (var start = 0; start < operations.length; start += 400) {
        final batch = _firestore.batch();
        final end = (start + 400).clamp(0, operations.length).toInt();
        for (final operation in operations.sublist(start, end)) {
          if (operation.data == null) {
            batch.delete(operation.ref);
          } else {
            batch.set(operation.ref, operation.data!);
          }
        }
        await batch.commit();
      }
    }
  }

  @override
  Future<ProjectRevision> createRevision({
    required String projectKey,
    required String revision,
    required String displayId,
    required String editedBy,
    required String editorName,
    required double localPrice,
    required double osPrice,
    required double hrs,
    required double crs,
    required double ratePerTon,
    required double zp,
    required double hdg,
    required Map<String, dynamic> changes,
    required Map<String, dynamic> snapshot,
  }) async {
    final collection = _revisions(projectKey);
    final batch = _firestore.batch();
    final id = revision;
    final savedAt = DateTime.now();
    final projectSnapshot = snapshot['project'];
    final created = ProjectRevision(
      id: id,
      projectKey: projectKey,
      revision: revision,
      displayId: displayId,
      isCurrent: false,
      savedAt: savedAt,
      editedBy: editedBy,
      editorName: editorName,
      localPrice: localPrice,
      osPrice: osPrice,
      hrs: hrs,
      crs: crs,
      ratePerTon: ratePerTon,
      zp: zp,
      hdg: hdg,
      changes: changes,
      snapshot: {'project': projectSnapshot},
    );
    batch.set(collection.doc(id), {
      ...created.toJson(),
      'savedAt': Timestamp.fromDate(savedAt),
    });
    final collections = Map<String, dynamic>.from(
      snapshot['collections'] as Map? ?? const {},
    );
    for (final name in _snapshotCollections) {
      final rows = (collections[name] as List? ?? const [])
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      for (var start = 0; start < rows.length; start += 400) {
        final snapshotBatch = _firestore.batch();
        final end = (start + 400).clamp(0, rows.length).toInt();
        for (final row in rows.sublist(start, end)) {
          final rowId = row['id'] as String?;
          if (rowId == null || rowId.isEmpty) continue;
          final rowData = Map<String, dynamic>.from(
            row['data'] as Map? ?? const {},
          );
          snapshotBatch.set(
            collection.doc(id).collection('snapshot_$name').doc(rowId),
            rowData,
          );
        }
        await snapshotBatch.commit();
      }
    }
    // Publish the revision only after every calculator snapshot row has been
    // stored, so listeners can never accept a partially written revision.
    await batch.commit();
    return created;
  }

  @override
  Future<void> setAcceptedRevision(String projectKey, String revision) async {
    final existing = await listRevisions(projectKey);
    final batch = _firestore.batch();
    for (final entry in existing) {
      batch.update(_revisions(projectKey).doc(entry.revision), {
        'isCurrent': entry.revision == revision,
      });
    }
    await batch.commit();
  }

  @override
  String getNextRevision(String current) {
    final normalized = current.trim().toUpperCase();
    if (normalized.isEmpty) return 'A';
    if (normalized.length == 1 && normalized.codeUnitAt(0) < 90) {
      return String.fromCharCode(normalized.codeUnitAt(0) + 1);
    }
    throw StateError('Project revisions are limited to A through Z.');
  }
}
