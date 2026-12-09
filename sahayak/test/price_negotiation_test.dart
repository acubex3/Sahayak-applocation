import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/data/booking_store.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/features/booking/price_negotiation_card.dart';

int? offeredAmount;
String? acceptedOffer;

class _BookingStore extends BookingStore {
  @override
  List<Booking> build() => [];

  @override
  Future<void> proposePrice(Booking booking, int amount) async {
    offeredAmount = amount;
  }

  @override
  Future<void> acceptPriceOffer(Booking booking) async {
    acceptedOffer = booking.offerId;
  }
}

Booking booking({String? offerBy}) => Booking(
  id: 'booking',
  reference: 'SHY-1',
  customerId: 'customer',
  customerName: 'Customer',
  customerPhone: '',
  sahayakId: 'partner',
  sahayakName: 'Partner',
  sahayakTitle: '',
  sahayakPhone: '',
  categoryName: '',
  service: 'Repair',
  requirements: '',
  address: '',
  scheduledAt: DateTime(2026),
  baseAmount: 500,
  status: BookingStatus.pending,
  createdAt: DateTime(2026),
  priceAgreementEnabled: true,
  offerId: offerBy == null ? null : 'offer-1',
  offerAmount: offerBy == null ? null : 400,
  offerBy: offerBy,
);

void main() {
  testWidgets('customer can accept a partner offer', (tester) async {
    acceptedOffer = null;
    await tester.pumpWidget(ProviderScope(
      overrides: [bookingStoreProvider.overrideWith(_BookingStore.new)],
      child: MaterialApp(
        home: Scaffold(body: PriceNegotiationCard(
          booking: booking(offerBy: 'SAHAYAK'),
          isPartner: false,
        )),
      ),
    ));
    expect(find.text('Their offer: ₹400'), findsOneWidget);
    await tester.tap(find.text('Accept offer'));
    await tester.pump();
    expect(acceptedOffer, 'offer-1');
  });

  testWidgets('partner cannot accept their own offer and may counter', (tester) async {
    offeredAmount = null;
    await tester.pumpWidget(ProviderScope(
      overrides: [bookingStoreProvider.overrideWith(_BookingStore.new)],
      child: MaterialApp(
        home: Scaffold(body: PriceNegotiationCard(
          booking: booking(offerBy: 'SAHAYAK'),
          isPartner: true,
        )),
      ),
    ));
    expect(find.text('Accept offer'), findsNothing);
    await tester.tap(find.text('Make counter-offer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '425');
    await tester.tap(find.text('Send offer'));
    await tester.pumpAndSettle();
    expect(offeredAmount, 425);
  });
}
