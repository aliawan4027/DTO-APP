import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';

class SidebarItem {
  final String label;
  final IconData icon;
  final String route;

  const SidebarItem({
    required this.label,
    required this.icon,
    required this.route,
  });
}

class SidebarNav extends StatelessWidget {
  final List<SidebarItem> items;
  final String currentRoute;

  const SidebarNav({
    super.key,
    required this.items,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sidebarW = Responsive.scale(AppTheme.sidebarWidth, sw);

    return Container(
      width: sidebarW,
      color: AppColors.sidebarDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: Responsive.scale(16, sw)),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.scale(10, sw),
                vertical: Responsive.scale(4, sw),
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isActive =
                    currentRoute == item.route ||
                    (item.route != '/coming-soon' &&
                        currentRoute.startsWith('${item.route}/'));
                return _SidebarNavItem(
                  item: item,
                  isActive: isActive,
                  onTap: () => context.go(item.route),
                  screenWidth: sw,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final SidebarItem item;
  final bool isActive;
  final VoidCallback onTap;
  final double screenWidth;

  const _SidebarNavItem({
    required this.item,
    required this.isActive,
    required this.onTap,
    required this.screenWidth,
  });

  @override
  Widget build(BuildContext context) {
    final sw = screenWidth;
    return Padding(
      padding: EdgeInsets.only(bottom: Responsive.scale(2, sw)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(7),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.scale(12, sw),
              vertical: Responsive.scale(10, sw),
            ),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.primaryBlue.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border: isActive
                  ? Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.4),
                    )
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: Responsive.scale(18, sw),
                  color: isActive
                      ? AppColors.primaryBlue
                      : Colors.white.withValues(alpha: 0.6),
                ),
                SizedBox(width: Responsive.scale(10, sw)),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: Responsive.scale(13, sw),
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                      color: isActive
                          ? AppColors.primaryBlue
                          : Colors.white.withValues(alpha: 0.85),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
