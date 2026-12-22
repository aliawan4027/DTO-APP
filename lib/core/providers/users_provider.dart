import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/app_user.dart';
import '../../data/models/activity_log.dart';
import '../../data/repositories/user_repository.dart';
import 'repositories_provider.dart';
import 'activity_log_provider.dart';

final usersListProvider = FutureProvider<List<AppUser>>((ref) async {
  final repository = ref.watch(userRepositoryProvider);
  return repository.listUsers();
});

final usersControllerProvider = Provider<UsersController>((ref) {
  return UsersController(ref);
});

class UsersController {
  final Ref _ref;

  UsersController(this._ref);

  UserRepository get _repository => _ref.read(userRepositoryProvider);

  Future<void> createUser({
    required String username,
    required String password,
    String? fullName,
    required String role,
  }) async {
    await _repository.createUser(
      username: username,
      password: password,
      fullName: fullName,
      role: role,
    );

    // Log activity
    await _ref
        .read(activityLogControllerProvider.notifier)
        .logAction(
          action: ActivityAction.userCreated,
          description: 'Created new user: $username with role: $role',
          targetUserId: username,
          targetUserName: fullName ?? username,
          status: 'Success',
        );

    _ref.invalidate(usersListProvider);
  }

  Future<void> updateUser({
    required String userId,
    String? username,
    String? fullName,
    String? role,
  }) async {
    final userList = await _ref.read(usersListProvider.future);
    final oldUser = userList.firstWhere((u) => u.id == userId);

    await _repository.updateUser(
      userId: userId,
      username: username,
      fullName: fullName,
      role: role,
    );

    // Log activity with changes
    final changes = <String, dynamic>{};
    if (username != null && username != oldUser.username) {
      changes['username'] = {'from': oldUser.username, 'to': username};
    }
    if (fullName != null && fullName != oldUser.fullName) {
      changes['fullName'] = {'from': oldUser.fullName, 'to': fullName};
    }
    if (role != null && role != oldUser.role) {
      changes['role'] = {'from': oldUser.role, 'to': role};
    }

    await _ref
        .read(activityLogControllerProvider.notifier)
        .logAction(
          action: ActivityAction.userEdited,
          description: 'Updated user: ${oldUser.username}',
          targetUserId: userId,
          targetUserName: fullName ?? username ?? oldUser.username,
          changes: changes.isNotEmpty ? changes : null,
          status: 'Success',
        );

    _ref.invalidate(usersListProvider);
  }

  Future<void> setUserActive(String userId, bool isActive) async {
    final userList = await _ref.read(usersListProvider.future);
    final user = userList.firstWhere((u) => u.id == userId);

    await _repository.setUserActive(userId, isActive);

    // Log activity
    await _ref
        .read(activityLogControllerProvider.notifier)
        .logAction(
          action: ActivityAction.userStatusChanged,
          description:
              '${isActive ? 'Enabled' : 'Disabled'} user: ${user.username}',
          targetUserId: userId,
          targetUserName: user.fullName ?? user.username,
          changes: {
            'isActive': {'from': user.isActive, 'to': isActive},
          },
          status: 'Success',
        );

    _ref.invalidate(usersListProvider);
  }

  Future<void> resetPassword(String userId, String newPassword) async {
    final userList = await _ref.read(usersListProvider.future);
    final user = userList.firstWhere((u) => u.id == userId);

    await _repository.resetPassword(userId, newPassword);

    // Log activity
    await _ref
        .read(activityLogControllerProvider.notifier)
        .logAction(
          action: ActivityAction.userEdited,
          description: 'Reset password for user: ${user.username}',
          targetUserId: userId,
          targetUserName: user.fullName ?? user.username,
          status: 'Success',
        );
  }

  Future<void> deleteUser(String userId) async {
    final userList = await _ref.read(usersListProvider.future);
    final user = userList.firstWhere((u) => u.id == userId);

    await _repository.deleteUser(userId);

    // Log activity
    await _ref
        .read(activityLogControllerProvider.notifier)
        .logAction(
          action: ActivityAction.userDeleted,
          description: 'Deleted user: ${user.username}',
          targetUserId: userId,
          targetUserName: user.fullName ?? user.username,
          status: 'Success',
        );

    _ref.invalidate(usersListProvider);
  }
}
