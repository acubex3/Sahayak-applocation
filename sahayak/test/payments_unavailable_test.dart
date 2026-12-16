import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/app/config/app_config.dart';
import 'package:sahayak/features/partner/subscription_plans_screen.dart';
import 'package:sahayak/features/payments/razorpay_checkout_sheet.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(tokenManager: AuthTokenManager());
  int postCount = 0;

  @override
  Future<Map<String, dynamic>> get(String path,
          {Map<String, String>? queryParams}) async =>
      {'data': <Object>[]};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    postCount++;
    return {'data': <String, dynamic>{}};
  }
}

void main() {
  test('legacy booking responses default to pay-after-service', () {
    final booking = Booking.fromJson({
      'id': 'booking-id',
      'reference': 'SHY-2026-1',
      'customerId': 'customer-id',
      'customerName': 'Customer',
      'sahayakId': 'sahayak-id',
      'sahayakName': 'Sahayak',
      'sahayakTitle': 'Plumber',
      'categoryName': 'Plumbing',
      'service': 'Tap repair',
      'requirements': '',
      'address': 'Test address',
      'scheduledAt': '2026-01-01T10:00:00Z',
      'baseAmount': 500,
      'status': 'pending',
      'createdAt': '2026-01-01T09:00:00Z',
    });

    expect(booking.paymentStatus, 'PAY_AFTER_SERVICE');
  });

  testWidgets('subscriptions do not show mock plans', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWith((ref) => _FakeApi())],
        child: const MaterialApp(home: SubscriptionPlansScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No plans published yet'), findsOneWidget);
    expect(find.textContaining('₹199'), findsNothing);
  });

  testWidgets('checkout does not simulate or confirm payment', (tester) async {
    AppConfig.paymentRuntimeConfigLoaded = false;
    PaymentRecord? result;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async {
                  result = await showRazorpayCheckout(
                    context,
                    ref,
                    purpose: PaymentPurpose.subscription,
                    title: 'Plan',
                    amountInr: 100,
                    userName: 'Test',
                    userEmail: '',
                    userPhone: '',
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pay'));
    await tester.pump();
    expect(
        find.textContaining('Online payments are unavailable'), findsOneWidget);
    expect(result, isNull);
    final context = tester.element(find.text('Pay'));
    expect(ProviderScope.containerOf(context).read(paymentHistoryProvider),
        isEmpty);
  });

  testWidgets('FREE mode bypasses payment APIs and gateway', (tester) async {
    final api = _FakeApi();
    AppConfig.applyRuntimeConfig({
      'payment': {
        'enabled': true,
        'mode': 'FREE',
        'gateway': 'RAZORPAY',
        'keyId': '',
      },
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWith((ref) => api)],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async {
                  await showRazorpayCheckout(
                    context,
                    ref,
                    purpose: PaymentPurpose.commissionSettlement,
                    title: 'Commission',
                    amountInr: 100,
                    userName: 'Test',
                    userEmail: '',
                    userPhone: '',
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pay'));
    await tester.pump();
    expect(api.postCount, 0);
    expect(find.textContaining('not required'), findsOneWidget);
    AppConfig.paymentRuntimeConfigLoaded = false;
  });

  testWidgets('missing runtime payment mode preserves pay-after-service',
      (tester) async {
    final api = _FakeApi();
    AppConfig.applyRuntimeConfig({
      'payment': {'enabled': true},
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWith((ref) => api)],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async {
                  await showRazorpayCheckout(
                    context,
                    ref,
                    purpose: PaymentPurpose.booking,
                    title: 'Booking',
                    amountInr: 100,
                    userName: 'Test',
                    userEmail: '',
                    userPhone: '',
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pay'));
    await tester.pump();
    expect(api.postCount, 0);
    expect(find.textContaining('not required'), findsOneWidget);
    AppConfig.paymentRuntimeConfigLoaded = false;
  });

  testWidgets('unsupported online gateway fails closed before API checkout',
      (tester) async {
    final api = _FakeApi();
    AppConfig.applyRuntimeConfig({
      'payment': {
        'enabled': true,
        'mode': 'ONLINE',
        'gateway': 'CASHFREE',
        'keyId': 'public-key',
      },
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWith((ref) => api)],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async {
                  await showRazorpayCheckout(
                    context,
                    ref,
                    purpose: PaymentPurpose.commissionSettlement,
                    title: 'Commission',
                    amountInr: 100,
                    userName: 'Test',
                    userEmail: '',
                    userPhone: '',
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pay'));
    await tester.pump();
    expect(api.postCount, 0);
    expect(find.textContaining('unavailable'), findsOneWidget);
    AppConfig.paymentRuntimeConfigLoaded = false;
  });
}
