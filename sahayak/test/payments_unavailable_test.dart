import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/features/partner/subscription_plans_screen.dart';
import 'package:sahayak/features/payments/razorpay_checkout_sheet.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(tokenManager: AuthTokenManager());
  @override
  Future<Map<String, dynamic>> get(
    String path, {Map<String, String>? queryParams}
  ) async => {'data': <Object>[]};
}

void main() {
  testWidgets('subscriptions do not show mock plans', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWith((ref) => _FakeApi())],
        child: const MaterialApp(home: SubscriptionPlansScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Paid subscriptions and verified free trials'), findsOneWidget);
    expect(find.textContaining('₹199'), findsNothing);
  });

  testWidgets('checkout does not simulate or confirm payment', (tester) async {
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
}
