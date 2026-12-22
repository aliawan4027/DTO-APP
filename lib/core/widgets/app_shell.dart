import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../providers/sidebar_provider.dart';
import 'sidebar_nav.dart';
import 'app_header.dart';

/// Main application shell with sidebar and header.
///
/// [disableScroll] = true  → child fills the available bounded area directly
///   (no SingleChildScrollView, no extra Padding). The child is responsible
///   for its own scrolling and padding. Use this whenever the child contains
///   an Expanded / ListView that needs a tight height constraint.
///
/// [disableScroll] = false (default) → child is placed inside a
///   SingleChildScrollView with responsive padding.
class AppShell extends ConsumerWidget {
  final List<SidebarItem> sidebarItems;
  final String currentRoute;
  final Widget child;
  final bool disableScroll;
  final VoidCallback? onRefresh;

  const AppShell({
    super.key,
    required this.sidebarItems,
    required this.currentRoute,
    required this.child,
    this.disableScroll = false,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    final sidebarCollapsed = ref.watch(sidebarCollapsedProvider);
    final padding = Responsive.padding(screenWidth);
    final isCollapsed = sidebarCollapsed;
    final theme = Theme.of(context);

    // Responsive sidebar width
    final sidebarWidth = Responsive.scale(AppTheme.sidebarWidth, screenWidth);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Row(
        children: [
          // ── Sidebar ──────────────────────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isCollapsed ? 0 : sidebarWidth,
            child: ClipRect(
              child: SidebarNav(
                items: sidebarItems,
                currentRoute: currentRoute,
              ),
            ),
          ),

          // ── Main area ─────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                AppHeader(
                  onMenuToggle: () =>
                      ref.read(sidebarCollapsedProvider.notifier).toggle(),
                  isSidebarCollapsed: isCollapsed,
                  onRefresh: onRefresh,
                ),
                // This Expanded gives the child a tight, bounded height.
                Expanded(
                  child: disableScroll
                      // No wrapping at all – child owns its layout entirely.
                      ? child
                      // Scrollable screens get padding + scroll view.
                      : SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.all(padding),
                            child: child,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
