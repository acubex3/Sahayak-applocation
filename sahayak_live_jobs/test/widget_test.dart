// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:sahayak_live_jobs/main.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/providers/live_jobs_providers.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/live_jobs_dashboard_screen.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/widgets/live_jobs_widgets.dart';

void main() {
  testWidgets('Live Work app reports an unconfigured API',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: SahayakLiveJobsApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live Work'), findsWidgets);
    expect(find.text('Live Work data could not be loaded.'), findsOneWidget);
  });

  testWidgets('dashboard profile menu shows Sahayak links and opens routes',
      (WidgetTester tester) async {
    final router = _dashboardRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveJobsFeedProvider.overrideWith((ref) async => const []),
          liveJobsIsSahayakProvider.overrideWith((ref) => true),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No jobs found'), findsOneWidget);
    expect(find.text('Search jobs...'), findsOneWidget);
    expect(find.text('Your Live Work'), findsNothing);

    await tester.tap(find.byType(LiveJobsAvatar));
    await tester.pumpAndSettle();
    expect(find.text('My Work'), findsOneWidget);
    expect(find.text('My Posted Work'), findsOneWidget);
    expect(find.text('Live Work Earnings'), findsOneWidget);
    expect(find.text('My SAHAYAK Usage'), findsOneWidget);

    await tester.tap(find.text('My Work'));
    await tester.pumpAndSettle();
    expect(find.text('My Work destination'), findsOneWidget);
  });

  testWidgets('dashboard profile menu hides Sahayak links for customers',
      (WidgetTester tester) async {
    final router = _dashboardRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveJobsFeedProvider.overrideWith((ref) async => const []),
          liveJobsIsSahayakProvider.overrideWith((ref) => false),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LiveJobsAvatar));
    await tester.pumpAndSettle();

    expect(find.text('My Work'), findsOneWidget);
    expect(find.text('My Posted Work'), findsOneWidget);
    expect(find.text('Live Work Earnings'), findsNothing);
    expect(find.text('My SAHAYAK Usage'), findsNothing);
  });

  testWidgets('back button falls back to the Live Work dashboard',
      (WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/live-jobs/my-work',
      routes: [
        GoRoute(
          path: '/live-jobs',
          builder: (_, __) => const Scaffold(body: Text('Dashboard')),
        ),
        GoRoute(
          path: '/live-jobs/my-work',
          builder: (context, _) => Scaffold(
            body: LiveJobsCircleIconButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => popOrGoToLiveJobsDashboard(context),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
  });
}

GoRouter _dashboardRouter() => GoRouter(
      initialLocation: '/live-jobs',
      routes: [
        GoRoute(
          path: '/live-jobs',
          builder: (_, __) => const LiveJobsDashboardScreen(),
        ),
        GoRoute(
          path: '/live-jobs/my-work',
          builder: (_, __) => const Scaffold(body: Text('My Work destination')),
        ),
        GoRoute(
          path: '/live-jobs/my-posted',
          builder: (_, __) =>
              const Scaffold(body: Text('My Posted Work destination')),
        ),
        GoRoute(
          path: '/live-jobs/earnings',
          builder: (_, __) =>
              const Scaffold(body: Text('Live Work Earnings destination')),
        ),
        GoRoute(
          path: '/live-jobs/billing',
          builder: (_, __) =>
              const Scaffold(body: Text('My SAHAYAK Usage destination')),
        ),
      ],
    );
