import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';
import 'repositories_provider.dart';

/// Current authenticated user
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateChanges;
});

/// Auth controller for sign in/out
final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(ref);
});

class AuthController {
  final Ref _ref;

  AuthController(this._ref);

  AuthRepository get _authRepository => _ref.read(authRepositoryProvider);

  Future<void> signIn({
    required String username,
    required String password,
    bool rememberMe = false,
  }) async {
    await _authRepository.signIn(
      username: username,
      password: password,
      rememberMe: rememberMe,
    );
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
  }

  Future<void> restoreSession() async {
    await _authRepository.restoreSession();
  }
}
