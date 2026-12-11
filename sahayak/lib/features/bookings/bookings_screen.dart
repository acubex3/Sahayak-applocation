import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../booking/booking_widgets.dart';

/// Customer dashboard. All data comes from the booking store (backend later).
class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  int _tab = 0; // 0 all, 1 active (pending, accepted, in progress), 2 past

  Widget _section(String title, List<Booking> list, {Widget? trailing}) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title, trailing: trailing),
        for (final b in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: b.status.isActive
                ? _ActiveCard(booking: b)
                : BookingCard(
                    booking: b,
                    onTap: () => context.push('/booking/${b.id}'),
                  ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(customerBookingsProvider);
    final loadState = ref.watch(bookingLoadStateProvider);
    final pending = all.where((b) => b.status.isPending).toList();
    final accepted = all.where((b) => b.status.isAccepted).toList();
    final active = all.where((b) => b.status.isActive).toList();
    final completed =
        all.where((b) => b.status == BookingStatus.completed).toList();
    final closed = all
        .where(
          (b) =>
              b.status == BookingStatus.cancelled ||
              b.status == BookingStatus.declined,
        )
        .toList();

    final showOpen = _tab != 2;
    final showPast = _tab != 1;
    final nothing =
        (showOpen ? pending.length + accepted.length + active.length : 0) +
                (showPast ? completed.length + closed.length : 0) ==
            0;

    return ScrollPage(
      onRefresh: () async {
        await runBookingAction(
            context, () => ref.read(bookingStoreProvider.notifier).refresh());
      },
      children: [
        const Text('My Bookings', style: AppText.h1),
        const SizedBox(height: 2),
        const Text(
          'Track requests, arrivals, active services and receipts',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        SegmentTabs(
          labels: ['All (${all.length})', 'Active', 'Past'],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        if (loadState.hasError)
          ErrorState(
            error: loadState.error!,
            onRetry: () => runBookingAction(context,
                () => ref.read(bookingStoreProvider.notifier).refresh()),
          )
        else if (loadState.isLoading && all.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (nothing)
          const EmptyState(
            icon: Icons.event_busy,
            title: 'No bookings here yet',
            message: 'Book a Sahayak and your visits will show up here.',
          ),
        if (showOpen) ...[
          _section(
            'Active Now',
            active,
            trailing: const Tag(
              'Live',
              bg: AppColors.successBg,
              fg: AppColors.success,
            ),
          ),
          _section('Pending', pending),
          _section('Accepted', accepted),
        ],
        if (showPast) ...[
          _section('Completed', completed),
          _section('Cancelled & Declined', closed),
        ],
      ],
    );
  }
}

/// Green card for services that are on the way / arrived / in progress.
class _ActiveCard extends ConsumerWidget {
  const _ActiveCard({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final otp = b.status == BookingStatus.arrived
        ? ref.read(bookingStoreProvider.notifier).otpFor(b.id, OtpKind.start)
        : null;
    final line = switch (b.status) {
      BookingStatus.onTheWay => b.etaMinutes == null
          ? 'On the way'
          : 'On the way · about ${b.etaMinutes} min',
      BookingStatus.arrived => 'Arrived · share your Start OTP',
      BookingStatus.inProgress => 'Service in progress',
      BookingStatus.completionSubmitted => 'Review bill & share completion OTP',
      _ => b.status.label,
    };
    return SoftCard(
      gradient: AppColors.bannerGradient,
      borderColor: null,
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/booking/${b.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarCircle(
                name: b.sahayakName,
                size: 44,
                ring: true,
                bg: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.sahayakName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${b.sahayakTitle} · ${b.service}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFFCDE5C8),
                      ),
                    ),
                  ],
                ),
              ),
              Tag(
                b.status.label,
                bg: Colors.black.withValues(alpha: 0.25),
                fg: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            line,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (otp != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Start OTP',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    otp,
                    style: AppText.mono(
                      size: 22,
                      weight: FontWeight.w800,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          AppButton(
            label: 'View Progress',
            icon: Icons.timeline,
            variant: AppButtonVariant.amber,
            height: 42,
            onPressed: () => context.push('/booking/${b.id}'),
          ),
        ],
      ),
    );
  }
}
