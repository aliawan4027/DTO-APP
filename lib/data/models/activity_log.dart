import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Action type for activity logs
enum ActivityAction {
  // User-side actions (project related)
  projectCreated,
  projectEdited,
  projectDeleted,
  projectStatusChanged,
  commentAdded,
  fileUploaded,
  fileDeleted,
  reviewerAssigned,
  revisionCreated,
  revisionAccepted,

  // Calculator/Entry actions
  steelTonnageCreated,
  steelTonnageEdited,
  steelTonnageDeleted,
  purlinsCreated,
  purlinsEdited,
  purlinsDeleted,
  additionalItemCreated,
  additionalItemEdited,
  additionalItemDeleted,
  extraCostCreated,
  extraCostEdited,
  extraCostDeleted,

  // Admin-side actions (system/user management)
  userCreated,
  userEdited,
  userDeleted,
  userLogin,
  userLogout,
  priceUpdated,
  userRoleChanged,
  userStatusChanged,
  systemConfigChanged,
}

extension ActivityActionDisplay on ActivityAction {
  String get displayName {
    switch (this) {
      case ActivityAction.projectCreated:
        return 'Project Created';
      case ActivityAction.projectEdited:
        return 'Project Edited';
      case ActivityAction.projectDeleted:
        return 'Project Deleted';
      case ActivityAction.projectStatusChanged:
        return 'Status Changed';
      case ActivityAction.steelTonnageCreated:
        return 'Steel Tonnage Created';
      case ActivityAction.steelTonnageEdited:
        return 'Steel Tonnage Edited';
      case ActivityAction.steelTonnageDeleted:
        return 'Steel Tonnage Deleted';
      case ActivityAction.purlinsCreated:
        return 'Purlins Created';
      case ActivityAction.purlinsEdited:
        return 'Purlins Edited';
      case ActivityAction.purlinsDeleted:
        return 'Purlins Deleted';
      case ActivityAction.additionalItemCreated:
        return 'Additional Item Created';
      case ActivityAction.additionalItemEdited:
        return 'Additional Item Edited';
      case ActivityAction.additionalItemDeleted:
        return 'Additional Item Deleted';
      case ActivityAction.extraCostCreated:
        return 'Extra Cost Created';
      case ActivityAction.extraCostEdited:
        return 'Extra Cost Edited';
      case ActivityAction.extraCostDeleted:
        return 'Extra Cost Deleted';
      case ActivityAction.userCreated:
        return 'User Created';
      case ActivityAction.userEdited:
        return 'User Edited';
      case ActivityAction.userDeleted:
        return 'User Deleted';
      case ActivityAction.userLogin:
        return 'Login';
      case ActivityAction.userLogout:
        return 'Logout';
      case ActivityAction.commentAdded:
        return 'Comment Added';
      case ActivityAction.fileUploaded:
        return 'File Uploaded';
      case ActivityAction.fileDeleted:
        return 'File Deleted';
      case ActivityAction.reviewerAssigned:
        return 'Reviewer Assigned';
      case ActivityAction.revisionCreated:
        return 'Revision Created';
      case ActivityAction.revisionAccepted:
        return 'Revision Accepted';
      case ActivityAction.priceUpdated:
        return 'Price Updated';
      case ActivityAction.userRoleChanged:
        return 'Role Changed';
      case ActivityAction.userStatusChanged:
        return 'Status Changed';
      case ActivityAction.systemConfigChanged:
        return 'System Config Changed';
    }
  }

  String get icon {
    switch (this) {
      case ActivityAction.projectCreated:
        return '✨';
      case ActivityAction.projectEdited:
        return '✏️';
      case ActivityAction.projectDeleted:
        return '🗑️';
      case ActivityAction.projectStatusChanged:
        return '📊';
      case ActivityAction.steelTonnageCreated:
        return '🏗️';
      case ActivityAction.steelTonnageEdited:
        return '🏗️✏️';
      case ActivityAction.steelTonnageDeleted:
        return '🏗️🗑️';
      case ActivityAction.purlinsCreated:
        return '📐';
      case ActivityAction.purlinsEdited:
        return '📐✏️';
      case ActivityAction.purlinsDeleted:
        return '📐🗑️';
      case ActivityAction.additionalItemCreated:
        return '➕';
      case ActivityAction.additionalItemEdited:
        return '➕✏️';
      case ActivityAction.additionalItemDeleted:
        return '➕🗑️';
      case ActivityAction.extraCostCreated:
        return '💵';
      case ActivityAction.extraCostEdited:
        return '💵✏️';
      case ActivityAction.extraCostDeleted:
        return '💵🗑️';
      case ActivityAction.userCreated:
        return '👤';
      case ActivityAction.userEdited:
        return '👤✏️';
      case ActivityAction.userDeleted:
        return '👤❌';
      case ActivityAction.userLogin:
        return '🔓';
      case ActivityAction.userLogout:
        return '🔒';
      case ActivityAction.commentAdded:
        return '💬';
      case ActivityAction.fileUploaded:
        return '📤';
      case ActivityAction.fileDeleted:
        return '📥';
      case ActivityAction.reviewerAssigned:
        return '🔍';
      case ActivityAction.revisionCreated:
        return '📝';
      case ActivityAction.revisionAccepted:
        return '✅';
      case ActivityAction.priceUpdated:
        return '💰';
      case ActivityAction.userRoleChanged:
        return '👑';
      case ActivityAction.userStatusChanged:
        return '⚙️';
      case ActivityAction.systemConfigChanged:
        return '⚙️';
    }
  }

  /// Is this an admin-only action?
  bool get isAdminAction {
    return [
      ActivityAction.userCreated,
      ActivityAction.userEdited,
      ActivityAction.userDeleted,
      ActivityAction.priceUpdated,
      ActivityAction.userRoleChanged,
      ActivityAction.userStatusChanged,
      ActivityAction.systemConfigChanged,
    ].contains(this);
  }

  /// Is this a user-side action?
  bool get isUserAction {
    return !isAdminAction;
  }
}

/// Activity log entry for tracking user actions
class ActivityLog {
  final String id;
  final String userId; // User who performed the action
  final String userName;
  final ActivityAction action;
  final DateTime timestamp;
  final String? projectKey; // Related project (if applicable)
  final String? projectName; // Related project name
  final String? targetUserId; // For admin actions: user being modified
  final String? targetUserName; // For admin actions: user name being modified
  final String description; // Brief description of the action
  final Map<String, dynamic>? changes; // Before/after changes (for edits)
  final String? ipAddress; // IP address of the user
  final String? deviceInfo; // Device/browser info
  final String? status; // Success, Failed, etc.

  const ActivityLog({
    required this.id,
    required this.userId,
    required this.userName,
    required this.action,
    required this.timestamp,
    this.projectKey,
    this.projectName,
    this.targetUserId,
    this.targetUserName,
    required this.description,
    this.changes,
    this.ipAddress,
    this.deviceInfo,
    this.status,
  });

  /// Format timestamp as "MMM dd, yyyy HH:mm"
  String get formattedDateTime {
    return DateFormat('MMM dd, yyyy HH:mm').format(timestamp);
  }

  String get formattedDate {
    return DateFormat('MMM dd, yyyy').format(timestamp);
  }

  String get formattedTime {
    return DateFormat('HH:mm').format(timestamp);
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'userName': userName,
    'action': action.toString(),
    'timestamp': timestamp.toIso8601String(),
    'projectKey': projectKey,
    'projectName': projectName,
    'targetUserId': targetUserId,
    'targetUserName': targetUserName,
    'description': description,
    'changes': changes,
    'ipAddress': ipAddress,
    'deviceInfo': deviceInfo,
    'status': status,
  };

  /// Create from JSON
  factory ActivityLog.fromJson(Map<String, dynamic> json) {
    // Handle timestamp conversion from Firestore Timestamp or String
    DateTime parsedTimestamp;
    final timestampValue = json['timestamp'];

    if (timestampValue == null) {
      parsedTimestamp = DateTime.now();
    } else if (timestampValue is Timestamp) {
      // Firestore Timestamp object - this is the most reliable check
      parsedTimestamp = timestampValue.toDate();
    } else if (timestampValue is String) {
      parsedTimestamp = DateTime.parse(timestampValue);
    } else if (timestampValue is DateTime) {
      parsedTimestamp = timestampValue;
    } else {
      // Fallback to current time if unable to parse
      parsedTimestamp = DateTime.now();
    }

    return ActivityLog(
      id: json['id'] as String,
      userId: json['userId'] as String,
      userName: json['userName'] as String,
      action: ActivityAction.values.firstWhere(
        (e) => e.toString() == json['action'],
        orElse: () => ActivityAction.projectEdited,
      ),
      timestamp: parsedTimestamp,
      projectKey: json['projectKey'] as String?,
      projectName: json['projectName'] as String?,
      targetUserId: json['targetUserId'] as String?,
      targetUserName: json['targetUserName'] as String?,
      description: json['description'] as String,
      changes: json['changes'] as Map<String, dynamic>?,
      ipAddress: json['ipAddress'] as String?,
      deviceInfo: json['deviceInfo'] as String?,
      status: json['status'] as String?,
    );
  }

  /// CopyWith
  ActivityLog copyWith({
    String? id,
    String? userId,
    String? userName,
    ActivityAction? action,
    DateTime? timestamp,
    String? projectKey,
    String? projectName,
    String? targetUserId,
    String? targetUserName,
    String? description,
    Map<String, dynamic>? changes,
    String? ipAddress,
    String? deviceInfo,
    String? status,
  }) {
    return ActivityLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      action: action ?? this.action,
      timestamp: timestamp ?? this.timestamp,
      projectKey: projectKey ?? this.projectKey,
      projectName: projectName ?? this.projectName,
      targetUserId: targetUserId ?? this.targetUserId,
      targetUserName: targetUserName ?? this.targetUserName,
      description: description ?? this.description,
      changes: changes ?? this.changes,
      ipAddress: ipAddress ?? this.ipAddress,
      deviceInfo: deviceInfo ?? this.deviceInfo,
      status: status ?? this.status,
    );
  }
}
