import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/sidebar_nav.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/providers/users_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../data/models/app_user.dart';
import '../../../data/seed/dev_seed.dart';
import 'widgets/add_edit_user_dialog.dart';
import 'widgets/history_log_table.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final _searchController = TextEditingController();
  String? _roleFilter;
  String? _statusFilter;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersListProvider);
    final currentUser = ref.watch(currentUserProvider).value;

    return AppShell(
      sidebarItems: const [
        SidebarItem(label: 'Users', icon: Icons.people, route: '/admin'),
        SidebarItem(
          label: 'Steel Rate Card',
          icon: Icons.table_chart,
          route: '/admin/steel-rate-card',
        ),
        SidebarItem(
          label: 'Purlins Section Management',
          icon: Icons.view_column,
          route: '/admin/purlin-sections',
        ),
        SidebarItem(
          label: 'Cost Matrix',
          icon: Icons.price_change_outlined,
          route: '/admin/cost-matrix',
        ),
        SidebarItem(
          label: 'Settings',
          icon: Icons.settings,
          route: '/admin/settings',
        ),
      ],
      currentRoute: '/admin',
      disableScroll: true,
      child: usersAsync.when(
        data: (users) => _buildContent(users, currentUser),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('Error: $error', style: AppTheme.bodyMedium)),
      ),
    );
  }

  Widget _buildContent(List<AppUser> allUsers, AppUser? currentUser) {
    // Filter users
    final filteredUsers = allUsers.where((user) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!user.username.toLowerCase().contains(query) &&
            !(user.fullName?.toLowerCase().contains(query) ?? false)) {
          return false;
        }
      }

      if (_roleFilter != null && user.role != _roleFilter) {
        return false;
      }

      if (_statusFilter == 'active' && !user.isActive) {
        return false;
      }
      if (_statusFilter == 'disabled' && user.isActive) {
        return false;
      }

      return true;
    }).toList();

    final totalUsers = allUsers.length;
    final activeUsers = allUsers.where((u) => u.isActive).length;
    final disabledUsers = allUsers.where((u) => !u.isActive).length;
    final adminUsers = allUsers.where((u) => u.isAdmin).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Page heading
        PageHeading(
          eyebrow: 'PRECISE WAY ENGINEERING',
          title: 'User Management',
          subtitle: '$totalUsers ${totalUsers == 1 ? 'user' : 'users'}',
          trailing: ElevatedButton.icon(
            onPressed: () => _showAddUserDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add User'),
          ),
        ),
        const SizedBox(height: AppTheme.spacing24),

        // KPI cards
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Total Users',
                value: totalUsers.toString(),
                icon: Icons.people,
              ),
            ),
            const SizedBox(width: AppTheme.spacing12),
            Expanded(
              child: StatCard(
                label: 'Active',
                value: activeUsers.toString(),
                icon: Icons.check_circle,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: AppTheme.spacing12),
            Expanded(
              child: StatCard(
                label: 'Disabled',
                value: disabledUsers.toString(),
                icon: Icons.block,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: AppTheme.spacing12),
            Expanded(
              child: StatCard(
                label: 'Admins',
                value: adminUsers.toString(),
                icon: Icons.admin_panel_settings,
                color: AppColors.primaryBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacing24),

        // Toolbar
        Container(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          decoration: AppTheme.cardDecoration,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by name...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spacing12),
              DropdownButton<String?>(
                value: _roleFilter,
                hint: const Text('Role'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Roles')),
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(value: 'user', child: Text('User')),
                ],
                onChanged: (value) {
                  setState(() {
                    _roleFilter = value;
                  });
                },
              ),
              const SizedBox(width: AppTheme.spacing12),
              DropdownButton<String?>(
                value: _statusFilter,
                hint: const Text('Status'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Status')),
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'disabled', child: Text('Disabled')),
                ],
                onChanged: (value) {
                  setState(() {
                    _statusFilter = value;
                  });
                },
              ),
              const SizedBox(width: AppTheme.spacing12),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                    _roleFilter = null;
                    _statusFilter = null;
                  });
                },
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.spacing16),

        // Users table (flex 1)
        Expanded(
          flex: 1,
          child: Container(
            decoration: AppTheme.cardDecoration,
            child: filteredUsers.isEmpty
                ? EmptyState(
                    icon: Icons.people_outline,
                    title: 'No users found',
                    subtitle: allUsers.isEmpty
                        ? 'Get started by adding your first user'
                        : 'Try adjusting your filters',
                    action: allUsers.isEmpty
                        ? ElevatedButton(
                            onPressed: () => _showAddUserDialog(context),
                            child: const Text('Add first user'),
                          )
                        : null,
                  )
                : _buildUsersTable(filteredUsers, currentUser),
          ),
        ),
        const SizedBox(height: AppTheme.spacing16),

        // Admin Activity History Section (flex 1)
        Expanded(
          flex: 1,
          child: Container(
            decoration: AppTheme.cardDecoration,
            padding: const EdgeInsets.all(AppTheme.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history, size: 20),
                    const SizedBox(width: AppTheme.spacing8),
                    Text('Admin Activity History', style: AppTheme.heading4),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing16),
                const Expanded(child: HistoryLogTable(maxRows: 10)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUsersTable(List<AppUser> users, AppUser? currentUser) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(AppColors.tableHeader),
                dataRowColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.hovered)) {
                    return AppColors.tableRowHover;
                  }
                  return null;
                }),
                columns: [
                  DataColumn(
                    label: Text('USERNAME', style: AppTheme.tableHeader),
                  ),
                  DataColumn(label: Text('ROLE', style: AppTheme.tableHeader)),
                  DataColumn(
                    label: Text('STATUS', style: AppTheme.tableHeader),
                  ),
                  DataColumn(
                    label: Text('CREATED ON', style: AppTheme.tableHeader),
                  ),
                  DataColumn(
                    label: Text('LAST LOGIN', style: AppTheme.tableHeader),
                  ),
                  DataColumn(
                    label: Text('ACTIONS', style: AppTheme.tableHeader),
                  ),
                ],
                rows: users.map((user) {
                  final isCurrentUser = user.id == currentUser?.id;
                  final isSystemAdmin = user.id == DevSeed.defaultAdminId;
                  return DataRow(
                    cells: [
                      DataCell(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Text(user.username, style: AppTheme.bodyMedium),
                                if (isSystemAdmin) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryBlue.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: AppColors.primaryBlue.withValues(
                                          alpha: 0.3,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      'SYSTEM',
                                      style: AppTheme.caption.copyWith(
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 9,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (user.fullName != null)
                              Text(user.fullName!, style: AppTheme.caption),
                          ],
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: user.isAdmin
                                ? AppColors.primaryBlue.withValues(alpha: 0.1)
                                : AppColors.textSecondary.withValues(
                                    alpha: 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            user.isAdmin ? 'Admin' : 'User',
                            style: AppTheme.caption.copyWith(
                              color: user.isAdmin
                                  ? AppColors.primaryBlue
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: user.isActive
                                ? AppColors.success.withValues(alpha: 0.1)
                                : AppColors.textMuted.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            user.isActive ? 'Active' : 'Disabled',
                            style: AppTheme.caption.copyWith(
                              color: user.isActive
                                  ? AppColors.success
                                  : AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          DateFormat('MMM d, y').format(user.createdAt),
                          style: AppTheme.bodySmall,
                        ),
                      ),
                      DataCell(
                        Text(
                          user.lastLogin != null
                              ? DateFormat('MMM d, y').format(user.lastLogin!)
                              : 'Never',
                          style: AppTheme.bodySmall.copyWith(
                            color: user.lastLogin != null
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: isSystemAdmin
                                  ? null
                                  : () => _showEditUserDialog(context, user),
                              tooltip: isSystemAdmin
                                  ? 'System admin cannot be edited'
                                  : 'Edit',
                            ),
                            IconButton(
                              icon: const Icon(Icons.lock_reset, size: 18),
                              onPressed: (isCurrentUser || isSystemAdmin)
                                  ? null
                                  : () => _resetPassword(user),
                              tooltip: isSystemAdmin
                                  ? 'System admin password cannot be reset'
                                  : (isCurrentUser
                                        ? 'Cannot reset your own password'
                                        : 'Reset Password'),
                            ),
                            IconButton(
                              icon: Icon(
                                user.isActive
                                    ? Icons.block
                                    : Icons.check_circle,
                                size: 18,
                              ),
                              onPressed: (isCurrentUser || isSystemAdmin)
                                  ? null
                                  : () => _toggleUserStatus(user),
                              tooltip: isSystemAdmin
                                  ? 'System admin cannot be disabled'
                                  : (user.isActive ? 'Disable' : 'Enable'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 18),
                              color: AppColors.danger,
                              onPressed: (isCurrentUser || isSystemAdmin)
                                  ? null
                                  : () => _deleteUser(user),
                              tooltip: isSystemAdmin
                                  ? 'System admin cannot be deleted'
                                  : (isCurrentUser
                                        ? 'Cannot delete your own account'
                                        : 'Delete'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAddUserDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddEditUserDialog(
        onSave: (username, password, fullName, role) async {
          try {
            await ref
                .read(usersControllerProvider)
                .createUser(
                  username: username,
                  password: password,
                  fullName: fullName,
                  role: role,
                );
            if (context.mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('User created successfully')),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: AppColors.danger,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _showEditUserDialog(BuildContext context, AppUser user) {
    showDialog(
      context: context,
      builder: (context) => AddEditUserDialog(
        user: user,
        onSave: (username, password, fullName, role) async {
          try {
            await ref
                .read(usersControllerProvider)
                .updateUser(
                  userId: user.id,
                  username: username,
                  fullName: fullName,
                  role: role,
                );
            if (context.mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('User updated successfully')),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: AppColors.danger,
                ),
              );
            }
          }
        },
      ),
    );
  }

  Future<void> _resetPassword(AppUser user) async {
    // Show password reset dialog
    final newPassword = await showDialog<String>(
      context: context,
      builder: (context) => _ResetPasswordDialog(user: user),
    );

    if (newPassword != null) {
      try {
        await ref
            .read(usersControllerProvider)
            .resetPassword(user.id, newPassword);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password reset successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  Future<void> _toggleUserStatus(AppUser user) async {
    final action = user.isActive ? 'disable' : 'enable';
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: '${action[0].toUpperCase()}${action.substring(1)} User',
      message: 'Are you sure you want to $action ${user.username}?',
      confirmText: action[0].toUpperCase() + action.substring(1),
      isDangerous: user.isActive,
    );

    if (confirmed) {
      try {
        await ref
            .read(usersControllerProvider)
            .setUserActive(user.id, !user.isActive);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('User ${action}d successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteUser(AppUser user) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Delete User',
      message:
          'Are you sure you want to delete ${user.username}? This action cannot be undone.',
      confirmText: 'Delete',
      isDangerous: true,
    );

    if (confirmed) {
      try {
        await ref.read(usersControllerProvider).deleteUser(user.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  final AppUser user;

  const _ResetPasswordDialog({required this.user});

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacing24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Reset Password', style: AppTheme.heading3),
                const SizedBox(height: AppTheme.spacing8),
                Text(
                  'Set a new password for ${widget.user.username}',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacing24),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing16),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirm = !_obscureConfirm;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppTheme.spacing12),
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          Navigator.of(context).pop(_passwordController.text);
                        }
                      },
                      child: const Text('Reset Password'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
