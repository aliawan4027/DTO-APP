/// Activity log entry for Project Details
class ActivityEntry {
  final String id;
  final String projectKey; // FK to project
  final String displayId; // Project ID at the time of action (for display)
  final String
  action; // 'edited', 'statusChanged', 'sizeChanged', 'revised', 'commented', etc.
  final String? field; // Field name that changed
  final String? previousValue;
  final String? nextValue;
  final String userUid;
  final String userName;
  final DateTime timestamp;

  const ActivityEntry({
    required this.id,
    required this.projectKey,
    required this.displayId,
    required this.action,
    this.field,
    this.previousValue,
    this.nextValue,
    required this.userUid,
    required this.userName,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectKey': projectKey,
    'displayId': displayId,
    'action': action,
    'field': field,
    'previousValue': previousValue,
    'nextValue': nextValue,
    'userUid': userUid,
    'userName': userName,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
    id: json['id'] as String,
    projectKey: json['projectKey'] as String,
    displayId: json['displayId'] as String,
    action: json['action'] as String,
    field: json['field'] as String?,
    previousValue: json['previousValue'] as String?,
    nextValue: json['nextValue'] as String?,
    userUid: json['userUid'] as String,
    userName: json['userName'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
  );
}
