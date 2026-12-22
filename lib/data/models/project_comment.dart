/// Comment/Update model for Project Details drawer
class ProjectComment {
  final String id;
  final String projectKey; // FK to project
  final String userUid;
  final String userName;
  final String text;
  final DateTime createdAt;

  const ProjectComment({
    required this.id,
    required this.projectKey,
    required this.userUid,
    required this.userName,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectKey': projectKey,
    'userUid': userUid,
    'userName': userName,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ProjectComment.fromJson(Map<String, dynamic> json) => ProjectComment(
    id: json['id'] as String,
    projectKey: json['projectKey'] as String,
    userUid: json['userUid'] as String,
    userName: json['userName'] as String,
    text: json['text'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
