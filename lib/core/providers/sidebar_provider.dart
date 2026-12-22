import 'package:flutter_riverpod/flutter_riverpod.dart';

final sidebarCollapsedProvider =
    StateNotifierProvider<SidebarCollapsedNotifier, bool>(
      (ref) => SidebarCollapsedNotifier(),
    );

class SidebarCollapsedNotifier extends StateNotifier<bool> {
  // Start open by default; AppShell no longer fights the user
  SidebarCollapsedNotifier() : super(false);

  void toggle() => state = !state;

  void setCollapsed(bool v) => state = v;
}
