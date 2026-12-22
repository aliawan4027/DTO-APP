import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';

class AppHeader extends ConsumerWidget {
  final VoidCallback onMenuToggle;
  final bool isSidebarCollapsed;
  final VoidCallback? onRefresh;

  const AppHeader({
    super.key,
    required this.onMenuToggle,
    this.isSidebarCollapsed = false,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).value;
    final isDarkMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final sw = MediaQuery.of(context).size.width;
    final headerH = Responsive.scale(AppTheme.headerHeight, sw);

    return Container(
      height: headerH,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: isDarkMode ? AppColors.darkBorder : AppColors.border,
          ),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: Responsive.scale(20, sw)),
      child: Row(
        children: [
          // ── burger ──────────────────────────────────────────
          InkWell(
            onTap: onMenuToggle,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: EdgeInsets.all(Responsive.scale(8, sw)),
              child: Icon(
                isSidebarCollapsed ? Icons.menu : Icons.menu_open,
                size: Responsive.scale(22, sw),
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
          ),

          const Spacer(),

          // ── refresh button ──────────────────────────────────
          if (onRefresh != null) ...[
            Tooltip(
              message: 'Refresh Data',
              child: InkWell(
                onTap: onRefresh,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: EdgeInsets.all(Responsive.scale(8, sw)),
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? AppColors.darkSurface
                        : AppColors.pageBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDarkMode
                          ? AppColors.darkBorder
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    Icons.refresh,
                    size: Responsive.scale(20, sw),
                    color: isDarkMode
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            SizedBox(width: Responsive.scale(12, sw)),
          ],

          // ── theme toggle button ─────────────────────────────
          Tooltip(
            message: isDarkMode
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
            child: InkWell(
              onTap: () => ref.read(themeModeProvider.notifier).toggleTheme(),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: EdgeInsets.all(Responsive.scale(8, sw)),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? AppColors.darkSurface
                      : AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDarkMode ? AppColors.darkBorder : AppColors.border,
                  ),
                ),
                child: Icon(
                  isDarkMode ? Icons.light_mode : Icons.dark_mode,
                  size: Responsive.scale(20, sw),
                  color: isDarkMode
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),

          SizedBox(width: Responsive.scale(16, sw)),

          // ── user chip (click → dropdown → logout) ───────────
          if (currentUser != null)
            _UserChip(
              username: currentUser.fullName?.isNotEmpty == true
                  ? currentUser.fullName!
                  : currentUser.username,
              isAdmin: currentUser.isAdmin,
              onLogout: () => _confirmLogout(context, ref),
              screenWidth: sw,
            ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authControllerProvider).signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

// ── User chip with dropdown ────────────────────────────────────────────────

class _UserChip extends ConsumerWidget {
  final String username;
  final bool isAdmin;
  final VoidCallback onLogout;
  final double screenWidth;

  const _UserChip({
    required this.username,
    required this.isAdmin,
    required this.onLogout,
    required this.screenWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final sw = screenWidth;
    final fontSize = Responsive.scale(13, sw);

    return PopupMenuButton<String>(
      offset: Offset(0, Responsive.scale(44, sw)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 4,
      onSelected: (v) {
        if (v == 'logout') onLogout();
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.scale(16, sw),
            vertical: Responsive.scale(10, sw),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                username,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: Responsive.scale(14, sw),
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              SizedBox(height: Responsive.scale(2, sw)),
              Text(
                isAdmin ? 'Administrator' : 'User',
                style: TextStyle(
                  fontSize: Responsive.scale(12, sw),
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 17, color: AppColors.danger),
              SizedBox(width: 10),
              Text(
                'Logout',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.scale(12, sw),
          vertical: Responsive.scale(8, sw),
        ),
        decoration: BoxDecoration(
          color: isDarkMode ? AppColors.darkSurface : AppColors.pageBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDarkMode ? AppColors.darkBorder : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: Responsive.scale(14, sw),
              backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.15),
              child: Text(
                username.isNotEmpty ? username[0].toUpperCase() : '?',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            SizedBox(width: Responsive.scale(8, sw)),
            Text(
              username,
              style: TextStyle(
                fontSize: Responsive.scale(14, sw),
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            SizedBox(width: Responsive.scale(6, sw)),
            Icon(
              Icons.expand_more,
              size: Responsive.scale(16, sw),
              color: theme.textTheme.bodySmall?.color,
            ),
          ],
        ),
      ),
    );
  }
}
