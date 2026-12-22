import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_user.dart';
import 'user_repository.dart';

/// Local (mock) user management repository
/// Uses SharedPreferences for data persistence
/// Passwords are stored as salted SHA-256 hashes (never plain text)
class LocalUserRepository implements UserRepository {
  static const String _usersKey = 'users_data';
  static const String _passwordsKey = 'passwords_data';

  // Cache
  List<AppUser>? _cachedUsers;
  Map<String, String>? _cachedPasswords;

  @override
  Future<List<AppUser>> listUsers() async {
    if (_cachedUsers != null) {
      return List.from(_cachedUsers!);
    }

    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);

    if (usersJson == null) {
      _cachedUsers = [];
      return [];
    }

    final List<dynamic> usersList = json.decode(usersJson);
    _cachedUsers = usersList
        .map((json) => AppUser.fromJson(json as Map<String, dynamic>))
        .toList();

    return List.from(_cachedUsers!);
  }

  @override
  Future<AppUser> createUser({
    required String username,
    required String password,
    String? fullName,
    required String role,
    bool isActive = true,
  }) async {
    // Validate username
    final normalizedUsername = username.toLowerCase().trim();
    if (normalizedUsername.length < 3 || normalizedUsername.length > 30) {
      throw Exception('Username must be between 3 and 30 characters');
    }

    final usernameRegex = RegExp(r'^[a-z0-9._]+$');
    if (!usernameRegex.hasMatch(normalizedUsername)) {
      throw Exception(
        'Username can only contain letters, numbers, dots and underscores',
      );
    }

    // Check if username already exists
    if (await usernameExists(normalizedUsername)) {
      throw Exception('Username already exists');
    }

    // Validate password
    if (password.length < 8) {
      throw Exception('Password must be at least 8 characters');
    }

    if (!password.contains(RegExp(r'[a-zA-Z]')) ||
        !password.contains(RegExp(r'[0-9]'))) {
      throw Exception(
        'Password must contain at least one letter and one number',
      );
    }

    // Create user
    final userId = _generateId();
    final user = AppUser(
      id: userId,
      username: normalizedUsername,
      fullName: fullName?.trim(),
      role: role,
      isActive: isActive,
      createdAt: DateTime.now(),
    );

    // Store user and password hash
    await _addUser(user);
    await _setPasswordHash(userId, password);

    return user;
  }

  @override
  Future<AppUser> updateUser({
    required String userId,
    String? username,
    String? fullName,
    String? role,
    bool? isActive,
  }) async {
    // Prevent editing system admin
    if (userId == 'seed_admin_001') {
      throw Exception('System administrator account cannot be modified');
    }

    final users = await listUsers();
    final userIndex = users.indexWhere((u) => u.id == userId);

    if (userIndex == -1) {
      throw Exception('User not found');
    }

    final user = users[userIndex];

    // Check username uniqueness if changing
    if (username != null && username.toLowerCase() != user.username) {
      if (await usernameExists(username, excludeUserId: userId)) {
        throw Exception('Username already exists');
      }
    }

    final updatedUser = user.copyWith(
      username: username?.toLowerCase().trim(),
      fullName: fullName?.trim(),
      role: role,
      isActive: isActive,
    );

    users[userIndex] = updatedUser;
    await _saveUsers(users);

    return updatedUser;
  }

  @override
  Future<void> setUserActive(String userId, bool isActive) async {
    // Prevent disabling system admin
    if (userId == 'seed_admin_001') {
      throw Exception('System administrator account cannot be disabled');
    }

    final users = await listUsers();
    final userIndex = users.indexWhere((u) => u.id == userId);

    if (userIndex == -1) {
      throw Exception('User not found');
    }

    final user = users[userIndex];

    // Cannot disable the last active admin
    if (!isActive && user.isAdmin) {
      final activeAdmins = users.where((u) => u.isAdmin && u.isActive).length;
      if (activeAdmins <= 1) {
        throw Exception('Cannot disable the last active administrator');
      }
    }

    users[userIndex] = user.copyWith(isActive: isActive);
    await _saveUsers(users);
  }

  @override
  Future<void> resetPassword(String userId, String newPassword) async {
    // Prevent resetting system admin password
    if (userId == 'seed_admin_001') {
      throw Exception('System administrator password cannot be reset');
    }

    final users = await listUsers();
    if (!users.any((u) => u.id == userId)) {
      throw Exception('User not found');
    }

    // Validate password
    if (newPassword.length < 8) {
      throw Exception('Password must be at least 8 characters');
    }

    if (!newPassword.contains(RegExp(r'[a-zA-Z]')) ||
        !newPassword.contains(RegExp(r'[0-9]'))) {
      throw Exception(
        'Password must contain at least one letter and one number',
      );
    }

    await _setPasswordHash(userId, newPassword);
  }

  @override
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 8 ||
        !newPassword.contains(RegExp(r'[a-zA-Z]')) ||
        !newPassword.contains(RegExp(r'[0-9]'))) {
      throw Exception(
        'Password must be at least 8 characters and include a letter and a number',
      );
    }
    final currentHash = await getPasswordHash(userId);
    if (currentHash == null ||
        _hashPassword(currentPassword, userId) != currentHash) {
      throw Exception('Current password is incorrect');
    }
    await _setPasswordHash(userId, newPassword);
  }

  @override
  Future<void> deleteUser(String userId) async {
    // Prevent deleting system admin
    if (userId == 'seed_admin_001') {
      throw Exception('System administrator account cannot be deleted');
    }

    final users = await listUsers();
    final user = users.firstWhere(
      (u) => u.id == userId,
      orElse: () {
        throw Exception('User not found');
      },
    );

    // Cannot delete the last active admin
    if (user.isAdmin && user.isActive) {
      final activeAdmins = users.where((u) => u.isAdmin && u.isActive).length;
      if (activeAdmins <= 1) {
        throw Exception('Cannot delete the last active administrator');
      }
    }

    users.removeWhere((u) => u.id == userId);
    await _saveUsers(users);
    await _removePasswordHash(userId);
  }

  @override
  Future<bool> usernameExists(String username, {String? excludeUserId}) async {
    final users = await listUsers();
    final normalizedUsername = username.toLowerCase().trim();

    return users.any(
      (u) =>
          u.username == normalizedUsername &&
          (excludeUserId == null || u.id != excludeUserId),
    );
  }

  // Additional helper methods

  @override
  Future<AppUser?> getUserByUsername(String username) async {
    final users = await listUsers();
    final normalizedUsername = username.toLowerCase().trim();

    try {
      return users.firstWhere((u) => u.username == normalizedUsername);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<AppUser?> getUserById(String userId) async {
    final users = await listUsers();

    try {
      return users.firstWhere((u) => u.id == userId);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<String?> getPasswordHash(String userId) async {
    if (_cachedPasswords == null) {
      await _loadPasswords();
    }
    return _cachedPasswords?[userId];
  }

  @override
  Future<AppUser> updateLastLogin(String userId) async {
    final users = await listUsers();
    final userIndex = users.indexWhere((u) => u.id == userId);

    if (userIndex == -1) {
      throw Exception('User not found');
    }

    final user = users[userIndex];
    final updatedUser = user.copyWith(lastLogin: DateTime.now());

    users[userIndex] = updatedUser;
    await _saveUsers(users);

    return updatedUser;
  }

  // Private helpers

  Future<void> _addUser(AppUser user) async {
    final users = await listUsers();
    users.add(user);
    await _saveUsers(users);
  }

  Future<void> _saveUsers(List<AppUser> users) async {
    _cachedUsers = users;
    final prefs = await SharedPreferences.getInstance();
    final usersJson = json.encode(users.map((u) => u.toJson()).toList());
    await prefs.setString(_usersKey, usersJson);
  }

  Future<void> _setPasswordHash(String userId, String password) async {
    if (_cachedPasswords == null) {
      await _loadPasswords();
    }

    final hash = _hashPassword(password, userId);
    _cachedPasswords![userId] = hash;
    await _savePasswords();
  }

  Future<void> _removePasswordHash(String userId) async {
    if (_cachedPasswords == null) {
      await _loadPasswords();
    }

    _cachedPasswords!.remove(userId);
    await _savePasswords();
  }

  Future<void> _loadPasswords() async {
    final prefs = await SharedPreferences.getInstance();
    final passwordsJson = prefs.getString(_passwordsKey);

    if (passwordsJson == null) {
      _cachedPasswords = {};
    } else {
      final Map<String, dynamic> passwordsMap = json.decode(passwordsJson);
      _cachedPasswords = passwordsMap.cast<String, String>();
    }
  }

  Future<void> _savePasswords() async {
    final prefs = await SharedPreferences.getInstance();
    final passwordsJson = json.encode(_cachedPasswords);
    await prefs.setString(_passwordsKey, passwordsJson);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    return sha256.convert(bytes).toString();
  }

  String _generateId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final micro = (DateTime.now().microsecond % 1000).toString();
    return '${timestamp}_$micro';
  }

  /// Clear all data (for testing)
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_usersKey);
    await prefs.remove(_passwordsKey);
    _cachedUsers = null;
    _cachedPasswords = null;
  }
}
