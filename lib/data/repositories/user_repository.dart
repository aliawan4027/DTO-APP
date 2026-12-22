import '../models/app_user.dart';

/// Abstract user management repository
/// UI controllers depend ONLY on this interface - implementations can be swapped
abstract class UserRepository {
  /// List all users
  Future<List<AppUser>> listUsers();

  /// Create a new user
  /// Throws if username already exists or validation fails
  Future<AppUser> createUser({
    required String username,
    required String password,
    String? fullName,
    required String role,
    bool isActive = true,
  });

  /// Update an existing user (excluding password)
  Future<AppUser> updateUser({
    required String userId,
    String? username,
    String? fullName,
    String? role,
    bool? isActive,
  });

  /// Set user active/inactive status
  Future<void> setUserActive(String userId, bool isActive);

  /// Reset user password
  Future<void> resetPassword(String userId, String newPassword);

  /// Change the signed-in administrator's password after checking the current one.
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  });

  /// Delete a user
  /// Throws if attempting to delete the last active admin
  Future<void> deleteUser(String userId);

  /// Check if a username already exists (case-insensitive)
  Future<bool> usernameExists(String username, {String? excludeUserId});

  // Auth-related methods (needed by AuthRepository)

  /// Get a user by username (case-insensitive)
  Future<AppUser?> getUserByUsername(String username);

  /// Get a user by ID
  Future<AppUser?> getUserById(String userId);

  /// Get the password hash for a user (used for authentication)
  Future<String?> getPasswordHash(String userId);

  /// Update the last login timestamp for a user
  Future<AppUser> updateLastLogin(String userId);
}
