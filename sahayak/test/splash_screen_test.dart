import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/splash/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RestoredSession extends SessionNotifier {
  @override
  Future<Session> restore() async =>
      const Session(role: UserRole.customer, id: 'user', name: 'Test');
}

void main() {
  testWidgets('shows the loading screen immediately and restores the session',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final router = GoRouter(initialLocation: '/splash', routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/home', builder: (_, __) => const Text('Customer home')),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(ProviderScope(
      overrides: [sessionProvider.overrideWith(_RestoredSession.new)],
      child: MaterialApp.router(routerConfig: router),
    ));
    expect(find.bySemanticsLabel('SAHAYAK logo'), findsOneWidget);
    final poweredBy = find.text('Powered by AcubeX');
    expect(poweredBy, findsOneWidget);
    expect(tester.widget<Text>(poweredBy).style?.color, Colors.black);
    final poweredByRect = tester.getRect(poweredBy);
    final screenSize = tester.getSize(find.byType(Scaffold));
    expect(poweredByRect.bottom, greaterThan(screenSize.height - 40));
    expect(find.text('Customer home'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();
    expect(find.text('Customer home'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.windows}));
}
