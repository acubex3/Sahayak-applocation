import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/features/home/live_jobs_banner.dart';
import 'package:sahayak_live_jobs/features/live_jobs/domain/live_jobs_models.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/providers/live_jobs_providers.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/live_jobs_dashboard_screen.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/my_work_screen.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/post_job_screen.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/widgets/live_jobs_widgets.dart';

void main() {
  testWidgets('Find Jobs shows an explicit error without a backend', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: LiveJobsBanner()),
        ),
        GoRoute(
          path: '/live-jobs',
          builder: (_, __) => const LiveJobsDashboardScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );

    await tester.tap(find.text('Find Jobs'));
    await tester.pumpAndSettle();

    expect(find.text('Live Work data could not be loaded.'), findsOneWidget);
  });

  testWidgets('Post a Job opens the posting form', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: LiveJobsBanner()),
        ),
        GoRoute(
          path: '/live-jobs/post',
          builder: (_, __) => const PostJobScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );

    await tester.tap(find.text('Post a Job'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Posting requires an active Live Work posting plan or Admin-granted free access.',
      ),
      findsOneWidget,
    );
    expect(find.text('View posting plans'), findsOneWidget);
  });

  testWidgets('Live Work plans opens subscription plans', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: LiveJobsBanner()),
        ),
        GoRoute(
          path: '/live-jobs/subscriptions',
          builder: (_, __) =>
              const Scaffold(body: Text('Subscription plans destination')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );

    await tester.tap(find.text('Live Work plans'));
    await tester.pumpAndSettle();

    expect(find.text('Subscription plans destination'), findsOneWidget);
  });

  testWidgets('My Work opens accepted work and estimated earnings', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: LiveJobsBanner()),
        ),
        GoRoute(
          path: '/live-jobs/my-work',
          builder: (_, __) => const MyWorkScreen(),
        ),
        GoRoute(
          path: '/live-jobs/earnings',
          builder: (_, __) =>
              const Scaffold(body: Text('Earnings destination')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workerWorkItemsProvider.overrideWith(
            (ref) async => [
              WorkerWorkItem(
                id: 'assignment-1',
                jobId: 'job-1',
                title: 'Kitchen assistant',
                dailyRateInr: 600,
                totalDays: 2,
                clientName: 'Asha',
                clientMobile: null,
                locationLabel: 'Bengaluru',
                locationAddress: 'Koramangala, Bengaluru',
                status: WorkerAssignmentStatus.upcoming,
                badgeLabel: 'Upcoming',
                paymentStatus: ClientPaymentStatus.notTracked,
                startDate: DateTime(2026, 12, 24),
              ),
            ],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.tap(find.text('My Work').first);
    await tester.pumpAndSettle();

    expect(find.text('Kitchen assistant'), findsOneWidget);
    expect(find.text('Client: Asha • Bengaluru'), findsOneWidget);
    expect(find.text('₹600/day • 2 days • ₹1200 estimated'), findsOneWidget);
    expect(
      tester
          .widget<LiveJobsFilterChipRow>(find.byType(LiveJobsFilterChipRow))
          .labels,
      ['My Work', 'Earnings'],
    );
    expect(find.text('My Accepted'), findsNothing);
    expect(find.text('Completed'), findsNothing);

    await tester.tap(find.text('Earnings'));
    await tester.pumpAndSettle();

    expect(find.text('Earnings destination'), findsOneWidget);
  });
}
