import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/providers/auth_provider.dart';

class ComingSoonScreen extends ConsumerWidget {
  final String title;
  final String? route;
  final String subtitle;

  const ComingSoonScreen({
    super.key,
    required this.title,
    this.route,
    this.subtitle = 'This feature is coming soon',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).value;
    final isAdmin = currentUser?.isAdmin ?? false;

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: route ?? '/coming-soon',
      child: EmptyState(
        icon: Icons.construction,
        title: title,
        subtitle: subtitle,
        action: OutlinedButton.icon(
          onPressed: () {
            // Go back to main dashboard based on role
            if (isAdmin) {
              context.go('/admin');
            } else {
              context.go('/dashboard');
            }
          },
          icon: const Icon(Icons.arrow_back),
          label: Text('Back to ${isAdmin ? 'Admin' : 'Dashboard'}'),
        ),
      ),
    );
  }
}
