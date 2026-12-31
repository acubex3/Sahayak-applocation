import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/network/api_endpoints.dart';
import 'package:sahayak/data/booking_store.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/payments/payment_history_screen.dart';

class _PaymentHistoryApi extends ApiClient {
  _PaymentHistoryApi() : super(tokenManager: AuthTokenManager());

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    if (path == ApiEndpoints.paymentHistory) {
      return {
        'data': [
          {
            'id': 'booking-payment',
            'orderId': 'order-booking',
            'purpose': 'BOOKING',
            'amountInr': 500,
            'status': 'PAID',
            'createdAt': '2026-01-01T10:00:00Z',
          },
          {
            'id': 'platform-charge-payment',
            'orderId': 'order-platform-charge',
            'purpose': 'BOOKING_PLATFORM_FEE',
            'amountInr': 25,
            'status': 'PAID',
            'createdAt': '2026-01-01T10:30:00Z',
          },
          {
            'id': 'subscription-payment',
            'orderId': 'order-subscription',
            'purpose': 'SUBSCRIPTION',
            'referenceId': 'plan-1',
            'amountInr': 199,
            'status': 'PAID',
            'createdAt': '2026-01-02T10:00:00Z',
          },
          {
            'id': 'live-work-payment',
            'orderId': 'order-live-work',
            'purpose': 'LIVE_WORK_POST_SUBSCRIPTION',
            'referenceId': 'post-plan-1',
            'amountInr': 99,
            'status': 'PAID',
            'createdAt': '2026-01-03T10:00:00Z',
          },
        ],
      };
    }
    return {'data': <Object>[]};
  }
}

class _CustomerSessionNotifier extends SessionNotifier {
  @override
  Session build() =>
      const Session(role: UserRole.customer, id: 'customer-1', name: 'Test');
}

class _EmptyBookingStore extends BookingStore {
  @override
  List<Booking> build() => const [];
}

void main() {
  testWidgets('separates service payments from subscription history', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) => _PaymentHistoryApi()),
          sessionProvider.overrideWith(_CustomerSessionNotifier.new),
          bookingStoreProvider.overrideWith(_EmptyBookingStore.new),
        ],
        child: const MaterialApp(home: PaymentHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Service payments'), findsOneWidget);
    expect(find.text('Service Booking Payment'), findsNWidgets(2));
    expect(find.text('Booking Platform Charge'), findsNWidgets(2));
    expect(find.text('Sahayak Subscription · plan-1'), findsNothing);

    await tester.tap(find.text('Subscriptions'));
    await tester.pumpAndSettle();

    expect(find.text('Service Booking Payment'), findsNothing);
    expect(find.text('Booking Platform Charge'), findsNothing);
    expect(find.text('Sahayak Subscription · plan-1'), findsOneWidget);
    expect(
      find.text('Live Work Posting Subscription · post-plan-1'),
      findsOneWidget,
    );
  });
}
