/// User model for authentication and user management
class AppUser {
  final String id;
  final String username;
  final String? fullName;
  final String role; // 'admin' or 'user'
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLogin;

  // Password hash is NOT stored in this model - it's in the repository only

  const AppUser({
    required this.id,
    required this.username,
    this.fullName,
    required this.role,
    this.isActive = true,
    required this.createdAt,
    this.lastLogin,
  });

  bool get isAdmin => role == 'admin';
  bool get isUser => role == 'user';

  AppUser copyWith({
    String? id,
    String? username,
    String? fullName,
    String? role,
    bool? isActive,
    DateTime? createdAt,
    DateTime? lastLogin,
  }) {
    return AppUser(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'fullName': fullName,
      'role': role,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin?.toIso8601String(),
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    // Handle createdAt - could be Timestamp or String from Firestore
    DateTime createdAtValue;
    final createdAtField = json['createdAt'];
    if (createdAtField is String) {
      createdAtValue = DateTime.parse(createdAtField);
    } else {
      // Handle Firestore Timestamp
      createdAtValue = createdAtField?.toDate() ?? DateTime.now();
    }

    // Handle lastLogin - could be Timestamp or String
    DateTime? lastLoginValue;
    final lastLoginField = json['lastLogin'];
    if (lastLoginField != null) {
      if (lastLoginField is String) {
        lastLoginValue = DateTime.parse(lastLoginField);
      } else {
        // Handle Firestore Timestamp
        lastLoginValue = lastLoginField.toDate();
      }
    }

    return AppUser(
      id: json['id'] as String,
      username: json['username'] as String,
      fullName: json['fullName'] as String?,
      role: json['role'] as String,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: createdAtValue,
      lastLogin: lastLoginValue,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppUser && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'AppUser(id: $id, username: $username, role: $role)';
}
