import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/project_comment.dart';
import 'comment_repository.dart';

class FirebaseCommentRepository implements CommentRepository {
  final FirebaseFirestore _firestore;
  final Uuid _uuid = const Uuid();

  FirebaseCommentRepository(this._firestore);

  CollectionReference<Map<String, dynamic>> _comments(String projectKey) =>
      _firestore.collection('projects').doc(projectKey).collection('comments');

  ProjectComment _fromDocument(
    String projectKey,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final createdAt = data['createdAt'];
    return ProjectComment(
      id: doc.id,
      projectKey: projectKey,
      userUid: data['userUid'] as String? ?? '',
      userName: data['userName'] as String? ?? 'Unknown user',
      text: data['text'] as String? ?? '',
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.tryParse(createdAt?.toString() ?? '') ?? DateTime.now(),
    );
  }

  @override
  Stream<List<ProjectComment>> watchComments(String projectKey) async* {
    final query = _comments(projectKey).orderBy('createdAt');
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map(
        (snapshot) =>
            snapshot.docs.map((doc) => _fromDocument(projectKey, doc)).toList(),
      );
      return;
    }
    while (true) {
      try {
        final snapshot = await query.get();
        yield snapshot.docs
            .map((doc) => _fromDocument(projectKey, doc))
            .toList();
      } catch (error) {
        debugPrint('Error polling project comments: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Stream<int> watchCommentCount(String projectKey) async* {
    final query = _comments(projectKey);
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      yield* query.snapshots().map((snapshot) => snapshot.size);
      return;
    }
    while (true) {
      try {
        yield (await query.get()).size;
      } catch (error) {
        debugPrint('Error polling project comment count: $error');
      }
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<ProjectComment> addComment({
    required String projectKey,
    required String userUid,
    required String userName,
    required String text,
  }) async {
    final id = _uuid.v4();
    final createdAt = DateTime.now();
    final comment = ProjectComment(
      id: id,
      projectKey: projectKey,
      userUid: userUid,
      userName: userName,
      text: text,
      createdAt: createdAt,
    );
    await _comments(projectKey).doc(id).set({
      ...comment.toJson(),
      'createdAt': Timestamp.fromDate(createdAt),
    });
    return comment;
  }

  @override
  Future<void> deleteComment(String id) async {
    final matches = await _firestore.collectionGroup('comments').get();
    for (final doc in matches.docs) {
      if (doc.id == id) await doc.reference.delete();
    }
  }
}
