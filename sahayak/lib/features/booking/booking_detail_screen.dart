import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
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
import '../search/result_filters.dart';
import '../payments/razorpay_checkout_sheet.dart';
import 'booking_widgets.dart';
import 'invoice_button.dart';

/// Customer view of one booking: status, Sahayak, calling, View on Map,
/// reschedule, direct-payment info, rating, OTPs, timer, bill.
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  String _message(Booking b) {
    if (b.cancellationRequestStatus == 'REQUESTED') {
      return 'Your cancellation request is waiting for ${b.sahayakName}. Service cannot progress until they respond.';
    }
    return switch (b.status) {
        BookingStatus.pending =>
          'Waiting for ${b.sahayakName} to accept your request.',
        BookingStatus.accepted =>
          '${b.sahayakName} accepted. They will start travelling closer to your time slot.',
        BookingStatus.onTheWay => '${b.sahayakName} is on the way.',
        BookingStatus.arrived =>
          '${b.sahayakName} has arrived. Share your Start OTP to begin.',
        BookingStatus.startOtpVerified ||
        BookingStatus.inProgress =>
          'Your service is in progress.',
        BookingStatus.completionSubmitted =>
          'Work is complete. Review the bill, then share the completion OTP.',
        BookingStatus.completionOtpVerified => 'Finishing up.',
        BookingStatus.completed => 'This booking is complete.',
        BookingStatus.declined =>
          '${b.sahayakName} could not take this booking.',
        BookingStatus.cancelled => 'You cancelled this booking.',
    };
  }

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

    final chosen = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Select New Time Slot'),
            leading: IconButton(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Wrap(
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
            ),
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
    final paymentRequired = b.paymentStatus == 'PAYMENT_REQUIRED';
    final paidOnline = b.paymentStatus == 'PAID';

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

          if (b.cancellationRequestStatus == 'REQUESTED') ...[
            SoftCard(
              color: AppColors.infoBg,
              borderColor: null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cancellation request sent',
                    style: AppText.title,
                  ),
                  if (b.cancellationReason != null &&
                      b.cancellationReason!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Reason: ${b.cancellationReason}'),
                  ],
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Contact Support',
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.push('/support'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (b.cancellationRequestStatus == 'REJECTED') ...[
            SoftCard(
              color: AppColors.chip,
              borderColor: null,
              child: Text(
                b.cancellationResponseNote?.isNotEmpty == true
                    ? 'Cancellation declined: ${b.cancellationResponseNote}. The booking remains active and service charges still apply.'
                    : 'Cancellation declined. The booking remains active and service charges still apply.',
                style: AppText.body,
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (paymentRequired) ...[
            SoftCard(
              color: AppColors.infoBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Online payment required', style: AppText.title),
                  const SizedBox(height: 4),
                  Text(
                    'Pay ${rupees(b.finalAmount)} securely through SAHAYAK. The backend verifies payment before recording it.',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Pay securely',
                    icon: Icons.lock_outline,
                    onPressed: () async {
                      final profile = ref.read(userProfileProvider).valueOrNull;
                      if (profile == null) {
                        showToast(context, 'Your profile is still loading.');
                        return;
                      }
                      final record = await showRazorpayCheckout(
                        context,
                        ref,
                        purpose: PaymentPurpose.booking,
                        title: 'Booking ${b.reference}',
                        amountInr: b.finalAmount,
                        userName: profile.fullName,
                        userEmail: profile.email,
                        userPhone: profile.mobile,
                        referenceLabel: b.id,
                      );
                      if (record?.status != PaymentStatus.paid ||
                          !context.mounted) {
                        return;
                      }
                      try {
                        await store.refresh();
                        if (context.mounted) {
                          showToast(context, 'Payment verified successfully.');
                        }
                      } on AppException catch (error) {
                        if (context.mounted) {
                          showToast(
                            context,
                            'Payment was verified, but booking status could not refresh: ${error.message}',
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ] else if (paidOnline) ...[
            const SoftCard(
              color: AppColors.successBg,
              child: Row(
                children: [
                  Icon(Icons.verified_outlined, color: AppColors.success),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payment verified by SAHAYAK.',
                      style: AppText.title,
                    ),
                  ),
                ],
              ),
            ),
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
            SoftCard(
              color: paidOnline ||
                      (b.status == BookingStatus.completed &&
                          b.paymentStatus == 'PAY_AFTER_SERVICE')
                  ? AppColors.successBg
                  : AppColors.chip,
              borderColor: null,
              child: Row(
                children: [
                  Icon(
                    paidOnline ||
                            (b.status == BookingStatus.completed &&
                                b.paymentStatus == 'PAY_AFTER_SERVICE')
                        ? Icons.check_circle
                        : paymentRequired
                            ? Icons.lock_outline
                            : Icons.handshake_outlined,
                    color: paidOnline ||
                            (b.status == BookingStatus.completed &&
                                b.paymentStatus == 'PAY_AFTER_SERVICE')
                        ? AppColors.success
                        : AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      paidOnline
                          ? 'Payment of ${rupees(b.finalAmount)} was verified by SAHAYAK.'
                          : paymentRequired
                              ? 'Payment of ${rupees(b.finalAmount)} is due through the SAHAYAK app.'
                              : b.status == BookingStatus.completed
                                  ? 'Paid ${rupees(b.finalAmount)} directly to ${b.sahayakName}'
                                  : 'Pay ${rupees(b.finalAmount)} directly to ${b.sahayakName} (cash or UPI)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (b.status == BookingStatus.completionSubmitted && !b.isRated) ...[
            RatingCard(
              sahayakName: b.sahayakName,
              onSubmit: (stars, review) => runBookingAction(
                context,
                () => store.rate(b.id, stars, review: review),
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (b.status == BookingStatus.completionSubmitted && b.isRated) ...[
            OtpDisplayCard(
              title: 'Completion OTP',
              code: doneOtp,
              hint:
                  'Share this only after you have reviewed the work and the amount.',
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
                      final matches =
                          cats.where((c) => c.name == b.categoryName);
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
                              b.sahayakPhone.isEmpty
                                  ? 'Number not shared'
                                  : '+91 ${b.sahayakPhone}',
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
                InfoRow(
                  Icons.edit_note,
                  'Requirements',
                  b.requirements.isEmpty ? 'Not specified' : b.requirements,
                ),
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
            InvoiceButton(bookingId: b.id),
            const SizedBox(height: 10),
            AppButton(
              label: 'Book Another Sahayak',
              variant: AppButtonVariant.outline,
              onPressed: () {
                final categories =
                    ref.read(categoriesProvider).valueOrNull ?? const [];
                ServiceCategory? category;
                for (final item in categories) {
                  if (item.name.toLowerCase() == b.categoryName.toLowerCase()) {
                    category = item;
                    break;
                  }
                }
                if (category == null) {
                  context.go('/search');
                  return;
                }
                context.push(
                  '/search/category/${category.id}',
                  extra: ResultFilters(excludedSahayakId: b.sahayakId),
                );
              },
            ),
          ],
          if (b.status.customerCanCancel) ...[
            const SizedBox(height: 10),
            AppButton(
              label: b.status == BookingStatus.pending
                  ? 'Cancel booking'
                  : 'Request cancellation',
              variant: AppButtonVariant.outline,
              onPressed: () async {
                final immediate = b.status == BookingStatus.pending;
                final ok = await showConfirmDialog(
                  context,
                  title: immediate
                      ? 'Cancel this booking?'
                      : 'Request cancellation?',
                  message: immediate
                      ? '${b.sahayakName} will be notified. The reserved slot will be released.'
                      : '${b.sahayakName} must approve this request. The booking remains active until they respond.',
                  confirmLabel:
                      immediate ? 'Cancel booking' : 'Request cancellation',
                  destructive: true,
                );
                if (ok && context.mounted) {
                  runBookingAction(
                    context,
                    () async {
                      final updated = await store.cancel(b.id);
                      if (context.mounted) {
                        showToast(
                          context,
                          updated.status == BookingStatus.cancelled
                              ? 'Booking cancelled.'
                              : 'Cancellation request sent. Contact support if the Sahayak does not respond.',
                        );
                      }
                    },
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
