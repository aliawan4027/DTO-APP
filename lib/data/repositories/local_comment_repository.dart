import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/project_comment.dart';
import 'comment_repository.dart';

/// Local implementation of CommentRepository
class LocalCommentRepository implements CommentRepository {
  static const String _commentsKey = 'project_comments';

  final _uuid = const Uuid();
  final _commentsController =
      StreamController<Map<String, List<ProjectComment>>>.broadcast();
  Map<String, List<ProjectComment>>? _cachedComments;

  Future<Map<String, List<ProjectComment>>> _loadComments() async {
    if (_cachedComments != null) {
      return Map.from(_cachedComments!);
    }

    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_commentsKey);

    if (json == null) {
      _cachedComments = {};
      return {};
    }

    final Map<String, dynamic> data = jsonDecode(json);
    final result = <String, List<ProjectComment>>{};

    for (final entry in data.entries) {
      result[entry.key] = (entry.value as List)
          .map((c) => ProjectComment.fromJson(c as Map<String, dynamic>))
          .toList();
    }

    _cachedComments = result;
    return Map.from(result);
  }

  Future<void> _saveComments(Map<String, List<ProjectComment>> comments) async {
    _cachedComments = comments;
    final prefs = await SharedPreferences.getInstance();

    final Map<String, dynamic> data = {};
    for (final entry in comments.entries) {
      data[entry.key] = entry.value.map((c) => c.toJson()).toList();
    }

    await prefs.setString(_commentsKey, jsonEncode(data));
    _commentsController.add(Map.from(comments));
  }

  @override
  Stream<List<ProjectComment>> watchComments(String projectKey) {
    _loadComments().then((comments) {
      _commentsController.add(comments);
    });

    return _commentsController.stream.map((allComments) {
      return allComments[projectKey] ?? [];
    });
  }

  @override
  Stream<int> watchCommentCount(String projectKey) {
    return watchComments(projectKey).map((comments) => comments.length);
  }

  @override
  Future<ProjectComment> addComment({
    required String projectKey,
    required String userUid,
    required String userName,
    required String text,
  }) async {
    final comments = await _loadComments();

    final comment = ProjectComment(
      id: _uuid.v4(),
      projectKey: projectKey,
      userUid: userUid,
      userName: userName,
      text: text,
      createdAt: DateTime.now(),
    );

    final projectComments = comments[projectKey] ?? [];
    projectComments.add(comment);
    comments[projectKey] = projectComments;

    await _saveComments(comments);
    return comment;
  }

  @override
  Future<void> deleteComment(String id) async {
    final comments = await _loadComments();

    for (final projectKey in comments.keys) {
      comments[projectKey]!.removeWhere((c) => c.id == id);
    }

    await _saveComments(comments);
  }

  void dispose() {
    _commentsController.close();
  }
}
