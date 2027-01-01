import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/network/api_endpoints.dart';
import 'package:sahayak/core/services/app_info_service.dart';
import 'package:sahayak/core/widgets/auth_prompt.dart';
import 'package:sahayak/core/widgets/common.dart';
import 'package:sahayak/core/widgets/language_picker.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/raju/raju_mascot.dart';
import 'package:sahayak/features/raju/raju_screen.dart';
import 'package:sahayak/features/auth/auth_required_screen.dart';
import 'package:sahayak/features/signup/signup_widgets.dart';

class _CustomerSessionNotifier extends SessionNotifier {
  @override
  Session build() =>
      const Session(role: UserRole.customer, id: 'customer-1', name: 'Asha');
}

class _PartnerSessionNotifier extends SessionNotifier {
  @override
  Session build() =>
      const Session(role: UserRole.partner, id: 'partner-1', name: 'Nisha');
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
}) => {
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

Future<void> _pumpRaju(WidgetTester tester) async {
  for (var frame = 0; frame < 5; frame++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  testWidgets('guest sign-in prompt opens as a responsive full-screen page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showAuthPrompt(
                    context,
                    message: 'Sign in or register to book a Sahayak.',
                  ),
                  child: const Text('Book'),
                ),
              ),
            ),
            bottomNavigationBar: const Text('Bottom navigation'),
          ),
        ),
        GoRoute(
          path: '/auth-required',
          builder: (_, state) =>
              AuthRequiredScreen(message: state.extra as String),
        ),
        GoRoute(
          path: '/login',
          builder: (_, __) => const Scaffold(body: Text('Login destination')),
        ),
        GoRoute(
          path: '/register',
          builder: (_, __) =>
              const Scaffold(body: Text('Registration destination')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Sign in or register to book a Sahayak.'), findsOneWidget);
    expect(find.text('Bottom navigation'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening an FAQ closes the previously opened FAQ', (
    tester,
  ) async {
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
    expect(find.text('Hinglish'), findsNothing);
    expect(find.byType(CircleIconButton), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    await tester.tap(find.byType(CircleIconButton));
    await tester.pumpAndSettle();
    expect(find.text('Open languages'), findsOneWidget);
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
    final httpClient = MockClient((request) async {
      expect(request.url.path.endsWith(ApiEndpoints.rajuChat), isTrue);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'answer': 'Good afternoon! How can I help you today?'},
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
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Good Afternoon');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Good afternoon! How can I help you today?'),
      findsOneWidget,
    );
    expect(tester.widget<RajuMascot>(find.byType(RajuMascot)).speaking, isTrue);

    await tester.enterText(find.byType(TextField), 'Where is Logout?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text(
        'I can take you there. Tap "Open Security & Privacy" below when you are ready.',
      ),
      findsOneWidget,
    );
    expect(find.text('Open Security & Privacy'), findsOneWidget);
  });

  testWidgets('Sahayak registration back button returns to the previous step', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/previous',
      routes: [
        GoRoute(
          path: '/previous',
          builder: (context, _) => Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => context.push('/next'),
                  child: const Text('Continue to next step'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/next',
          builder: (_, __) => const SignupScaffold(
            step: 2,
            title: 'Professional Details',
            subtitle: 'Continue registration',
            children: [Text('Second step')],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.tap(find.text('Continue to next step'));
    await tester.pumpAndSettle();
    expect(find.text('Second step'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(find.text('Continue to next step'), findsOneWidget);
    expect(find.text('Second step'), findsNothing);
  });

  testWidgets('Raju waves goodbye and wakes after idle sleep', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Bye');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<RajuMascot>(find.byType(RajuMascot)).waving, isTrue);

    await tester.pump(const Duration(seconds: 61));
    expect(tester.widget<RajuMascot>(find.byType(RajuMascot)).sleeping, isTrue);

    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.pump();
    final mascot = tester.widget<RajuMascot>(find.byType(RajuMascot));
    expect(mascot.sleeping, isFalse);
    expect(mascot.listening, isTrue);
  });

  testWidgets('Raju mascot tap starts a dance and ends in a smile', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.tap(find.byType(RajuMascot));
    await tester.pump();
    expect(tester.widget<RajuMascot>(find.byType(RajuMascot)).dancing, isTrue);

    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pump();
    final mascot = tester.widget<RajuMascot>(find.byType(RajuMascot));
    expect(mascot.dancing, isFalse);
    expect(mascot.smiling, isTrue);
  });

  testWidgets('Raju action buttons navigate to their destination', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/raju',
      routes: [
        GoRoute(path: '/raju', builder: (_, __) => const RajuScreen()),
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
    await _pumpRaju(tester);
    await tester.tap(find.text('Open Security & Privacy'));
    await _pumpRaju(tester);

    expect(find.text('Security destination'), findsOneWidget);
  });

  testWidgets('Raju opens an owned booking for cancellation review only', (
    tester,
  ) async {
    final httpClient = MockClient((request) async {
      expect(request.url.path, '/api/v1${ApiEndpoints.bookings}');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'items': [_bookingJson(id: 'booking-1', reference: 'SHY-2026-1')],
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
            body: Text('Booking detail: ${state.pathParameters['id']}'),
          ),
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

    await tester.enterText(find.byType(TextField), 'Cancel booking SHY-2026-1');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(find.text('Review cancellation'), findsOneWidget);
    expect(find.textContaining('I have not changed anything.'), findsOneWidget);
    await tester.tap(find.text('Review cancellation'));
    await _pumpRaju(tester);
    expect(find.text('Booking detail: booking-1'), findsOneWidget);
  });

  testWidgets(
    'Raju falls back to a Hinglish greeting when Gemini is unavailable',
    (tester) async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Provider details hidden'}),
          503,
          headers: {'content-type': 'application/json'},
        ),
      );
      final api = ApiClient(
        tokenManager: AuthTokenManager(),
        httpClient: httpClient,
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(api),
            sahayaksProvider(
              null,
            ).overrideWith((ref) async => const <Sahayak>[]),
          ],
          child: const MaterialApp(home: RajuScreen()),
        ),
      );

      await tester.enterText(find.byType(TextField), 'namaste');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await _pumpRaju(tester);

      expect(
        find.text(
          'Namaste! Main Raju hoon. Aaj main aapki kaise madad kar sakta hoon?',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Provider details hidden'), findsNothing);
    },
  );

  testWidgets(
    'Raju asks for a reference when several bookings can be changed',
    (tester) async {
      final httpClient = MockClient(
        (request) async => http.Response(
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
        ),
      );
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
            sahayaksProvider(
              null,
            ).overrideWith((ref) async => const <Sahayak>[]),
          ],
          child: const MaterialApp(home: RajuScreen()),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Cancel booking');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await _pumpRaju(tester);

      expect(find.textContaining('several active bookings'), findsOneWidget);
      expect(find.text('Review cancellation'), findsNothing);
    },
  );

  testWidgets('Raju reads only the requested signed-in profile field', (
    tester,
  ) async {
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
    await _pumpRaju(tester);

    expect(
      find.text('Your profile email address is asha@example.test.'),
      findsOneWidget,
    );
    expect(find.textContaining('9876543210'), findsNothing);
  });

  testWidgets('Raju reads support ticket status from the signed-in account', (
    tester,
  ) async {
    final httpClient = MockClient((request) async {
      expect(request.url.path, '/api/v1${ApiEndpoints.supportTickets}');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 'private-id',
              'reference': 'SUP-2026-42',
              'category': 'Bookings',
              'subject': 'Booking help',
              'description': 'Need help with a booking',
              'status': 'IN_PROGRESS',
              'createdAt': '2026-12-16T10:00:00Z',
            },
          ],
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
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'What is the status of my support ticket?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(
      find.text('Your support request SUP-2026-42 is in progress.'),
      findsOneWidget,
    );
    expect(find.textContaining('private-id'), findsNothing);
    expect(find.text('Open Support'), findsOneWidget);
  });

  testWidgets('Raju does not invent unsupported wallet or referral data', (
    tester,
  ) async {
    var apiRequests = 0;
    final httpClient = MockClient((request) async {
      apiRequests++;
      return http.Response('', 500);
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
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'What is my wallet balance?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(apiRequests, 0);
    expect(find.textContaining('I will not guess'), findsOneWidget);
    expect(find.text('Open Support'), findsOneWidget);
  });

  testWidgets('Raju politely refuses out-of-scope app recommendations by name', (
    tester,
  ) async {
    var apiRequests = 0;
    final httpClient = MockClient((request) async {
      apiRequests++;
      return http.Response('', 500);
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
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'Can you suggest me an app for editing videos?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(apiRequests, 0);
    expect(
      find.text(
        "Sorry Asha, I can't help with that. I can help with Sahayak services, bookings, app features, or basic household issues.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('Raju reports remaining free booking acceptances from backend', (
    tester,
  ) async {
    final httpClient = MockClient((request) async {
      expect(request.url.path, '/api/v1${ApiEndpoints.partnerAccess}');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 'private-grant-id',
              'reason': 'FREE_TRIAL',
              'revokedAt': null,
              'expiresAt': '2126-12-16T00:00:00Z',
              'usageLimit': 3,
              'usageCount': 1,
            },
          ],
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
          sessionProvider.overrideWith(_PartnerSessionNotifier.new),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'How many free trial acceptances remain?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(
      find.text('You have 2 free booking acceptances remaining.'),
      findsOneWidget,
    );
    expect(find.textContaining('private-grant-id'), findsNothing);
  });

  testWidgets('Raju sends recent AI context but excludes account data', (
    tester,
  ) async {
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
    await _pumpRaju(tester);
    await tester.enterText(
      find.byType(TextField),
      'How can I organize a small home project?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);
    await tester.enterText(
      find.byType(TextField),
      'Could you make a checklist for this project?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(requests, hasLength(2));
    expect(requests[0], {
      'message': 'How can I organize a small home project?',
      'languageCode': 'en',
    });
    expect(
      requests[1]['message'],
      'Could you make a checklist for this project?',
    );
    expect(requests[1]['history'], [
      {'role': 'user', 'content': 'How can I organize a small home project?'},
      {'role': 'assistant', 'content': 'Here is a helpful suggestion.'},
    ]);
    expect(jsonEncode(requests), isNot(contains('asha@example.test')));
    expect(jsonEncode(requests), isNot(contains('9876543210')));
  });

  testWidgets('Raju sends household descriptions to AI with recent context', (
    tester,
  ) async {
    final requests = <Map<String, dynamic>>[];
    final httpClient = MockClient((request) async {
      expect(request.url.path, '/api/v1${ApiEndpoints.rajuChat}');
      requests.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'answer': 'Close the nearby valve and book a Sahayak plumber.',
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'My kitchen sink is leaking again.',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);
    await tester.enterText(
      find.byType(TextField),
      'It is still leaking. How can I keep the floor dry?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(requests, hasLength(2));
    expect(requests[0]['message'], 'My kitchen sink is leaking again.');
    expect(
      requests[1]['message'],
      'It is still leaking. How can I keep the floor dry?',
    );
    expect(requests[1]['history'], [
      {'role': 'user', 'content': 'My kitchen sink is leaking again.'},
      {
        'role': 'assistant',
        'content': 'Close the nearby valve and book a Sahayak plumber.',
      },
    ]);
    expect(
      find.text('Close the nearby valve and book a Sahayak plumber.'),
      findsNWidgets(2),
    );
    expect(find.text('See nearby Sahayaks'), findsNWidgets(2));
  });

  testWidgets('Raju shows safe local appliance guidance if AI is unavailable', (
    tester,
  ) async {
    final httpClient = MockClient(
      (_) async => http.Response(
        jsonEncode({'success': false, 'message': 'Service unavailable'}),
        503,
        headers: {'content-type': 'application/json'},
      ),
    );
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: httpClient,
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'My washing machine is not working.',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);

    expect(
      find.textContaining('Raju AI is unavailable right now'),
      findsOneWidget,
    );
    expect(
      find.textContaining('switch the appliance off and unplug it'),
      findsOneWidget,
    );
    expect(find.text('See nearby Sahayaks'), findsOneWidget);
  });

  testWidgets('Raju keeps brief household context and answers in Hindi', (
    tester,
  ) async {
    final httpClient = MockClient(
      (request) async => http.Response(
        jsonEncode({
          'success': true,
          'data': {'answer': 'I can help you with a safe next step.'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: httpClient,
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sahayaksProvider(null).overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: RajuScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'मेरे नल से पानी leak हो रहा है',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);
    expect(find.textContaining('वाल्व बंद करें'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'अब क्या करूँ?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);
    expect(find.textContaining('टूटी फिटिंग'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), 'Tap leak ho raha hai');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpRaju(tester);
    expect(
      find.textContaining('balti rakhein'),
      findsOneWidget,
      reason: tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data)
          .whereType<String>()
          .join(' | '),
    );
  });
}
