import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/steel_rate_card_screen.dart';
import '../../features/admin/presentation/purlin_section_management_screen.dart';
import '../../features/admin/presentation/cost_matrix_screen.dart';
import '../../features/admin/presentation/admin_settings_screen.dart';
import '../../features/dashboard/presentation/user_dashboard_screen.dart';
import '../../features/dashboard/presentation/history_log_screen.dart';
import '../../features/dashboard/presentation/coming_soon_screen.dart';
import '../../features/projects/presentation/create_project_screen.dart';
import '../../features/project_details/presentation/project_details_screen.dart';
import '../../features/steel/presentation/steel_tonnage_screen.dart';
import '../../features/steel/presentation/steel_tonnage_details_screen.dart';
import '../../features/steel/presentation/steel_tonnage_view_screen.dart';
import '../../features/purlins/presentation/purlins_screen.dart';
import '../../features/additional_items/presentation/additional_costs_screen.dart';
import '../../features/extra_costs/presentation/extra_costs_screen.dart';
import '../../features/exports/presentation/project_export_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/project_cost_summary/presentation/project_cost_summary_screen.dart';
import '../providers/auth_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final currentUserAsync = ref.watch(currentUserProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final currentUser = currentUserAsync.value;
      final isLoginRoute = state.matchedLocation == '/login';

      // Not authenticated
      if (currentUser == null) {
        return isLoginRoute ? null : '/login';
      }

      // Authenticated - redirect from login
      if (isLoginRoute) {
        return currentUser.isAdmin ? '/admin' : '/dashboard';
      }

      // Role-based access
      final isAdminRoute = state.matchedLocation.startsWith('/admin');
      if (isAdminRoute && !currentUser.isAdmin) {
        return '/dashboard'; // Users cannot access admin routes
      }

      return null; // No redirect needed
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const LoginScreen()),
      ),
      GoRoute(
        path: '/admin',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const AdminDashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/steel-rate-card',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const SteelRateCardScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/purlin-sections',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const PurlinSectionManagementScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/cost-matrix',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const CostMatrixScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/settings',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const AdminSettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/dashboard',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const UserDashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/create-project',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const CreateProjectScreen(),
        ),
      ),
      GoRoute(
        path: '/projects',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ProjectDetailsScreen(),
        ),
      ),
      GoRoute(
        path: '/history-log',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const HistoryLogScreen(),
        ),
      ),
      GoRoute(
        path: '/steel',
        pageBuilder: (context, state) {
          final projectKey = state.uri.queryParameters['projectKey'];
          return NoTransitionPage(
            key: state.pageKey,
            child: SteelTonnageScreen(initialProjectKey: projectKey),
          );
        },
      ),
      GoRoute(
        path: '/steel/details',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const SteelTonnageDetailsScreen(),
        ),
      ),
      GoRoute(
        path: '/steel/view/:entryId',
        pageBuilder: (context, state) {
          final entryId = state.pathParameters['entryId']!;
          return NoTransitionPage(
            key: state.pageKey,
            child: SteelTonnageViewScreen(entryId: entryId),
          );
        },
      ),
      GoRoute(
        path: '/purlins',
        pageBuilder: (context, state) {
          final projectKey = state.uri.queryParameters['projectKey'];
          return NoTransitionPage(
            key: state.pageKey,
            child: PurlinsScreen(initialProjectKey: projectKey),
          );
        },
      ),
      GoRoute(
        path: '/purlins/details',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ComingSoonScreen(
            title: 'Purlins Details',
            route: '/purlins/details',
          ),
        ),
      ),
      GoRoute(
        path: '/additional-items',
        pageBuilder: (context, state) {
          final projectKey = state.uri.queryParameters['projectKey'];
          return NoTransitionPage(
            key: state.pageKey,
            child: AdditionalCostsScreen(initialProjectKey: projectKey),
          );
        },
      ),
      GoRoute(
        path: '/additional-items/details',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ComingSoonScreen(
            title: 'Additional Items Details',
            route: '/additional-items/details',
          ),
        ),
      ),
      GoRoute(
        path: '/extra-costs',
        pageBuilder: (context, state) {
          final projectKey = state.uri.queryParameters['projectKey'];
          return NoTransitionPage(
            key: state.pageKey,
            child: ExtraCostsScreen(initialProjectKey: projectKey),
          );
        },
      ),
      GoRoute(
        path: '/pms',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ComingSoonScreen(
            title: 'PMS',
            subtitle: 'Working under process',
            route: '/pms',
          ),
        ),
      ),
      GoRoute(
        path: '/extra-costs/details',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ComingSoonScreen(
            title: 'Extra Costs Details',
            route: '/extra-costs/details',
          ),
        ),
      ),
      GoRoute(
        path: '/export-excel',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ProjectExportScreen(format: ProjectExportFormat.excel),
        ),
      ),
      GoRoute(
        path: '/export-pdf',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ProjectExportScreen(format: ProjectExportFormat.pdf),
        ),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const SettingsScreen()),
      ),
      GoRoute(
        path: '/project-cost-summary',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: ProjectCostSummaryScreen(
            initialProjectKey: state.uri.queryParameters['projectKey'],
          ),
        ),
      ),
      GoRoute(
        path: '/project-cost-summary/details',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ComingSoonScreen(
            title: 'Project Cost Summary Details',
            route: '/project-cost-summary/details',
          ),
        ),
      ),
    ],
  );
});
