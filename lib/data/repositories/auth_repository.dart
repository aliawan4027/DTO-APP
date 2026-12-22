import '../models/app_user.dart';

/// Abstract authentication repository
/// UI controllers depend ONLY on this interface - implementations can be swapped
/// (e.g., LocalAuthRepository now, FirebaseAuthRepository later)
abstract class AuthRepository {
  /// Get the currently signed-in user, or null if not signed in
  AppUser? get currentUser;

  /// Stream of authentication state changes
  Stream<AppUser?> get authStateChanges;

  /// Sign in with username and password
  /// Returns the authenticated user on success
  /// Throws an exception with user-friendly message on failure
  Future<AppUser> signIn({
    required String username,
    required String password,
    bool rememberMe = false,
  });

  /// Sign out the current user
  Future<void> signOut();

  /// Check if a session can be restored (e.g., from local storage)
  Future<AppUser?> restoreSession();
}
