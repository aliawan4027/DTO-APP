import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/repositories/comment_repository.dart';
import '../../data/repositories/firebase_comment_repository.dart';
import '../../data/repositories/revision_repository.dart';
import '../../data/repositories/firebase_revision_repository.dart';

/// Project updates are shared live through Firebase.
final commentRepositoryProvider = Provider<CommentRepository>((ref) {
  return FirebaseCommentRepository(FirebaseFirestore.instance);
});

/// Project revision snapshots are stored in Firebase.
final revisionRepositoryProvider = Provider<RevisionRepository>((ref) {
  return FirebaseRevisionRepository(FirebaseFirestore.instance);
});
