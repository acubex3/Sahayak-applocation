import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/calling_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../booking/booking_widgets.dart';
import '../booking/invoice_button.dart';
import '../booking/price_negotiation_card.dart';
import 'partner_widgets.dart';

/// Sahayak view of one booking, with calling and live location sharing during travel.
class PartnerBookingScreen extends ConsumerWidget {
  const PartnerBookingScreen({super.key, required this.bookingId});
  final String bookingId;

  Future<void> _pickEta(
    BuildContext context,
    WidgetRef ref,
    BookingStore store,
    Booking b,
  ) async {
    final eta = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Estimated arrival time', style: AppText.h2),
              const SizedBox(height: 4),
              const Text(
                'Your live travel status will be shared until you arrive.',
                style: AppText.caption,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in const [5, 10, 15, 20, 30, 45])
                    FilterChipPill(
                      label: '$m min',
                      selected: false,
                      onTap: () => Navigator.pop(ctx, m),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (eta != null && context.mounted) {
      final (lat, lng) = defaultBengaluruCoords(b.id);
      ref.read(liveLocationProvider.notifier).updateLocation(
        b.id,
        lat: lat,
        lng: lng,
        etaMinutes: eta,
      );
      runBookingAction(
        context,
        () => store.startTravel(b.id, eta),
        success: 'Customer notified. Live travel status active.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(bookingByIdProvider(bookingId));
    final store = ref.read(bookingStoreProvider.notifier);

    if (b == null) {
      return const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                PageHeader(title: 'Job', fallback: '/p/jobs'),
                EmptyState(icon: Icons.search_off, title: 'Job not found'),
              ],
            ),
          ),
        ),
      );
    }

    final (tagBg, tagFg) = statusColors(b.status);
    final startInfo = store.otpInfo(b.id, OtpKind.start);
    final doneInfo = store.otpInfo(b.id, OtpKind.completion);

    return Scaffold(
      body: ScrollPage(
        children: [
          PageHeader(
            title: 'Job details',
            subtitle: b.reference,
            fallback: '/p/jobs',
          ),
          const SizedBox(height: 14),
          SoftCard(
            color: tagBg,
            borderColor: null,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    b.status.label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: tagFg,
                    ),
                  ),
                ),
                if (b.urgent)
                  const Tag(
                    'Urgent',
                    bg: AppColors.errorBg,
                    fg: AppColors.error,
                    icon: Icons.bolt,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (b.status == BookingStatus.pending && b.priceAgreementEnabled) ...[
            PriceNegotiationCard(booking: b, isPartner: true),
            const SizedBox(height: 12),
          ],

          if (b.status == BookingStatus.pending) ...[
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Decline',
                    variant: AppButtonVariant.outline,
                    height: 46,
                    onPressed: () async {
                      final reason = await showDeclineDialog(context);
                      if (reason != null && context.mounted) {
                        runBookingAction(
                          context,
                          () => store.decline(b.id, reason: reason),
                          success: 'Booking declined.',
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Accept Booking',
                    height: 46,
                    onPressed: b.priceAgreementEnabled && b.offerId != null
                        ? null
                        : () => runBookingAction(
                      context,
                      () => store.accept(b.id),
                      success: 'Booking accepted.',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (b.status == BookingStatus.accepted) ...[
            AppButton(
              label: 'Start travel',
              icon: Icons.directions_walk,
              height: 46,
              onPressed: () => _pickEta(context, ref, store, b),
            ),
            const SizedBox(height: 12),
          ],
          if (b.status == BookingStatus.onTheWay) ...[
            SoftCard(
              child: Text(
                b.etaMinutes == null
                    ? 'You are on the way. Location sharing is active.'
                    : 'Estimated arrival in about ${b.etaMinutes} min. Location sharing stops when you arrive.',
                style: AppText.body,
              ),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: "I've arrived",
              icon: Icons.place_outlined,
              height: 46,
              onPressed: () {
                ref.read(liveLocationProvider.notifier).stopSharing(b.id);
                runBookingAction(
                  context,
                  () => store.markArrived(b.id),
                  success: 'Customer notified of your arrival.',
                );
              },
            ),
            const SizedBox(height: 12),
          ],
          if (b.status == BookingStatus.arrived) ...[
            OtpEntryCard(
              title: 'Enter Start OTP',
              buttonLabel: 'Verify & start service',
              attemptsLeft: startInfo?.attemptsLeft,
              onVerify: (code) => runBookingAction(
                context,
                () => store.verifyStartOtp(b.id, code),
                success: 'OTP verified. Service started.',
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (b.status == BookingStatus.inProgress && b.startedAt != null) ...[
            SoftCard(
              child: Column(
                children: [
                  const Text('Service time', style: AppText.caption),
                  const SizedBox(height: 4),
                  ElapsedTimer(startedAt: b.startedAt!),
                  const SizedBox(height: 4),
                  Text(
                    'Started ${formatWhen(b.startedAt!)}',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Complete work',
              icon: Icons.task_alt,
              variant: AppButtonVariant.amber,
              height: 46,
              onPressed: () => context.push('/p/booking/${b.id}/complete'),
            ),
            const SizedBox(height: 12),
          ],
          if (b.completion != null) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Bill summary', style: AppText.h2),
            ),
            BillSummary(details: b.completion!, completedAt: b.completedAt),
            const SizedBox(height: 12),
            if (b.status == BookingStatus.completed) ...[
              InvoiceButton(bookingId: b.id),
              const SizedBox(height: 12),
            ],
          ],
          if (b.status == BookingStatus.completionSubmitted) ...[
            OtpEntryCard(
              title: 'Enter Completion OTP',
              buttonLabel: 'Verify & complete booking',
              attemptsLeft: doneInfo?.attemptsLeft,
              onVerify: (code) => runBookingAction(
                context,
                () => store.verifyCompletionOtp(b.id, code),
                success: 'Booking completed.',
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (b.status == BookingStatus.declined &&
              b.declineReason != null) ...[
            SoftCard(
              child: InfoRow(
                Icons.info_outline,
                'Decline reason',
                b.declineReason!,
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Customer card with Direct Call (only after acceptance)
          SoftCard(
            child: Row(
              children: [
                AvatarCircle(name: b.customerName, size: 46),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.customerName,
                        style: AppText.title.copyWith(fontSize: 14),
                      ),
                      if (b.status.canCall)
                        Text(
                          b.customerPhone.isEmpty
                              ? 'Number not shared'
                              : '+91 ${b.customerPhone}',
                          style: AppText.caption,
                        )
                      else
                        const Text(
                          'Phone hidden until accepted',
                          style: AppText.caption,
                        ),
                    ],
                  ),
                ),
                if (b.status.canCall)
                  CircleIconButton(
                    icon: Icons.phone_outlined,
                    size: 42,
                    semanticLabel: 'Call ${b.customerName}',
                    onTap: () => CallingService.callPhone(
                      context,
                      rawPhone: b.customerPhone,
                      recipientName: b.customerName,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              children: [
                InfoRow(
                  Icons.build_outlined,
                  'Service',
                  '${b.service} · ${b.categoryName}',
                ),
                InfoRow(
                  Icons.edit_note,
                  'Customer requirements',
                  b.requirements.isEmpty ? 'Not specified' : b.requirements,
                ),
                InfoRow(
                  Icons.location_on_outlined,
                  'Service location',
                  b.address,
                ),
                InfoRow(Icons.schedule, 'When', formatWhen(b.scheduledAt)),
                InfoRow(
                  Icons.payments_outlined,
                  'Estimated charge',
                  rupees(b.baseAmount),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Progress', style: AppText.h2),
          ),
          BookingTimeline(history: b.history),
        ],
      ),
    );
  }
}
