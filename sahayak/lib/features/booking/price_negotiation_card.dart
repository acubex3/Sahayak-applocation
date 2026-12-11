import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import 'booking_widgets.dart';

class PriceNegotiationCard extends ConsumerWidget {
  const PriceNegotiationCard({
    super.key,
    required this.booking,
    required this.isPartner,
  });

  final Booking booking;
  final bool isPartner;

  Future<void> _offer(BuildContext context, WidgetRef ref) async {
    var input = '';
    final formKey = GlobalKey<FormState>();
    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Offer a service price'),
        content: Form(
          key: formKey,
          child: TextFormField(
            onChanged: (value) => input = value,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Amount in ₹'),
            validator: (value) {
              final amount = int.tryParse(value ?? '');
              if (amount == null || amount < 0 || amount > 50000) {
                return 'Enter an amount between 0 and 50000';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, int.parse(input));
              }
            },
            child: const Text('Send offer'),
          ),
        ],
      ),
    );
    if (amount == null || !context.mounted) return;
    await runBookingAction(
      context,
      () => ref.read(bookingStoreProvider.notifier).proposePrice(booking, amount),
      success: 'Offer sent.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownRole = isPartner ? 'SAHAYAK' : 'CUSTOMER';
    final hasOffer = booking.offerId != null;
    final canAccept = hasOffer && booking.offerBy != ownRole;

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Service price', style: AppText.title),
          const SizedBox(height: 4),
          Text('Current price: ${rupees(booking.baseAmount)}', style: AppText.body),
          if (hasOffer)
            Text(
              '${booking.offerBy == ownRole ? 'Your' : 'Their'} offer: ${rupees(booking.offerAmount!)}',
              style: AppText.body,
            ),
          const SizedBox(height: 8),
          AppButton(
            label: hasOffer ? 'Make counter-offer' : 'Make an offer',
            variant: AppButtonVariant.outline,
            onPressed: () => _offer(context, ref),
          ),
          if (canAccept) ...[
            const SizedBox(height: 8),
            AppButton(
              label: 'Accept offer',
              onPressed: () => runBookingAction(
                context,
                () => ref.read(bookingStoreProvider.notifier).acceptPriceOffer(booking),
                success: 'Price agreed.',
              ),
            ),
          ],
          TextButton(
            onPressed: () => runBookingAction(
              context,
              () => ref.read(bookingStoreProvider.notifier).refresh(),
              success: 'Booking refreshed.',
            ),
            child: const Text('Refresh offers'),
          ),
        ],
      ),
    );
  }
}
