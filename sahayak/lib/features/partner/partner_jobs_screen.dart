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
import 'partner_widgets.dart';

/// Sahayak dashboard: incoming requests, active work and history.
class PartnerJobsScreen extends ConsumerStatefulWidget {
  const PartnerJobsScreen({super.key});

  @override
  ConsumerState<PartnerJobsScreen> createState() => _PartnerJobsScreenState();
}

class _PartnerJobsScreenState extends ConsumerState<PartnerJobsScreen> {
  int _tab = 0; // 0 requests, 1 active, 2 history

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(partnerBookingsProvider);
    final loadState = ref.watch(bookingLoadStateProvider);
    final store = ref.read(bookingStoreProvider.notifier);
    final requests = all.where((b) => b.status.isPending).toList();
    final active = all
        .where((b) => b.status.isAccepted || b.status.isActive)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final history = all.where((b) => b.status.isClosed).toList();

    final list = switch (_tab) {
      0 => requests,
      1 => active,
      _ => history,
    };

    return ScrollPage(
      onRefresh: () async {
        await runBookingAction(context, store.refresh);
      },
      children: [
        const Text('Bookings Queue', style: AppText.h1),
        const SizedBox(height: 2),
        const Text(
          'Manage requests, upcoming and active visits, and history',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        SegmentTabs(
          labels: [
            'Requests (${requests.length})',
            'Active (${active.length})',
            'History',
          ],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 12),
        if (loadState.hasError)
          ErrorState(
              error: loadState.error!,
              onRetry: () => runBookingAction(context, store.refresh))
        else if (loadState.isLoading && all.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (list.isEmpty)
          EmptyState(
            icon: Icons.assignment_outlined,
            title: switch (_tab) {
              0 => 'No new requests',
              1 => 'Nothing active',
              _ => 'No history yet',
            },
            message: _tab == 0
                ? 'New requests appear as soon as customers book you.'
                : '',
          ),
        for (final b in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _tab == 0
                ? RequestCard(
                    booking: b,
                    onOpen: () => context.push('/p/booking/${b.id}'),
                    onAccept: () => runBookingAction(
                      context,
                      () => store.accept(b.id),
                      success: 'Booking accepted.',
                    ),
                    onDecline: () async {
                      final reason = await showDeclineDialog(context);
                      if (reason != null && context.mounted) {
                        runBookingAction(
                          context,
                          () => store.decline(b.id, reason: reason),
                          success: 'Booking declined.',
                        );
                      }
                    },
                  )
                : BookingCard(
                    booking: b,
                    forPartner: true,
                    onTap: () => context.push('/p/booking/${b.id}'),
                    trailing: b.status == BookingStatus.completed
                        ? Text(
                            '+${rupees(b.finalAmount)}',
                            style: AppText.mono(
                              size: 13,
                              color: AppColors.success,
                            ),
                          )
                        : null,
                  ),
          ),
      ],
    );
  }
}
