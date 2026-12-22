import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/local_user_repository.dart';
import '../../data/seed/dev_seed.dart';

/// Initialize app data on first run
class AppInitializer {
  static Future<void> initialize(LocalUserRepository userRepository) async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstRun = prefs.getBool('is_first_run') ?? true;

    if (isFirstRun) {
      await _seedDefaultAdmin(userRepository);
      await prefs.setBool('is_first_run', false);
    }
  }

  static Future<void> _seedDefaultAdmin(
    LocalUserRepository userRepository,
  ) async {
    // Check if any users exist
    final users = await userRepository.listUsers();
    if (users.isNotEmpty) {
      return; // Already seeded
    }

    // Create default admin account using the seed data
    // Password is hashed and never displayed in UI
    final admin = AppUser(
      id: DevSeed.defaultAdminId,
      username: DevSeed.defaultAdminUsername,
      fullName: 'System Administrator',
      role: 'admin',
      isActive: true,
      createdAt: DateTime.now(),
    );

    // Manually add the admin and password hash
    await userRepository.clearAll(); // Clean slate
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('users_data', '[${_toJson(admin)}]');
    await prefs.setString(
      'passwords_data',
      '{"${admin.id}":"${DevSeed.getAdminPasswordHash()}"}',
    );
  }

  static String _toJson(AppUser user) {
    return '{'
        '"id":"${user.id}",'
        '"username":"${user.username}",'
        '"fullName":"${user.fullName}",'
        '"role":"${user.role}",'
        '"isActive":${user.isActive},'
        '"createdAt":"${user.createdAt.toIso8601String()}"'
        '}';
  }
}
