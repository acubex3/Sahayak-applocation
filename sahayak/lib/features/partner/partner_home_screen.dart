import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/city_label.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/ad_banner.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import '../booking/booking_widgets.dart';
import '../home/live_jobs_banner.dart';
import 'partner_widgets.dart';

void _showSahayakFullAddress(BuildContext context, String address) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Full Address'),
      content: SingleChildScrollView(
        child: Text(address.isEmpty ? 'No saved address yet.' : address),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

String _ratingLabel(AsyncValue<Sahayak>? summary) {
  if (summary == null || summary.isLoading) return '...';
  if (summary.hasError) return 'Unavailable';
  final sahayak = summary.valueOrNull;
  if (sahayak == null || sahayak.reviewCount == 0) return 'New';
  return '${sahayak.rating.toStringAsFixed(1)} ★';
}

class PartnerListingBanner extends ConsumerWidget {
  const PartnerListingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listing = ref.watch(partnerListingStatusProvider);
    if (listing.hasError && !listing.hasValue) {
      return ErrorState(
        error: listing.error!,
        onRetry: () => ref.invalidate(partnerListingStatusProvider),
      );
    }
    final status = listing.valueOrNull;
    if (status != 'PENDING_ACCEPTANCE') return const SizedBox.shrink();

    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Your profile is approved. Accept to go live and receive customer bookings.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await ref
                    .read(apiClientProvider)
                    .post(ApiEndpoints.acceptMyListing);
                ref.invalidate(partnerListingStatusProvider);
              } on AppException catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text(e.message)),
                );
                return;
              }
              try {
                await ref.read(bookingStoreProvider.notifier).refresh();
                messenger.showSnackBar(
                  const SnackBar(content: Text('You are live for customers')),
                );
              } on AppException catch (e) {
                messenger.showSnackBar(
                  SnackBar(
                      content: Text(
                          'Listing is live, but booking setup failed: ${e.message}')),
                );
              }
            },
            child: const Text('Accept & go live'),
          ),
        ],
      ),
    );
  }
}

class PartnerHomeScreen extends ConsumerWidget {
  const PartnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final profile = ref.watch(sahayakProfileProvider).valueOrNull;
    final ratingSummary =
        session.id.isEmpty ? null : ref.watch(sahayakProvider(session.id));
    final all = ref.watch(partnerBookingsProvider);
    final loadState = ref.watch(bookingLoadStateProvider);
    final store = ref.read(bookingStoreProvider.notifier);
    final bookingsUnavailable = loadState.hasError || loadState.isLoading;
    final now = DateTime.now();

    final requests = all.where((b) => b.status.isPending).toList();
    final schedule = all
        .where((b) => b.status.isAccepted || b.status.isActive)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final doneToday = all
        .where(
          (b) =>
              b.status == BookingStatus.completed &&
              b.completedAt != null &&
              sameDay(b.completedAt!, now),
        )
        .toList();
    final totalCompleted =
        all.where((b) => b.status == BookingStatus.completed).length;
    final todayEarnings = doneToday.fold<int>(0, (a, b) => a + b.finalAmount);
    final newRequest = requests.isEmpty ? null : requests.first;

    return ScrollPage(
      children: [
        HomeTopBar(
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleIconButton(
                icon: Icons.help_outline,
                semanticLabel: 'Help & Support',
                onTap: () => context.push('/support'),
              ),
              const SizedBox(width: 8),
              CircleIconButton(
                icon: Icons.notifications_none,
                showDot: ref.watch(unreadNotificationsCountProvider) > 0,
                semanticLabel: 'Notifications',
                onTap: () => context.push('/partner/notifications'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const PartnerListingBanner(),
        const SizedBox(height: 14),
        SoftCard(
          gradient: AppColors.bannerGradient,
          borderColor: null,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  AvatarCircle(
                    name: session.name,
                    size: 46,
                    ring: true,
                    bg: Colors.white,
                    photoPath: profile?.photoPath,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _showSahayakFullAddress(
                              context,
                              profile?.serviceAddress ?? '',
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 12,
                                    color: Color(0xFFDDEFD8),
                                  ),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      areaCityLabel(
                                        profile?.locationLabel,
                                        profile?.serviceAddress,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFFDDEFD8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stat(bookingsUnavailable ? '--' : rupees(todayEarnings),
                      'Today',
                      mono: true),
                  _stat(bookingsUnavailable ? '--' : '$totalCompleted',
                      'Bookings Done'),
                  _stat(_ratingLabel(ratingSummary), 'Rating'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const SoftCard(
          color: AppColors.chip,
          child: Row(
            children: [
              Icon(Icons.handshake_outlined, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Customers pay you directly for bookings. SAHAYAK does not collect a commission.',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ),
        const AdBanner(position: 'SAHAYAK_HOME'),
        const SizedBox(height: 16),
        const LiveJobsBanner(),
        SectionHeader(
          'New Request',
          trailing: newRequest != null && newRequest.urgent
              ? const Tag(
                  'Urgent',
                  bg: AppColors.errorBg,
                  fg: AppColors.error,
                  icon: Icons.bolt,
                )
              : (requests.length > 1
                  ? Tag('${requests.length} waiting', bg: AppColors.chip)
                  : null),
        ),
        if (loadState.hasError)
          ErrorState(
              error: loadState.error!,
              onRetry: () => runBookingAction(context, store.refresh))
        else if (loadState.isLoading && all.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (newRequest == null)
          const SoftCard(
            child: Text(
              'No new requests right now. We will alert you when one comes in.',
              style: AppText.body,
            ),
          )
        else
          RequestCard(
            booking: newRequest,
            onOpen: () => context.push('/p/booking/${newRequest.id}'),
            onAccept: () => runBookingAction(
              context,
              () => store.accept(newRequest.id),
              success: 'Booking accepted.',
            ),
            onDecline: () async {
              final reason = await showDeclineDialog(context);
              if (reason != null && context.mounted) {
                runBookingAction(
                  context,
                  () => store.decline(newRequest.id, reason: reason),
                  success: 'Booking declined.',
                );
              }
            },
          ),
        SectionHeader(
          "Today's Schedule",
          trailing: bookingsUnavailable
              ? null
              : Text('${schedule.length} upcoming', style: AppText.caption),
        ),
        if (schedule.isEmpty && !loadState.hasError && !loadState.isLoading)
          const SoftCard(
            child: Text('Nothing scheduled yet.', style: AppText.body),
          ),
        for (final b in schedule)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SoftCard(
              radius: AppRadius.md,
              onTap: () => context.push('/p/booking/${b.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${formatWhen(b.scheduledAt)} · ${b.status.label}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          b.service,
                          style: AppText.title.copyWith(fontSize: 13.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${b.customerName} · ${rupees(b.baseAmount)}',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 92,
                    child: AppButton(
                      label: b.status.isAccepted ? 'Start' : 'Continue',
                      height: 40,
                      onPressed: () => context.push('/p/booking/${b.id}'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _stat(String value, String label, {bool mono = false}) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: mono
                  ? AppText.mono(
                      size: 16,
                      color: Colors.white,
                      weight: FontWeight.w800,
                    )
                  : const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 10.5, color: Color(0xFFDDEFD8)),
            ),
          ],
        ),
      );
}
