import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_user.dart';
import 'auth_repository.dart';
import 'user_repository.dart';

/// Local (mock) authentication repository
/// Uses SharedPreferences for session persistence
/// Password hashing with salted SHA-256
class LocalAuthRepository implements AuthRepository {
  final UserRepository _userRepository;
  final _authStateController = StreamController<AppUser?>.broadcast();

  AppUser? _currentUser;

  LocalAuthRepository(this._userRepository);

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> get authStateChanges => _authStateController.stream;

  @override
  Future<AppUser> signIn({
    required String username,
    required String password,
    bool rememberMe = false,
  }) async {
    // Normalize username (case-insensitive)
    final normalizedUsername = username.toLowerCase().trim();

    print('[AUTH] Attempting login for username: $normalizedUsername');

    // Find user by username
    final user = await _userRepository.getUserByUsername(normalizedUsername);
    if (user == null) {
      print('[AUTH] ❌ User not found: $normalizedUsername');
      throw Exception('Invalid username or password');
    }

    print('[AUTH] ✓ User found: ${user.id} (${user.username})');

    // Check if user is active
    if (!user.isActive) {
      print('[AUTH] ❌ User account is disabled');
      throw Exception('This account has been disabled');
    }

    print('[AUTH] ✓ User is active');

    // Verify password
    final passwordHash = await _userRepository.getPasswordHash(user.id);
    if (passwordHash == null) {
      print('[AUTH] ❌ No password hash found for user ${user.id}');
      throw Exception('Invalid username or password');
    }

    print('[AUTH] ✓ Password hash retrieved');

    final providedHash = _hashPassword(password, user.id);
    if (providedHash != passwordHash) {
      print('[AUTH] ❌ Password mismatch');
      throw Exception('Invalid username or password');
    }

    print('[AUTH] ✓ Password verified');

    // Update last login
    final updatedUser = await _userRepository.updateLastLogin(user.id);

    // Save session
    _currentUser = updatedUser;
    _authStateController.add(_currentUser);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me_enabled', rememberMe);
    if (rememberMe) {
      await _saveSession(updatedUser.id);
    } else {
      await _clearSession();
    }

    print('[AUTH] ✓ Login successful for ${updatedUser.username}');

    return updatedUser;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authStateController.add(null);
    await _clearSession();
  }

  @override
  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('remember_me_enabled') ?? false)) {
      await _clearSession();
      return null;
    }
    final userId = prefs.getString('current_user_id');

    if (userId == null) {
      return null;
    }

    try {
      final user = await _userRepository.getUserById(userId);
      if (user != null && user.isActive) {
        _currentUser = user;
        _authStateController.add(_currentUser);
        return user;
      }
    } catch (e) {
      // Session invalid
    }

    await _clearSession();
    return null;
  }

  Future<void> _saveSession(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_user_id', userId);
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_user_id');
  }

  /// Hash password with user ID as salt
  /// NOTE: This is a simple mock implementation
  /// Real authentication will use Firebase Auth
  static String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    return sha256.convert(bytes).toString();
  }

  void dispose() {
    _authStateController.close();
  }
}
