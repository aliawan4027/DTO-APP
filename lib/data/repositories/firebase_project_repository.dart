import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/project.dart';
import 'project_repository.dart';

/// Firebase implementation of ProjectRepository using Firestore
class FirebaseProjectRepository implements ProjectRepository {
  final FirebaseFirestore _firestore;
  final _uuid = const Uuid();

  static const String _projectsCollection = 'projects';
  static const String _counterCollection = '_counters';
  static const String _projectCounterDoc = 'project_id_counter';

  FirebaseProjectRepository(this._firestore);

  Project _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
      Project.fromJson({...doc.data(), 'id': doc.data()['id'] ?? doc.id});

  @override
  Future<List<Project>> listProjects() async {
    try {
      final snapshot = await _firestore
          .collection(_projectsCollection)
          .orderBy('updatedAt', descending: true)
          .get();

      return snapshot.docs.map(_fromDoc).toList();
    } catch (e) {
      print('Error listing projects: $e');
      return [];
    }
  }

  @override
  Future<Project?> getProjectById(String id) async {
    try {
      final doc = await _firestore
          .collection(_projectsCollection)
          .doc(id)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        return Project.fromJson({...data, 'id': data['id'] ?? doc.id});
      }
      final matches = await _firestore
          .collection(_projectsCollection)
          .where('id', isEqualTo: id)
          .limit(1)
          .get();
      return matches.docs.isEmpty ? null : _fromDoc(matches.docs.first);
    } catch (e) {
      print('Error getting project by ID: $e');
      return null;
    }
  }

  @override
  Future<Project?> getProjectByKey(String projectKey) async {
    try {
      final snapshot = await _firestore
          .collection(_projectsCollection)
          .where('projectKey', isEqualTo: projectKey)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final data = snapshot.docs.first.data();
      return Project.fromJson({
        ...data,
        'id': data['id'] ?? snapshot.docs.first.id,
      });
    } catch (e) {
      print('Error getting project by key: $e');
      return null;
    }
  }

  @override
  Future<Project> createProject(Project project) async {
    try {
      // Ensure projectKey exists
      final projectToSave = project.projectKey == null
          ? project.copyWith(projectKey: _uuid.v4())
          : project;

      await _firestore
          .collection(_projectsCollection)
          .doc(projectToSave.id)
          .set(projectToSave.toJson());

      return projectToSave;
    } catch (e) {
      print('Error creating project: $e');
      rethrow;
    }
  }

  @override
  Future<Project> updateProject(Project project) async {
    try {
      final projectRef = await _projectReference(project);
      await projectRef.set(project.toJson());

      return project;
    } catch (e) {
      print('Error updating project: $e');
      rethrow;
    }
  }

  @override
  Future<Project> updateProjectWithVersion({
    required Project before,
    required Project after,
    required String userUid,
  }) async {
    try {
      final docRef = await _projectReference(before);

      Project makeUpdated(Project current) => after.copyWith(
        version: (current.version ?? 0) + 1,
        updatedBy: userUid,
        updatedAt: DateTime.now(),
      );

      // Firestore Windows transactions have caused the native channel thread
      // failure reported by the desktop app. A direct read followed by a write
      // keeps the same version check without invoking the transaction callback.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        final snapshot = await docRef.get();
        if (!snapshot.exists || snapshot.data() == null) {
          throw Exception('Project not found');
        }
        final data = snapshot.data()!;
        final current = Project.fromJson({
          ...data,
          'id': data['id'] ?? snapshot.id,
        });
        if (current.version != null &&
            before.version != null &&
            current.version != before.version) {
          throw Exception(
            'Version conflict: project was modified by another user',
          );
        }
        final updated = makeUpdated(current);
        await docRef.set(updated.toJson());
        return updated;
      }

      return await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);

        if (!snapshot.exists) {
          throw Exception('Project not found');
        }

        final currentData = snapshot.data()!;
        final current = Project.fromJson({
          ...currentData,
          'id': currentData['id'] ?? snapshot.id,
        });

        // Check version conflict
        if (current.version != null &&
            before.version != null &&
            current.version != before.version) {
          throw Exception(
            'Version conflict: project was modified by another user',
          );
        }

        // Increment version and set metadata
        final updated = makeUpdated(current);

        transaction.set(docRef, updated.toJson());

        return updated;
      });
    } catch (e) {
      print('Error updating project with version: $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteProject(String id) async {
    try {
      final project = await getProjectById(id);
      if (project == null) return;
      final projectRef = await _projectReference(project);

      final refsToDelete = <DocumentReference<Map<String, dynamic>>>[
        projectRef,
      ];
      const subcollections = [
        'comments',
        'revisions',
        'files',
        'activity',
        'steel_rows',
        'steel_entries',
        'purlin_rows',
        'additional_item_rows',
        'extra_cost_rows',
      ];

      for (final subcollection in subcollections) {
        final docs = await projectRef.collection(subcollection).get();
        refsToDelete.addAll(docs.docs.map((doc) => doc.reference));

        if (subcollection == 'revisions') {
          for (final revision in docs.docs) {
            for (final snapshotCollection in [
              'steel_rows',
              'steel_entries',
              'purlin_rows',
              'additional_item_rows',
              'extra_cost_rows',
            ]) {
              final snapshotRows = await revision.reference
                  .collection('snapshot_$snapshotCollection')
                  .get();
              refsToDelete.addAll(
                snapshotRows.docs.map((doc) => doc.reference),
              );
            }
          }
        }
      }

      for (var start = 0; start < refsToDelete.length; start += 400) {
        final batch = _firestore.batch();
        final end = (start + 400).clamp(0, refsToDelete.length).toInt();
        for (final reference in refsToDelete.sublist(start, end)) {
          batch.delete(reference);
        }
        await batch.commit();
      }
    } catch (e) {
      print('Error deleting project: $e');
      rethrow;
    }
  }

  @override
  Future<String> generateProjectId(DateTime assignedOn) async {
    try {
      return await _firestore.runTransaction((transaction) async {
        final counterRef = _firestore
            .collection(_counterCollection)
            .doc(_projectCounterDoc);

        final counterDoc = await transaction.get(counterRef);

        final year = assignedOn.year % 100; // Last 2 digits
        final yearKey = 'year_$year';

        int counter = 0;
        if (counterDoc.exists) {
          counter = counterDoc.data()?[yearKey] as int? ?? 0;
        }

        counter++;

        // Update counter atomically
        if (counterDoc.exists) {
          transaction.update(counterRef, {yearKey: counter});
        } else {
          transaction.set(counterRef, {yearKey: counter});
        }

        // Format: PW + YY + NNN + -A
        final counterStr = counter.toString().padLeft(3, '0');
        return 'PW$year$counterStr-A';
      });
    } catch (e) {
      print('Error generating project ID: $e');
      rethrow;
    }
  }

  @override
  Stream<List<Project>> watchProjects() async* {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* _firestore
          .collection(_projectsCollection)
          .orderBy('updatedAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs.map(_fromDoc).toList());
      return;
    }

    // Firestore's Windows snapshot listener can dispatch native events from a
    // worker thread. Direct reads avoid that channel path; local edits also
    // invalidate Riverpod providers for an immediate refresh.
    while (true) {
      try {
        yield await listProjects();
      } catch (e) {
        print('Error polling projects: $e');
        yield const <Project>[];
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Stream<Project?> watchProjectByKey(String projectKey) async* {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* _firestore
          .collection(_projectsCollection)
          .where('projectKey', isEqualTo: projectKey)
          .limit(1)
          .snapshots()
          .map(
            (snapshot) =>
                snapshot.docs.isEmpty ? null : _fromDoc(snapshot.docs.first),
          );
      return;
    }

    while (true) {
      try {
        yield await getProjectByKey(projectKey);
      } catch (e) {
        print('Error polling project $projectKey: $e');
        yield null;
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<List<Project>> listProjectsPaged({
    int limit = 50,
    String? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection(_projectsCollection)
          .orderBy('updatedAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        try {
          final lastDoc = await _firestore
              .collection(_projectsCollection)
              .doc(startAfter)
              .get();

          if (lastDoc.exists) {
            query = query.startAfterDocument(lastDoc);
          }
        } catch (e) {
          print('Error getting start document: $e');
        }
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final docData = doc.data() as Map<String, dynamic>;
        return Project.fromJson({...docData, 'id': docData['id'] ?? doc.id});
      }).toList();
    } catch (e) {
      print('Error listing projects paged: $e');
      return [];
    }
  }

  Future<DocumentReference<Map<String, dynamic>>> _projectReference(
    Project project,
  ) async {
    final key = project.projectKey;
    if (key != null && key.isNotEmpty) {
      final matches = await _firestore
          .collection(_projectsCollection)
          .where('projectKey', isEqualTo: key)
          .limit(1)
          .get();
      if (matches.docs.isNotEmpty) return matches.docs.first.reference;
    }
    return _firestore.collection(_projectsCollection).doc(project.id);
  }
}
