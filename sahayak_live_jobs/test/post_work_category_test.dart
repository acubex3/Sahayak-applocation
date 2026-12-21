import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak_live_jobs/features/live_jobs/domain/live_jobs_models.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/providers/live_jobs_providers.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/screens/post_job_screen.dart';

void main() {
  testWidgets('Other is shown last and its custom category is optional',
      (tester) async {
    _useSmallViewport(tester);
    await tester.pumpWidget(_postWorkScreen());
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Other')).dy,
      greaterThan(tester.getTopLeft(find.text('Plumber')).dy),
    );

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(find.text('Enter Work Category (Optional)'), findsOneWidget);

    await tester.enterText(_field('Enter work title'), 'Pet care');
    await tester.enterText(
      _field('Describe the work responsibilities'),
      'Care for a pet',
    );
    await tester.ensureVisible(find.text('Continue to Workers'));
    await tester.tap(find.text('Continue to Workers'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 • Worker Requirements'), findsOneWidget);
  });

  testWidgets('custom category rejects special-character-only input',
      (tester) async {
    _useSmallViewport(tester);
    await tester.pumpWidget(_postWorkScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Enter work title'), 'Pet care');
    await tester.enterText(_field('Enter Work Category (Optional)'), '!!!');
    await tester.enterText(
      _field('Describe the work responsibilities'),
      'Care for a pet',
    );
    await tester.ensureVisible(find.text('Continue to Workers'));
    await tester.tap(find.text('Continue to Workers'));
    await tester.pumpAndSettle();

    expect(find.text('Enter at least one letter or number.'), findsOneWidget);
    expect(find.text('Step 1 • Work Information'), findsOneWidget);
  });

  testWidgets('back from work success returns to the home route',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/success'),
              child: const Text('Open success'),
            ),
          ),
        ),
        GoRoute(
          path: '/success',
          builder: (context, state) => const PostWorkSuccessScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Open success'));
    await tester.pumpAndSettle();
    expect(find.text('Your Live Work is posted'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to Live Work').first);
    await tester.pumpAndSettle();

    expect(find.text('Open success'), findsOneWidget);
    expect(find.text('Your Live Work is posted'), findsNothing);
  });
}

Widget _postWorkScreen() {
  return ProviderScope(
    overrides: [
      liveJobsCategoriesProvider.overrideWith(
        (ref) async => const [
          LiveJobCategory(id: 'other', name: 'Others'),
          LiveJobCategory(id: 'plumber', name: 'Plumber'),
          LiveJobCategory(id: 'electrician', name: 'Electrician'),
        ],
      ),
    ],
    child: const MaterialApp(home: PostJobScreen()),
  );
}

void _useSmallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _field(String hint) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
    );
