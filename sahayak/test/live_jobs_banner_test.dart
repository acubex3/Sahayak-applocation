import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/features/home/live_jobs_banner.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/live_jobs_dashboard_screen.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/post_job_screen.dart';

void main() {
  testWidgets('Find Work shows an explicit error without a backend',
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

    await tester.tap(find.text('Find Work'));
    await tester.pumpAndSettle();

    expect(find.text('Live Work data could not be loaded.'), findsOneWidget);
  });

  testWidgets('Post Work opens the posting form', (tester) async {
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

    await tester.tap(find.text('Post Work'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Posting requires an active Live Work posting plan or Admin-granted free access.',
      ),
      findsOneWidget,
    );
    expect(find.text('View posting plans'), findsOneWidget);
  });
}
