import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak_live_jobs/app/router/app_router.dart'
    show liveJobsRoutes;
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/live_jobs_dashboard_screen.dart';

import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/signup.dart';
import '../../features/auth/complete_profile_screen.dart';
import '../../features/auth/auth_required_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/booking/booking_detail_screen.dart';
import '../../features/booking/booking_screen.dart';
import '../../features/booking/track_sahayak_map_screen.dart';
import '../../features/bookings/bookings_screen.dart';
import '../../features/favourites/favourites_screen.dart';
import '../../features/home/guest_home_screen.dart';
import '../../features/home/user_home_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/partner/completion_form_screen.dart';
import '../../features/partner/edit_partner_profile_screen.dart';
import '../../features/partner/partner_booking_screen.dart';
import '../../features/partner/partner_earnings_screen.dart';
import '../../features/partner/partner_home_screen.dart';
import '../../features/partner/partner_jobs_screen.dart';
import '../../features/partner/partner_profile_screen.dart';
import '../../features/partner/partner_nominee_screen.dart';
import '../../features/partner/partner_rates_screen.dart';
import '../../features/partner/partner_add_service_screen.dart';
import '../../features/partner/subscription_plans_screen.dart';
import '../../features/partner/working_hours_screen.dart';
import '../../features/partner/work_profile_screen.dart';
import '../../features/payments/payment_history_screen.dart';
import '../../features/payments/live_work_subscription_screen.dart';
import '../../features/profile/edit_user_profile_screen.dart';
import '../../features/profile/guest_profile_screen.dart';
import '../../features/profile/legal_policies_screen.dart';
import '../../features/profile/security_screen.dart';
import '../../features/profile/user_profile_screen.dart';
import '../../features/sahayak/sahayak_details_screen.dart';
import '../../features/search/category_results_screen.dart';
import '../../features/search/result_filters.dart';
import '../../features/search/search_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/signup/password_step_screen.dart';
import '../../features/signup/personal_step_screen.dart';
import '../../features/signup/professional_step_screen.dart';
import '../../features/signup/registration_done_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/support/help_support_screen.dart';
import '../../features/raju/raju_screen.dart';
import 'route_names.dart';

final GlobalKey<NavigatorState> _rootKey = GlobalKey<NavigatorState>();

GoRoute _categoryRoute(String basePath, bool isGuest) => GoRoute(
  path: 'category/:id',
  builder: (context, state) => CategoryResultsScreen(
    categoryId: state.pathParameters['id']!,
    basePath: basePath,
    isGuest: isGuest,
    initialFilters: state.extra is ResultFilters
        ? state.extra! as ResultFilters
        : const ResultFilters(),
  ),
);

bool _isPartnerOnly(String loc) =>
    loc.startsWith('/p/') ||
    loc.startsWith('/partner/') ||
    loc == RouteNames.subscriptions ||
    loc == '/live-jobs/earnings' ||
    loc == '/live-jobs/billing';

bool _isCustomerOnly(String loc) =>
    loc == RouteNames.customerHome ||
    loc == RouteNames.customerSearch ||
    loc.startsWith('/search/') ||
    loc == RouteNames.customerBookings ||
    loc == RouteNames.customerProfile ||
    loc == RouteNames.notifications ||
    loc == RouteNames.favourites ||
    loc == RouteNames.editProfile ||
    loc.startsWith('/live-jobs/worker-profile/') ||
    loc.startsWith('/book/') ||
    loc.startsWith('/booking/');

/// Role-based route guard (client side only; the backend must enforce the
/// same rules on every API call).
String? _guard(Session s, String loc) {
  final role = s.role;
  if (role != UserRole.guest && !s.profileComplete) {
    return loc == RouteNames.completeProfile
        ? null
        : RouteNames.completeProfile;
  }
  if (loc == RouteNames.completeProfile) {
    if (role == UserRole.guest) return RouteNames.login;
    return role == UserRole.partner
        ? RouteNames.partnerHome
        : RouteNames.customerHome;
  }
  if (_isPartnerOnly(loc) && role != UserRole.partner) {
    return role == UserRole.guest ? RouteNames.login : RouteNames.customerHome;
  }
  if (_isCustomerOnly(loc) && role != UserRole.customer) {
    return role == UserRole.guest ? RouteNames.login : RouteNames.partnerHome;
  }
  if (loc == '/live-jobs/notifications' && role == UserRole.guest) {
    return RouteNames.login;
  }
  if (loc == '/live-jobs/subscriptions' && role == UserRole.guest) {
    return RouteNames.login;
  }
  if (loc == RouteNames.security && role == UserRole.guest) {
    return RouteNames.login;
  }
  if (loc.startsWith('/g/') && role != UserRole.guest) {
    return role == UserRole.partner
        ? RouteNames.partnerHome
        : RouteNames.customerHome;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<Session>(sessionProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: RouteNames.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        _guard(ref.read(sessionProvider), state.matchedLocation),
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => context.go(RouteNames.guestHome),
          child: const Text('Page not found. Go home'),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: RouteNames.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (_, state) => OnboardingScreen(
          replay: state.uri.queryParameters['replay'] == '1',
        ),
      ),
      GoRoute(
        path: RouteNames.authRequired,
        builder: (_, state) => AuthRequiredScreen(
          message:
              state.extra as String? ??
              'Sign in or create an account to continue.',
        ),
      ),
      GoRoute(path: RouteNames.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: RouteNames.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: RouteNames.completeProfile,
        builder: (_, __) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),

      // ---- Sahayak signup (3 steps)
      GoRoute(
        path: RouteNames.partnerSignupPersonal,
        builder: (_, __) => const PersonalStepScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerSignupProfessional,
        builder: (_, __) => const ProfessionalStepScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerSignupPassword,
        builder: (_, __) => const PasswordStepScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerSignupDone,
        builder: (_, state) => RegistrationDoneScreen(
          result: state.extra is RegistrationResult
              ? state.extra! as RegistrationResult
              : null,
        ),
      ),

      GoRoute(
        path: '/sahayak/:id',
        builder: (_, state) =>
            SahayakDetailsScreen(sahayakId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/book/:id',
        builder: (_, state) => BookingScreen(
          sahayakId: state.pathParameters['id']!,
          initialRate:
              int.tryParse(state.uri.queryParameters['rate'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/booking/:id',
        builder: (_, state) =>
            BookingDetailScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/booking/:id/map',
        builder: (_, state) =>
            TrackSahayakMapScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/p/booking/:id',
        builder: (_, state) =>
            PartnerBookingScreen(bookingId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'complete',
            builder: (_, state) =>
                CompletionFormScreen(bookingId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerNotifications,
        builder: (_, __) => const NotificationsScreen(partner: true),
      ),
      GoRoute(
        path: RouteNames.security,
        builder: (_, __) => const SecurityScreen(),
      ),
      GoRoute(
        path: RouteNames.legal,
        builder: (_, state) => LegalPoliciesScreen(
          initialSection: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: RouteNames.support,
        builder: (_, __) => const HelpSupportScreen(),
      ),
      GoRoute(path: RouteNames.raju, builder: (_, __) => const RajuScreen()),
      GoRoute(
        path: RouteNames.payments,
        builder: (_, __) => const PaymentHistoryScreen(),
      ),
      GoRoute(
        path: RouteNames.favourites,
        builder: (_, __) => const FavouritesScreen(),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        builder: (_, __) => const EditUserProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.subscriptions,
        builder: (_, __) => const SubscriptionPlansScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerEditProfile,
        builder: (_, __) => const EditPartnerProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerNominee,
        builder: (_, __) => const PartnerNomineeScreen(),
      ),
      GoRoute(
        path: RouteNames.partnerWorkingHours,
        builder: (_, __) => const WorkingHoursScreen(),
      ),
      GoRoute(
        path: '/live-jobs',
        builder: (_, __) => const LiveJobsDashboardScreen(),
      ),
      GoRoute(
        path: '/live-jobs/subscriptions',
        builder: (_, state) => LiveWorkSubscriptionScreen(
          initialScope: state.uri.queryParameters['scope'] ?? 'POST',
        ),
      ),
      ...liveJobsRoutes,
      GoRoute(
        path: '/p/work-profile',
        builder: (_, __) => const WorkProfileScreen(),
      ),
      GoRoute(
        path: '/p/services-rates',
        builder: (_, __) => const PartnerRatesScreen(),
      ),
      GoRoute(
        path: '/p/add-service',
        builder: (_, __) => const PartnerAddServiceScreen(),
      ),

      // ---- Guest shell
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) =>
            AppShell(shell: shell, items: AppShell.guestItems),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.guestHome,
                builder: (_, __) => const GuestHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.guestSearch,
                builder: (_, __) => const SearchScreen(
                  basePath: RouteNames.guestSearch,
                  isGuest: true,
                ),
                routes: [_categoryRoute(RouteNames.guestSearch, true)],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.guestProfile,
                builder: (_, __) => const GuestProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ---- Customer shell
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => AppShell(
          shell: shell,
          items: AppShell.customerItems,
          showRaju: true,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.customerHome,
                builder: (_, __) => const UserHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.customerSearch,
                builder: (_, __) => const SearchScreen(
                  basePath: RouteNames.customerSearch,
                  isGuest: false,
                ),
                routes: [_categoryRoute(RouteNames.customerSearch, false)],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.customerBookings,
                builder: (_, __) => const BookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.customerProfile,
                builder: (_, __) => const UserProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ---- Partner (Sahayak) shell
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => AppShell(
          shell: shell,
          items: AppShell.partnerItems,
          showRaju: true,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.partnerHome,
                builder: (_, __) => const PartnerHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.partnerJobs,
                builder: (_, __) => const PartnerJobsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.partnerEarnings,
                builder: (_, __) => const PartnerEarningsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.partnerProfile,
                builder: (_, __) => const PartnerProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
