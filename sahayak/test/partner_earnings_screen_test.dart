import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/widgets/common.dart';
import 'package:sahayak/data/booking_store.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/features/partner/partner_earnings_screen.dart';

void main() {
  testWidgets(
    'earnings chart and totals use direct completed booking amounts',
    (tester) async {
      final completedAt = DateTime.now();
      final booking = Booking(
        id: 'booking-1',
        reference: 'SHY-1',
        customerId: 'customer-1',
        customerName: 'Customer',
        customerPhone: '',
        sahayakId: 'sahayak-1',
        sahayakName: 'Sahayak',
        sahayakTitle: '',
        sahayakPhone: '',
        categoryName: 'Repairs',
        service: 'Tap repair',
        requirements: '',
        address: '',
        scheduledAt: completedAt,
        baseAmount: 800,
        status: BookingStatus.completed,
        createdAt: completedAt,
        completedAt: completedAt,
        completion: CompletionDetails(
          workDescription: 'Repaired the tap',
          serviceAmount: 1000,
          additionalCharges: 250,
          submittedAt: completedAt,
        ),
        paymentStatus: 'PAY_AFTER_SERVICE',
        isPaid: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            partnerBookingsProvider.overrideWith((ref) => [booking]),
            bookingLoadStateProvider.overrideWith(
              (ref) => const AsyncData<void>(null),
            ),
          ],
          child: const MaterialApp(home: PartnerEarningsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(rupees(1250)), findsNWidgets(2));
      expect(find.text('Direct payment'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter != null,
        ),
        findsOneWidget,
      );
      final chartSemantics = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label ==
                'Completed booking earnings for the last seven days',
      );
      expect(chartSemantics, findsOneWidget);
      expect(
        find.descendant(
          of: chartSemantics,
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        ),
        findsOneWidget,
      );
    },
  );
}
