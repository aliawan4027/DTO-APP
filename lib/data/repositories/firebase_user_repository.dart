import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/app_user.dart';
import 'user_repository.dart';

/// Firebase implementation of UserRepository using Firestore
class FirebaseUserRepository implements UserRepository {
  final FirebaseFirestore _firestore;

  static const String _usersCollection = 'users';
  List<AppUser>? _cachedUsers;

  FirebaseUserRepository(this._firestore);

  @override
  Future<List<AppUser>> listUsers() async {
    try {
      final snapshot = await _firestore.collection(_usersCollection).get();
      _cachedUsers = snapshot.docs
          .map((doc) => AppUser.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      return List.from(_cachedUsers!);
    } catch (e) {
      print('Error listing users: $e');
      return _cachedUsers ?? [];
    }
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

    // Create user document
    final userId = _generateId();
    final user = AppUser(
      id: userId,
      username: normalizedUsername,
      fullName: fullName?.trim(),
      role: role,
      isActive: isActive,
      createdAt: DateTime.now(),
    );

    // Store user and password hash using batch write
    final batch = _firestore.batch();
    final userRef = _firestore.collection(_usersCollection).doc(userId);
    final passwordRef = _firestore.collection('_passwords').doc(userId);

    batch.set(userRef, user.toJson());
    batch.set(passwordRef, {
      'hash': _hashPassword(password, userId),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    _cachedUsers = null; // Invalidate cache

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

    await _firestore
        .collection(_usersCollection)
        .doc(userId)
        .update(updatedUser.toJson());

    _cachedUsers = null; // Invalidate cache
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

    await _firestore.collection(_usersCollection).doc(userId).update({
      'isActive': isActive,
    });

    _cachedUsers = null; // Invalidate cache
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

    await _firestore.collection('_passwords').doc(userId).update({
      'hash': _hashPassword(newPassword, userId),
      'updatedAt': FieldValue.serverTimestamp(),
    });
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
    await _firestore.collection('_passwords').doc(userId).set({
      'hash': _hashPassword(newPassword, userId),
      'updatedAt': FieldValue.serverTimestamp(),
    });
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

    final batch = _firestore.batch();
    batch.delete(_firestore.collection(_usersCollection).doc(userId));
    batch.delete(_firestore.collection('_passwords').doc(userId));
    await batch.commit();

    _cachedUsers = null; // Invalidate cache
  }

  @override
  Future<bool> usernameExists(String username, {String? excludeUserId}) async {
    try {
      final normalizedUsername = username.toLowerCase().trim();
      final query = _firestore
          .collection(_usersCollection)
          .where('username', isEqualTo: normalizedUsername);

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        return false;
      }

      if (excludeUserId != null) {
        return !snapshot.docs.any((doc) => doc.id == excludeUserId);
      }

      return true;
    } catch (e) {
      print('Error checking username exists: $e');
      return false;
    }
  }

  @override
  Future<AppUser?> getUserByUsername(String username) async {
    try {
      final normalizedUsername = username.toLowerCase().trim();
      print('[UserRepo] Looking up user by username: $normalizedUsername');

      final snapshot = await _firestore
          .collection(_usersCollection)
          .where('username', isEqualTo: normalizedUsername)
          .limit(1)
          .get();

      print('[UserRepo] Query returned ${snapshot.docs.length} document(s)');

      if (snapshot.docs.isEmpty) {
        print('[UserRepo] ❌ No user found with username: $normalizedUsername');
        return null;
      }

      final userData = snapshot.docs.first.data();
      print('[UserRepo] User data retrieved: $userData');

      final user = AppUser.fromJson({
        ...userData,
        'id': snapshot.docs.first.id,
      });
      print('[UserRepo] ✓ User object created: ${user.username} (${user.id})');

      return user;
    } catch (e) {
      print('[UserRepo] ❌ Error getting user by username: $e');
      return null;
    }
  }

  @override
  Future<AppUser?> getUserById(String userId) async {
    try {
      final doc = await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .get();

      if (!doc.exists) {
        return null;
      }

      return AppUser.fromJson({...doc.data()!, 'id': doc.id});
    } catch (e) {
      print('Error getting user by ID: $e');
      return null;
    }
  }

  @override
  Future<String?> getPasswordHash(String userId) async {
    try {
      print('[UserRepo] Retrieving password hash for user: $userId');

      final doc = await _firestore.collection('_passwords').doc(userId).get();

      if (!doc.exists) {
        print('[UserRepo] ❌ No password hash found for user: $userId');
        return null;
      }

      final hash = doc.data()?['hash'] as String?;
      print('[UserRepo] ✓ Password hash retrieved (${hash?.length} chars)');

      return hash;
    } catch (e) {
      print('[UserRepo] ❌ Error getting password hash: $e');
      return null;
    }
  }

  @override
  Future<AppUser> updateLastLogin(String userId) async {
    try {
      await _firestore.collection(_usersCollection).doc(userId).update({
        'lastLogin': FieldValue.serverTimestamp(),
      });

      _cachedUsers = null; // Invalidate cache

      final doc = await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .get();

      return AppUser.fromJson({...doc.data()!, 'id': doc.id});
    } catch (e) {
      print('Error updating last login: $e');
      rethrow;
    }
  }

  // Helper methods

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    return sha256.convert(bytes).toString();
  }

  String _generateId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final micro = (DateTime.now().microsecond % 1000).toString();
    return '${timestamp}_$micro';
  }

  /// Clear all users (for testing/migration)
  Future<void> clearAll() async {
    try {
      final batch = _firestore.batch();

      // Delete all users
      final userDocs = await _firestore.collection(_usersCollection).get();
      for (final doc in userDocs.docs) {
        batch.delete(doc.reference);
      }

      // Delete all password hashes
      final passDocs = await _firestore.collection('_passwords').get();
      for (final doc in passDocs.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      _cachedUsers = null;
    } catch (e) {
      print('Error clearing users: $e');
    }
  }
}
