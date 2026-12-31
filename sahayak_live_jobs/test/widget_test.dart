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

  testWidgets('dashboard shows all quick links for Sahayaks and opens routes',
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

    expect(find.text('My Work'), findsOneWidget);
    expect(find.text('My Posted Work'), findsOneWidget);
    expect(find.text('Live Work Earnings'), findsOneWidget);
    expect(find.text('My SAHAYAK Usage'), findsOneWidget);

    await tester.tap(find.text('My Work'));
    await tester.pumpAndSettle();
    expect(find.text('My Work destination'), findsOneWidget);
  });

  testWidgets('dashboard hides earnings and usage links for non-Sahayaks',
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

    expect(find.text('My Work'), findsOneWidget);
    expect(find.text('My Posted Work'), findsOneWidget);
    expect(find.text('Live Work Earnings'), findsNothing);
    expect(find.text('My SAHAYAK Usage'), findsNothing);
  });

  testWidgets('dashboard keeps quick links visible when the feed fails',
      (WidgetTester tester) async {
    final router = _dashboardRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveJobsFeedProvider.overrideWith((ref) async {
            throw Exception('service unavailable');
          }),
          liveJobsIsSahayakProvider.overrideWith((ref) => true),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live Work data could not be loaded.'), findsOneWidget);
    expect(find.text('My Work'), findsOneWidget);
    expect(find.text('My Posted Work'), findsOneWidget);
    expect(find.text('Live Work Earnings'), findsOneWidget);
    expect(find.text('My SAHAYAK Usage'), findsOneWidget);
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
