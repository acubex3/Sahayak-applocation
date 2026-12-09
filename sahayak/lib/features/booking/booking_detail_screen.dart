import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/calling_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/providers.dart';
import '../../data/models.dart';
import '../payments/razorpay_checkout_sheet.dart';
import 'booking_widgets.dart';
import 'price_negotiation_card.dart';

/// Customer view of one booking: status, Sahayak, calling, View on Map,
/// reschedule, Razorpay payment, OTPs, timer, bill.
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  String _message(Booking b) => switch (b.status) {
    BookingStatus.pending =>
      'Waiting for ${b.sahayakName} to accept your request.',
    BookingStatus.accepted =>
      '${b.sahayakName} accepted. They will start travelling closer to your time slot.',
    BookingStatus.onTheWay =>
      b.etaMinutes == null
          ? '${b.sahayakName} is on the way.'
          : '${b.sahayakName} is on the way. Estimated arrival in about ${b.etaMinutes} min.',
    BookingStatus.arrived =>
      '${b.sahayakName} has arrived. Share your Start OTP to begin.',
    BookingStatus.startOtpVerified ||
    BookingStatus.inProgress => 'Your service is in progress.',
    BookingStatus.completionSubmitted =>
      'Work is complete. Review the bill, then share the completion OTP.',
    BookingStatus.completionOtpVerified => 'Finishing up.',
    BookingStatus.completed => 'This booking is complete.',
    BookingStatus.declined => '${b.sahayakName} could not take this booking.',
    BookingStatus.cancelled => 'You cancelled this booking.',
  };

  Future<void> _rescheduleBooking(
    BuildContext context,
    WidgetRef ref,
    Booking b,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: b.scheduledAt.isAfter(today) ? b.scheduledAt : today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );
    if (pickedDate == null || !context.mounted) return;

    final availability = await ref.read(
      sahayakAvailabilityProvider(b.sahayakId).future,
    );
    if (!context.mounted) return;

    final slots = computeAvailableSlots(
      date: pickedDate,
      sahayakId: b.sahayakId,
      weeklyHours: availability.weeklyHours,
      blockedSlots: availability.blocks,
      bookings: ref.read(bookingStoreProvider),
    ).where((s) => s.available).toList();

    if (slots.isEmpty) {
      showToast(context, 'No available slots on that date.');
      return;
    }

    final chosen = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select New Time Slot', style: AppText.h2),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in slots)
                    FilterChipPill(
                      label: formatTime(s.dateTime),
                      selected: false,
                      onTap: () => Navigator.pop(ctx, s.dateTime),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && context.mounted) {
      runBookingAction(
        context,
        () => ref.read(bookingStoreProvider.notifier).reschedule(b.id, chosen),
        success: 'Booking rescheduled to ${formatWhen(chosen)}.',
      );
    }
  }

  Future<void> _payViaRazorpay(
    BuildContext context,
    WidgetRef ref,
    Booking b,
  ) async {
    final user = ref.read(userProfileProvider).valueOrNull;
    if (user == null) {
      showToast(context, 'Your profile is still loading. Please try again.');
      return;
    }
    final record = await showRazorpayCheckout(
      context,
      ref,
      purpose: PaymentPurpose.booking,
      title: '${b.service} · ${b.sahayakName}',
      amountInr: b.finalAmount,
      userName: user.fullName,
      userEmail: user.email,
      userPhone: user.mobile,
      referenceLabel: b.reference,
    );
    if (record == null || !context.mounted) return;
    if (record.status == PaymentStatus.paid && record.paymentId != null) {
      ref.read(bookingStoreProvider.notifier).markPaid(b.id, record.paymentId!);
      await showSuccessDialog(
        context,
        title: 'Payment Verified',
        message:
            'Paid ${rupees(b.finalAmount)}. Transaction ID: ${record.paymentId}.',
      );
    } else if (record.status == PaymentStatus.failed) {
      showToast(context, record.failureReason ?? 'Payment failed.');
    } else {
      showToast(context, 'Payment cancelled.');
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
                PageHeader(title: 'Booking'),
                EmptyState(icon: Icons.search_off, title: 'Booking not found'),
              ],
            ),
          ),
        ),
      );
    }

    final startOtp = b.status == BookingStatus.arrived
        ? store.otpFor(b.id, OtpKind.start)
        : null;
    final doneOtp = b.status == BookingStatus.completionSubmitted
        ? store.otpFor(b.id, OtpKind.completion)
        : null;
    final (tagBg, tagFg) = statusColors(b.status);

    return Scaffold(
      body: ScrollPage(
        children: [
          PageHeader(
            title: 'Booking details',
            subtitle: b.reference,
            fallback: '/bookings',
          ),
          const SizedBox(height: 14),
          SoftCard(
            color: tagBg,
            borderColor: null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.status.label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: tagFg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _message(b),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (b.status == BookingStatus.pending && b.priceAgreementEnabled) ...[
            PriceNegotiationCard(booking: b, isPartner: false),
            const SizedBox(height: 12),
          ],

          if (startOtp != null || b.status == BookingStatus.arrived) ...[
            OtpDisplayCard(
              title: 'Start OTP',
              code: startOtp,
              hint: 'Share this only with ${b.sahayakName} at your door.',
              expiresAt: store.otpInfo(b.id, OtpKind.start)?.expiresAt,
              onRegenerate: () =>
                  runBookingAction(context, () => store.regenerateOtp(b.id)),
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
            const SizedBox(height: 12),
          ],

          if (b.completion != null) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Bill summary', style: AppText.h2),
            ),
            BillSummary(details: b.completion!, completedAt: b.completedAt),
            const SizedBox(height: 10),
            if (!b.isPaid)
              AppButton(
                label: 'Pay ${rupees(b.finalAmount)} via Razorpay',
                icon: Icons.payments_outlined,
                onPressed: () => _payViaRazorpay(context, ref, b),
              )
            else
              SoftCard(
                color: AppColors.successBg,
                borderColor: null,
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Paid via Razorpay (${b.paymentTransactionId ?? 'Verified'})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
          ],

          if (b.status == BookingStatus.completionSubmitted) ...[
            OtpDisplayCard(
              title: 'Completion OTP',
              code: doneOtp,
              hint: 'Share this only after you have reviewed the work and the amount.',
              expiresAt: store.otpInfo(b.id, OtpKind.completion)?.expiresAt,
              onRegenerate: () =>
                  runBookingAction(context, () => store.regenerateOtp(b.id)),
            ),
            const SizedBox(height: 12),
          ],

          if (b.status == BookingStatus.completed &&
              b.startedAt != null &&
              b.completedAt != null) ...[
            SoftCard(
              child: InfoRow(
                Icons.timer_outlined,
                'Service duration',
                formatElapsed(b.completedAt!.difference(b.startedAt!)),
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (b.status == BookingStatus.declined) ...[
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (b.declineReason != null) ...[
                    const Text('Reason', style: AppText.caption),
                    Text(b.declineReason!, style: AppText.title),
                    const SizedBox(height: 10),
                  ],
                  AppButton(
                    label: 'Find another Sahayak',
                    onPressed: () {
                      final cats =
                          ref.read(categoriesProvider).valueOrNull ?? const [];
                      final matches = cats.where((c) => c.name == b.categoryName);
                      if (matches.isEmpty) {
                        context.go('/search');
                      } else {
                        context.go('/search/category/${matches.first.id}');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Sahayak card with Direct Call & View on Map
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AvatarCircle(name: b.sahayakName, size: 48),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.sahayakName,
                            style: AppText.title.copyWith(fontSize: 14),
                          ),
                          Text(b.sahayakTitle, style: AppText.caption),
                          if (b.status.canCall)
                            Text(
                              maskPhone(b.sahayakPhone),
                              style: AppText.caption,
                            ),
                        ],
                      ),
                    ),
                    if (b.status.canCall)
                      CircleIconButton(
                        icon: Icons.phone_outlined,
                        size: 42,
                        semanticLabel: 'Call ${b.sahayakName}',
                        onTap: () => CallingService.callPhone(
                          context,
                          rawPhone: b.sahayakPhone,
                          recipientName: b.sahayakName,
                        ),
                      ),
                  ],
                ),
                if (b.status == BookingStatus.onTheWay) ...[
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'View on Map',
                    icon: Icons.map_outlined,
                    variant: AppButtonVariant.outline,
                    height: 42,
                    onPressed: () => context.push('/booking/${b.id}/map'),
                  ),
                ],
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
                InfoRow(Icons.edit_note, 'Requirements', b.requirements),
                InfoRow(Icons.location_on_outlined, 'Location', b.address),
                InfoRow(Icons.schedule, 'Scheduled', formatWhen(b.scheduledAt)),
                InfoRow(
                  Icons.payments_outlined,
                  b.completion == null ? 'Estimated charge' : 'Final amount',
                  rupees(b.finalAmount),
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

          if (b.status.canReschedule) ...[
            const SizedBox(height: 14),
            AppButton(
              label: 'Reschedule Booking',
              icon: Icons.edit_calendar_outlined,
              variant: AppButtonVariant.tonal,
              onPressed: () => _rescheduleBooking(context, ref, b),
            ),
          ],
          if (b.status == BookingStatus.completed) ...[
            const SizedBox(height: 14),
            AppButton(
              label: 'Book again',
              variant: AppButtonVariant.outline,
              onPressed: () => context.push('/book/${b.sahayakId}'),
            ),
          ],
          if (b.status.customerCanCancel) ...[
            const SizedBox(height: 10),
            AppButton(
              label: 'Cancel booking',
              variant: AppButtonVariant.outline,
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Cancel this booking?',
                  message:
                      '${b.sahayakName} will be notified. The reserved slot will be released.',
                  confirmLabel: 'Cancel booking',
                  destructive: true,
                );
                if (ok && context.mounted) {
                  runBookingAction(
                    context,
                    () => store.cancel(b.id),
                    success: 'Booking cancelled.',
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
