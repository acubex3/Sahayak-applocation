import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config/app_config.dart';
import '../../core/services/calling_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/ad_banner.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../booking/booking_widgets.dart';
import '../booking/invoice_button.dart';
import 'partner_widgets.dart';

/// Sahayak view of one booking, with calling and live location sharing during travel.
class PartnerBookingScreen extends ConsumerWidget {
  const PartnerBookingScreen({super.key, required this.bookingId});
  final String bookingId;

  Future<void> _startTravel(
    BuildContext context,
    WidgetRef ref,
    BookingStore store,
    Booking b,
  ) async {
    final (lat, lng) = defaultBengaluruCoords(b.id);
    ref
        .read(liveLocationProvider.notifier)
        .updateLocation(b.id, lat: lat, lng: lng, etaMinutes: 15);
    runBookingAction(
      context,
      () => store.startTravel(b.id, 15),
      success: 'Customer notified. Live travel status active.',
    );
  }

  Future<void> _openMaps(BuildContext context, String address) async {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': address,
      'travelmode': 'driving',
    });
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) {
      showToast(context, 'Could not open Google Maps.');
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
                PageHeader(title: 'Booking', fallback: '/p/jobs'),
                EmptyState(icon: Icons.search_off, title: 'Booking not found'),
              ],
            ),
          ),
        ),
      );
    }

    final (tagBg, tagFg) = statusColors(b.status);
    final startInfo = store.otpInfo(b.id, OtpKind.start);
    final doneInfo = store.otpInfo(b.id, OtpKind.completion);
    final locked =
        b.addressMasked &&
        b.status != BookingStatus.pending &&
        b.status != BookingStatus.declined &&
        b.status != BookingStatus.cancelled;
    final statusLabel = locked ? 'Locked until 6:00 AM' : b.status.label;
    final statusColor = locked ? const Color(0xFF8A5200) : tagFg;
    final statusBackground = locked ? const Color(0xFFFFF1D1) : tagBg;
    String cityOnly() {
      if (!b.addressMasked) return b.address;
      final parts = b.address
          .split(',')
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toList();
      for (final part in parts) {
        final lower = part.toLowerCase();
        if (lower.contains('bengaluru') ||
            lower.contains('bangalore') ||
            lower.contains('karnataka')) {
          return 'Bengaluru';
        }
      }
      return 'City hidden';
    }

    final customerName = b.customerName.trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      body: ScrollPage(
        children: [
          PageHeader(
            title: 'Booking details',
            subtitle: b.reference,
            fallback: '/p/jobs',
          ),
          const SizedBox(height: 14),
          SoftCard(
            color: statusBackground,
            borderColor: null,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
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

          if (locked) ...[
            const SoftCard(
              color: Color(0xFFFFF1D1),
              borderColor: Color(0xFFE8C987),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, color: Color(0xFF8A5200)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Customer details open at 6:00 AM on the booking date.',
                      style: TextStyle(
                        color: Color(0xFF8A5200),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (b.cancellationRequestStatus == 'REQUESTED') ...[
            SoftCard(
              color: AppColors.infoBg,
              borderColor: null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Customer requested cancellation',
                    style: AppText.title,
                  ),
                  if (b.cancellationReason != null &&
                      b.cancellationReason!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Reason: ${b.cancellationReason}'),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Reject',
                          variant: AppButtonVariant.outline,
                          onPressed: () => runBookingAction(
                            context,
                            () => store.respondToCancellation(
                              b.id,
                              approved: false,
                            ),
                            success: 'Cancellation request declined.',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: 'Approve',
                          onPressed: () => runBookingAction(
                            context,
                            () => store.respondToCancellation(
                              b.id,
                              approved: true,
                            ),
                            success:
                                'Booking cancelled; refund requested if already paid.',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Contact Support',
                    variant: AppButtonVariant.tonal,
                    onPressed: () => CallingService.callPhone(
                      context,
                      rawPhone: AppConfig.runtimeSupportPhone,
                      recipientName: 'SAHAYAK Support',
                    ),
                  ),
                ],
              ),
            ),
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
                    onPressed: () => runBookingAction(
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
          if (b.cancellationRequestStatus != 'REQUESTED' &&
              !locked &&
              b.status == BookingStatus.accepted) ...[
            AppButton(
              label: 'Start travel',
              icon: Icons.directions_walk,
              height: 46,
              onPressed: () => _startTravel(context, ref, store, b),
            ),
            const SizedBox(height: 12),
          ],
          if (b.cancellationRequestStatus != 'REQUESTED' &&
              !locked &&
              b.status == BookingStatus.onTheWay) ...[
            const SoftCard(
              child: Text(
                'You are on the way. Location sharing stops when you arrive.',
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
          if (b.cancellationRequestStatus != 'REQUESTED' &&
              !locked &&
              b.status == BookingStatus.arrived) ...[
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
          if (!locked &&
              b.status == BookingStatus.inProgress &&
              b.startedAt != null) ...[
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
          if (!locked && b.status == BookingStatus.completionSubmitted) ...[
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
                AvatarCircle(
                  name: locked ? customerName : b.customerName,
                  size: 46,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locked ? customerName : b.customerName,
                        style: AppText.title.copyWith(fontSize: 14),
                      ),
                      if (locked)
                        Text(cityOnly(), style: AppText.caption)
                      else if (b.status.canCall && b.customerPhone.isNotEmpty)
                        Text('+91 ${b.customerPhone}', style: AppText.caption)
                      else if (b.status.canCall)
                        const Text(
                          'Customer details open at 6:00 AM on the booking date',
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
                if (!locked && b.status.canCall && b.customerPhone.isNotEmpty)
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
          const AdBanner(position: 'BOOKING_DETAILS'),
          SoftCard(
            child: Column(
              children: [
                InfoRow(
                  Icons.build_outlined,
                  'Service',
                  '${b.service} · ${b.categoryName}',
                ),
                if (!locked)
                  InfoRow(
                    Icons.edit_note,
                    'Customer requirements',
                    b.requirements.isEmpty ? 'Not specified' : b.requirements,
                  ),
                InfoRow(
                  Icons.location_on_outlined,
                  'Service location',
                  locked ? cityOnly() : b.address,
                ),
                if (locked)
                  const SizedBox.shrink()
                else if (b.addressMasked)
                  const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Full address will be visible after you accept',
                        style: AppText.caption,
                      ),
                    ),
                  ),
                if (!locked && b.status.canCall && !b.addressMasked)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: AppButton(
                      label: 'Location',
                      icon: Icons.navigation_outlined,
                      variant: AppButtonVariant.outline,
                      height: 42,
                      onPressed: () => _openMaps(context, b.address),
                    ),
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
          if (!locked) ...[
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Progress', style: AppText.h2),
            ),
            BookingTimeline(history: b.history),
          ],
        ],
      ),
    );
  }
}
