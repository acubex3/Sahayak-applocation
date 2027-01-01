import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/app/config/app_config.dart';
import 'package:sahayak/features/partner/subscription_plans_screen.dart';
import 'package:sahayak/features/payments/razorpay_checkout_sheet.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(tokenManager: AuthTokenManager());
  int postCount = 0;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async => {'data': <Object>[]};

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

class _SingleCreditApi extends _FakeApi {
  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    if (path == '/partner/access') {
      return {
        'data': [
          {
            'id': 'grant-1',
            'startsAt': '2026-01-01T10:00:00Z',
            'expiresAt': '2126-01-01T10:00:00Z',
            'reason': 'SUBSCRIPTION:SINGLE:payment-1',
            'revokedAt': null,
            'usageLimit': 1,
            'usageCount': 0,
          },
        ],
      };
    }
    if (path == '/partner/subscription-plans') {
      return {
        'data': [
          {
            'type': 'SINGLE',
            'price': 250,
            'descriptionPoints': [
              'Book any eligible service',
              'One credit per plan',
            ],
          },
        ],
      };
    }
    return super.get(path, queryParams: queryParams);
  }
}

class _OrderFailureApi extends _FakeApi {
  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    postCount++;
    throw const ServerException('Payment order failed', 502);
  }
}

void main() {
  setUp(() {
    AppConfig.paymentRuntimeConfigLoaded = false;
    AppConfig.paymentsEnabled = true;
    AppConfig.paymentMode = 'PAY_AFTER_SERVICE';
    AppConfig.paymentGateway = 'RAZORPAY';
    AppConfig.paymentTestMode = true;
    AppConfig.runtimeRazorpayKeyId = '';
  });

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
    expect(find.text('No subscription plans available.'), findsOneWidget);
    expect(find.textContaining('₹199'), findsNothing);
  });

  testWidgets('single subscription displays its remaining booking credit', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) => _SingleCreditApi()),
        ],
        child: const MaterialApp(home: SubscriptionPlansScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Single Booking'), findsNWidgets(2));
    expect(find.text('1 credit remaining'), findsOneWidget);
    expect(find.text('1 booking credit'), findsOneWidget);
    expect(find.text('Book any eligible service'), findsOneWidget);
  });

  testWidgets('subscription checkout starts through Razorpay', (tester) async {
    final api = _OrderFailureApi();
    AppConfig.applyRuntimeConfig({
      'payment': {
        'enabled': true,
        'mode': 'ONLINE',
        'gateway': 'RAZORPAY',
        'keyId': 'rzp_test_public',
      },
    });
    PaymentRecord? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWith((ref) => api)],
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
    await tester.pumpAndSettle();
    expect(find.text('Payment service is busy'), findsOneWidget);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(api.postCount, 1);
    expect(result, isNull);
    final context = tester.element(find.text('Pay'));
    expect(
      ProviderScope.containerOf(context).read(paymentHistoryProvider),
      isEmpty,
    );
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    AppConfig.paymentRuntimeConfigLoaded = false;
  });

  testWidgets('pre-checkout server error is not presented as a failed charge', (
    tester,
  ) async {
    AppConfig.applyRuntimeConfig({
      'payment': {
        'enabled': true,
        'mode': 'ONLINE',
        'gateway': 'RAZORPAY',
        'keyId': 'rzp_live_public',
      },
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) => _OrderFailureApi()),
        ],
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
    await tester.pumpAndSettle();

    expect(find.text('Payment service is busy'), findsOneWidget);
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.textContaining('Payment failed'), findsNothing);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    AppConfig.paymentRuntimeConfigLoaded = false;
  });

  testWidgets('Razorpay checkout starts Live Work plan orders', (tester) async {
    final api = _OrderFailureApi();
    AppConfig.applyRuntimeConfig({
      'payment': {
        'enabled': true,
        'mode': 'ONLINE',
        'gateway': 'RAZORPAY',
        'keyId': 'rzp_test_public',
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
                    purpose: PaymentPurpose.liveWorkPostSubscription,
                    title: 'Monthly Live Work plan',
                    amountInr: 100,
                    userName: 'Test',
                    userEmail: '',
                    userPhone: '',
                    referenceLabel: 'MONTHLY',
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
    await tester.pumpAndSettle();
    expect(find.text('Payment service is busy'), findsOneWidget);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(api.postCount, 1);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    AppConfig.paymentRuntimeConfigLoaded = false;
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

  testWidgets('missing runtime payment mode preserves pay-after-service', (
    tester,
  ) async {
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

  testWidgets('unsupported online gateway fails closed before API checkout', (
    tester,
  ) async {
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
    await tester.pumpAndSettle();
    expect(api.postCount, 0);
    expect(find.text('Payment gateway not configured'), findsOneWidget);
    expect(find.textContaining('unavailable'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    AppConfig.paymentRuntimeConfigLoaded = false;
  });
}
