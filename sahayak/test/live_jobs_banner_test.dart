import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/features/home/live_jobs_banner.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/live_jobs_dashboard_screen.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/post_job_screen.dart';

void main() {
  testWidgets('Find Jobs shows an explicit error without a backend',
      (tester) async {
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

    expect(find.text('Live Jobs data could not be loaded.'), findsOneWidget);
  });

  testWidgets('Post Work Job opens the posting form', (tester) async {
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

    await tester.tap(find.text('Post Work Job'));
    await tester.pumpAndSettle();

    expect(
        find.text(
            'Post jobs and find workers completely FREE. No posting or hiring fees.'),
        findsOneWidget);
  });
}
