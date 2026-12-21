import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/live_jobs/domain/live_jobs_models.dart';
import '../../features/live_jobs/presentation/screens/job_applicants_screen.dart';
import '../../features/live_jobs/presentation/screens/job_details_screen.dart';
import '../../features/live_jobs/presentation/screens/live_jobs_dashboard_screen.dart';
import '../../features/live_jobs/presentation/screens/live_jobs_earnings_screen.dart';
import '../../features/live_jobs/presentation/screens/my_posted_jobs_screen.dart';
import '../../features/live_jobs/presentation/screens/my_work_screen.dart';
import '../../features/live_jobs/presentation/screens/nearby_jobs_map_screen.dart';
import '../../features/live_jobs/presentation/screens/notifications_screen.dart';
import '../../features/live_jobs/presentation/screens/post_job_screen.dart';
import '../../features/live_jobs/presentation/screens/worker_billing_screen.dart';
import '../../features/live_jobs/presentation/screens/worker_profile_screen.dart';
import '../../features/live_jobs/presentation/theme/live_jobs_theme.dart';
import '../../features/shell/placeholder_tabs.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Standalone GoRouter configuration.
/// When merging into your existing SAHAYAK app, copy [liveJobsRoutes] and add
/// the Live Jobs StatefulShellBranch as the 3rd tab in your existing shell.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/live-jobs',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _SahayakMainShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomePlaceholderTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/categories',
              builder: (context, state) => const CategoriesPlaceholderTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/live-jobs',
              builder: (context, state) => const LiveJobsDashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsPlaceholderTab(),
            ),
          ],
        ),
      ],
    ),
    ...liveJobsRoutes,
  ],
);

final List<RouteBase> liveJobsRoutes = [
  GoRoute(
    path: '/live-jobs/details/:jobId',
    builder: (context, state) => JobDetailsScreen(
      jobId: state.pathParameters['jobId']!,
    ),
  ),
  GoRoute(
    path: '/live-jobs/nearby-map',
    builder: (context, state) => const NearbyJobsMapScreen(),
  ),
  GoRoute(
    path: '/live-jobs/post',
    builder: (context, state) => const PostJobScreen(),
  ),
  GoRoute(
    path: '/live-jobs/post/success',
    builder: (context, state) => const PostWorkSuccessScreen(),
  ),
  GoRoute(
    path: '/live-jobs/my-posted',
    builder: (context, state) => const MyPostedJobsScreen(),
  ),
  GoRoute(
    path: '/live-jobs/applicants/:jobId',
    builder: (context, state) => JobApplicantsScreen(
      jobId: state.pathParameters['jobId']!,
    ),
  ),
  GoRoute(
    path: '/live-jobs/worker-profile/:workerId',
    builder: (context, state) => WorkerProfileScreen(
      workerId: state.pathParameters['workerId']!,
      jobId: state.uri.queryParameters['jobId'] ?? '',
      applicant: state.extra as JobApplicant?,
    ),
  ),
  GoRoute(
    path: '/live-jobs/my-work',
    builder: (context, state) => const MyWorkScreen(),
  ),
  GoRoute(
    path: '/live-jobs/earnings',
    builder: (context, state) => const LiveJobsEarningsScreen(),
  ),
  GoRoute(
    path: '/live-jobs/billing',
    builder: (context, state) => const WorkerBillingScreen(),
  ),
  GoRoute(
    path: '/live-jobs/notifications',
    builder: (context, state) => const LiveJobsNotificationsScreen(),
  ),
];

class _SahayakMainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const _SahayakMainShell({required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        backgroundColor: LiveJobsColors.cardWhite,
        indicatorColor: LiveJobsColors.softGreenSurface,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon:
                Icon(Icons.home, color: LiveJobsColors.primaryDarkGreen),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon:
                Icon(Icons.grid_view, color: LiveJobsColors.primaryDarkGreen),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Icon(Icons.work_outline_rounded),
            selectedIcon: Icon(Icons.work_rounded,
                color: LiveJobsColors.primaryDarkGreen),
            label: 'Live Work',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon:
                Icon(Icons.settings, color: LiveJobsColors.primaryDarkGreen),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
