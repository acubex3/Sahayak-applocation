import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/core/widgets/app_dialogs.dart';
import 'package:sahayak/core/widgets/async_states.dart';

void main() {
  testWidgets('free acceptance error opens centered dialog and Choose Plan',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => runUserAction(
                  context,
                  () async => throw const BookingException(
                    'Your 3 free booking acceptances are used. Choose a subscription to accept more bookings.',
                  ),
                ),
                child: const Text('Accept'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/subscriptions',
          builder: (_, __) =>
              const Scaffold(body: Text('Choose Your Plan screen')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(find.text('Free acceptances used'), findsOneWidget);
    expect(
      find.text(
        'Your 3 free booking acceptances are used. Choose a subscription to accept more bookings.',
      ),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Choose Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Your Plan screen'), findsOneWidget);
  });

  testWidgets('critical alert can be dismissed in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAppAlertDialog(
                context,
                title: 'Dismissible',
                message: 'A critical error message.',
                primaryLabel: 'Continue',
                onPrimary: () {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Dismissible'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Dismissible'), findsNothing);
  });
}
