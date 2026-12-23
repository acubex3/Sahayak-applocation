import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/network/api_endpoints.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/partner/partner_add_service_screen.dart';
import 'package:sahayak/features/partner/partner_rates_screen.dart';

class _RatesApi extends ApiClient {
  _RatesApi() : super(tokenManager: AuthTokenManager());

  final List<Map<String, dynamic>> postedRates = [];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    if (path == ApiEndpoints.myRates) {
      return {
        'data': {'approved': <dynamic>[], 'pending': <dynamic>[]},
      };
    }
    return {'data': <dynamic>[]};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    if (path == ApiEndpoints.myRates && body != null) {
      postedRates.add(body);
    }
    return {
      'data': {'approved': <dynamic>[], 'pending': <dynamic>[]},
    };
  }
}

void main() {
  testWidgets('partner can publish a priced service through the wizard', (
    tester,
  ) async {
    final api = _RatesApi();
    final router = GoRouter(
      initialLocation: '/p/services-rates',
      routes: [
        GoRoute(
          path: '/p/services-rates',
          builder: (_, __) => const PartnerRatesScreen(),
        ),
        GoRoute(
          path: '/p/add-service',
          builder: (_, __) => const PartnerAddServiceScreen(),
        ),
      ],
    );
    addTearDown(api.close);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) => api),
          categoriesProvider.overrideWith(
            (ref) async => const [
              ServiceCategory(
                'electrician',
                'Electrician',
                Icons.electrical_services,
              ),
            ],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add service').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Electrician'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Electrical repairs',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Home wiring');
    await tester.enterText(find.byType(TextFormField).at(2), '750');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add another service'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Customers pay you directly after service.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Furniture assembly',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Flat-pack furniture',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '1200');
    await tester.tap(find.text('Add service').last);
    await tester.pumpAndSettle();
    expect(find.text('Furniture assembly'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Electrical repairs'), findsOneWidget);
    expect(find.text('₹750'), findsOneWidget);
    expect(find.text('Furniture assembly'), findsOneWidget);
    expect(find.text('₹1,200'), findsOneWidget);

    await tester.tap(find.text('Save & publish'));
    await tester.pumpAndSettle();

    expect(api.postedRates, [
      {'title': 'Electrical repairs', 'subtitle': 'Home wiring', 'price': 750},
      {
        'title': 'Furniture assembly',
        'subtitle': 'Flat-pack furniture',
        'price': 1200,
      },
    ]);
    expect(tester.takeException(), isNull);
  });
}
