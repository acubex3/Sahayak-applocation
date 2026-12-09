import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/partner/partner_rates_screen.dart';

class _RatesApi extends ApiClient {
  _RatesApi() : super(tokenManager: AuthTokenManager());
  bool approved = false;
  String? acceptedPath;

  @override
  Future<Map<String, dynamic>> get(
    String path, {Map<String, String>? queryParams}
  ) async => {
    'data': {
      'approved': approved ? [{'title': 'Repair', 'subtitle': 'Fix', 'price': 500}] : [],
      'pending': approved ? [] : [{'id': 'proposal', 'title': 'Repair', 'subtitle': 'Fix', 'price': 500}],
    },
  };

  @override
  Future<Map<String, dynamic>> post(
    String path, {Map<String, dynamic>? body, String? idempotencyKey}
  ) async {
    acceptedPath = path;
    approved = true;
    return {'data': {}};
  }
}

void main() {
  testWidgets('partner can approve an admin service proposal', (tester) async {
    final api = _RatesApi();
    addTearDown(api.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [apiClientProvider.overrideWith((ref) => api)],
      child: const MaterialApp(home: PartnerRatesScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Repair'), findsOneWidget);
    expect(find.text('₹500'), findsOneWidget);
    await tester.tap(find.text('Approve service price'));
    await tester.pumpAndSettle();
    expect(api.acceptedPath, '/sahayaks/me/rates/proposal/accept');
    expect(find.text('No pending price proposals.'), findsOneWidget);
    expect(find.text('Repair'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
