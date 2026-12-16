import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak/app/config/app_config.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/network/api_endpoints.dart';
import 'package:sahayak/core/services/app_info_service.dart';
import 'package:sahayak/core/widgets/common.dart';
import 'package:sahayak/core/widgets/language_picker.dart';
import 'package:sahayak/core/widgets/marketplace_widgets.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/raju/raju_screen.dart';

class _CustomerSessionNotifier extends SessionNotifier {
  @override
  Session build() =>
      const Session(role: UserRole.customer, id: 'customer-1', name: 'Asha');
}

class _UserProfileNotifier extends UserProfileNotifier {
  @override
  Future<UserProfileData> build() async => const UserProfileData(
        id: 'customer-1',
        fullName: 'Asha Sharma',
        mobile: '9876543210',
        email: 'asha@example.test',
        address: '12 Park Road',
        locationLabel: '12 Park Road',
      );
}

Map<String, dynamic> _bookingJson({
  required String id,
  required String reference,
  String status = 'pending',
}) =>
    {
      'id': id,
      'reference': reference,
      'customerId': 'customer-1',
      'customerName': 'Asha',
      'customerPhone': '',
      'sahayakId': 'partner-1',
      'sahayakName': 'Nisha',
      'sahayakTitle': '',
      'sahayakPhone': '',
      'categoryName': 'Plumbing',
      'service': 'Tap repair',
      'requirements': '',
      'address': '12 Park Road',
      'scheduledAt': '2026-12-17T10:00:00Z',
      'baseAmount': 500,
      'status': status,
      'createdAt': '2026-12-16T10:00:00Z',
    };

void main() {
  testWidgets('opening an FAQ closes the previously opened FAQ',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FaqList(
            items: [
              FaqItem('First question', 'First answer'),
              FaqItem('Second question', 'Second answer'),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('First question'));
    await tester.pumpAndSettle();
    expect(find.text('First answer'), findsOneWidget);

    await tester.tap(find.text('Second question'));
    await tester.pumpAndSettle();
    expect(find.text('First answer'), findsNothing);
    expect(find.text('Second answer'), findsOneWidget);
  });

  testWidgets('language selection opens as a full-screen page', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: TextButton(
                onPressed: () => showLanguageSheet(context, ref),
                child: const Text('Open languages'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open languages'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Choose your language'), findsOneWidget);
  });

  testWidgets('Meta ad slot supports injected placements and fallback',
      (tester) async {
    AppConfig.applyRuntimeConfig({
      'ads': {
        'enabled': true,
        'provider': 'ADMOB',
        'nativeEnabled': true,
        'nativeAdUnitId': 'test-native-unit',
      },
    });
    addTearDown(() {
      AppConfig.adsEnabled = false;
      AppConfig.adProvider = 'NONE';
      AppConfig.advertisement = const {};
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metaAdBuilderProvider.overrideWithValue(
            (_, placementId, __) => Text('Meta placement: $placementId'),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: MetaAdSlot(
              placementId: 'customer-home-inline',
              fallback: Text('Fallback ad'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Meta placement: customer-home-inline'), findsOneWidget);
    expect(find.text('Fallback ad'), findsNothing);

    AppConfig.applyRuntimeConfig({
      'ads': {'enabled': false}
    });
    await tester.pumpAndSettle();

    expect(find.text('Fallback ad'), findsOneWidget);
  });

  testWidgets('disabled ad placements do not invoke the ad builder',
      (tester) async {
    AppConfig.adsEnabled = false;
    var builderCalled = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metaAdBuilderProvider.overrideWithValue((_, __, ___) {
            builderCalled = true;
            return const Text('Ad');
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: MetaAdSlot(
              placementId: 'customer-home-inline',
              fallback: Text('Fallback ad'),
            ),
          ),
        ),
      ),
    );

    expect(builderCalled, isFalse);
    expect(find.text('Fallback ad'), findsOneWidget);
  });

  test('app version display omits the build number', () {
    const version = AppVersionInfo(
      appName: 'SAHAYAK',
      version: '1.2.3',
      buildNumber: '45',
    );
    expect(version.formatted, 'Version 1.2.3');
  });

  testWidgets('Raju answers greetings and logout help', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sahayaksProvider(null).overrideWith(
            (ref) async => const <Sahayak>[],
          ),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Good Afternoon');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(
        find.text('Good afternoon! How can I help you today?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Where is Logout?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(
      find.text(
          'I can take you there. Tap "Open Security & Privacy" below when you are ready.'),
      findsOneWidget,
    );
    expect(find.text('Open Security & Privacy'), findsOneWidget);
  });

  testWidgets('Raju action buttons navigate to their destination',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/raju',
      routes: [
        GoRoute(
          path: '/raju',
          builder: (_, __) => const RajuScreen(),
        ),
        GoRoute(
          path: '/security',
          builder: (_, __) =>
              const Scaffold(body: Text('Security destination')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sahayaksProvider(null).overrideWith((ref) async => const []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Where is Logout?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Security & Privacy'));
    await tester.pumpAndSettle();

    expect(find.text('Security destination'), findsOneWidget);
  });

  testWidgets('Raju opens an owned booking for cancellation review only',
      (tester) async {
    final httpClient = MockClient((request) async {
      expect(request.url.path, '/api/v1${ApiEndpoints.bookings}');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'items': [
              _bookingJson(id: 'booking-1', reference: 'SHY-2026-1'),
            ],
            'hasMore': false,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: httpClient,
    );
    addTearDown(api.close);
    final router = GoRouter(
      initialLocation: '/raju',
      routes: [
        GoRoute(path: '/raju', builder: (_, __) => const RajuScreen()),
        GoRoute(
          path: '/booking/:id',
          builder: (_, state) => Scaffold(
              body: Text('Booking detail: ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sessionProvider.overrideWith(_CustomerSessionNotifier.new),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'Cancel booking SHY-2026-1',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Review cancellation'), findsOneWidget);
    expect(
      find.textContaining('I have not changed anything.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Review cancellation'));
    await tester.pumpAndSettle();
    expect(find.text('Booking detail: booking-1'), findsOneWidget);
  });

  testWidgets('Raju asks for a reference when several bookings can be changed',
      (tester) async {
    final httpClient = MockClient((request) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                _bookingJson(id: 'booking-1', reference: 'SHY-2026-1'),
                _bookingJson(id: 'booking-2', reference: 'SHY-2026-2'),
              ],
              'hasMore': false,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: httpClient,
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sessionProvider.overrideWith(_CustomerSessionNotifier.new),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Cancel booking');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.textContaining('several active bookings'), findsOneWidget);
    expect(find.text('Review cancellation'), findsNothing);
  });

  testWidgets('Raju reads only the requested signed-in profile field',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_CustomerSessionNotifier.new),
          userProfileProvider.overrideWith(_UserProfileNotifier.new),
          sahayaksProvider(null).overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'What is my email address?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Your profile email address is asha@example.test.'),
        findsOneWidget);
    expect(find.textContaining('9876543210'), findsNothing);
  });

  testWidgets('Raju sends recent AI context but excludes account data',
      (tester) async {
    final requests = <Map<String, dynamic>>[];
    final httpClient = MockClient((request) async {
      expect(request.url.path, '/api/v1${ApiEndpoints.rajuChat}');
      requests.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'answer': 'Here is a helpful suggestion.'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: httpClient,
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sessionProvider.overrideWith(_CustomerSessionNotifier.new),
          userProfileProvider.overrideWith(_UserProfileNotifier.new),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'What is my email address?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), 'How can I organize a small home project?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), 'Could you make a checklist for this project?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(
        requests[0], {'message': 'How can I organize a small home project?'});
    expect(
        requests[1]['message'], 'Could you make a checklist for this project?');
    expect(requests[1]['history'], [
      {'role': 'user', 'content': 'How can I organize a small home project?'},
      {'role': 'assistant', 'content': 'Here is a helpful suggestion.'},
    ]);
    expect(jsonEncode(requests), isNot(contains('asha@example.test')));
    expect(jsonEncode(requests), isNot(contains('9876543210')));
  });

  testWidgets('Raju keeps brief household context and answers in Hindi',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sahayaksProvider(null).overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
        find.byType(TextField), 'मेरे नल से पानी leak हो रहा है');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('वाल्व बंद करें'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'अब क्या करूँ?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('टूटी फिटिंग'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), 'Tap leak ho raha hai');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('balti rakhein'), findsOneWidget);
  });
}
