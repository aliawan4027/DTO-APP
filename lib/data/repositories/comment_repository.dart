import '../models/project_comment.dart';

/// Abstract repository for project comments/updates
abstract class CommentRepository {
  /// Watch all comments for a project (stream updates)
  Stream<List<ProjectComment>> watchComments(String projectKey);

  /// Get comment count for a project
  Stream<int> watchCommentCount(String projectKey);

  /// Add a new comment
  Future<ProjectComment> addComment({
    required String projectKey,
    required String userUid,
    required String userName,
    required String text,
  });

  /// Delete a comment
  Future<void> deleteComment(String id);
}
