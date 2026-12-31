import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class LiveJobsDashboardScreen extends ConsumerWidget {
  const LiveJobsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationAsync = ref.watch(liveJobsViewerLocationProvider);
    final location = locationAsync.when(
      data: (value) => value?.label ?? 'Location unavailable',
      loading: () => 'Loading location…',
      error: (_, __) => 'Location unavailable',
    );
    final viewerName = ref.watch(liveJobsViewerNameProvider);
    final isSahayak = ref.watch(liveJobsIsSahayakProvider);
    final radiusKm = ref.watch(selectedRadiusKmProvider);
    final selectedFilter = ref.watch(liveJobsFeedFilterProvider);
    final jobsState = ref.watch(filteredLiveJobsProvider);
    final notificationsState = ref.watch(liveJobNotificationsProvider);
    final quickActions = <({String label, IconData icon, String route})>[
      (
        label: 'My Work',
        icon: Icons.work_outline_rounded,
        route: '/live-jobs/my-work',
      ),
      (
        label: 'My Posted Work',
        icon: Icons.post_add_rounded,
        route: '/live-jobs/my-posted',
      ),
      if (isSahayak) ...[
        (
          label: 'Live Work Earnings',
          icon: Icons.account_balance_wallet_outlined,
          route: '/live-jobs/earnings',
        ),
        (
          label: 'My SAHAYAK Usage',
          icon: Icons.receipt_long_outlined,
          route: '/live-jobs/billing',
        ),
      ],
    ];
    final unreadCount =
        notificationsState.valueOrNull?.where((n) => n.isUnread).length ?? 0;

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: jobsState.when(
          loading: () => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: _liveWorkQuickActions(context, quickActions),
                ),
              ),
              const SliverFillRemaining(child: LiveJobsLoadingState()),
            ],
          ),
          error: (error, _) => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: _liveWorkQuickActions(context, quickActions),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: LiveJobsErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(liveJobsFeedProvider),
                ),
              ),
            ],
          ),
          data: (jobs) => CustomScrollView(
            slivers: [
              if (notificationsState.hasError)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Text(
                      'Live Work notifications could not be loaded.',
                      style: TextStyle(
                        color: LiveJobsColors.statusDueText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Location + Notification + RK Profile Avatar
                      Row(
                        children: [
                          LiveJobsCircleIconButton(
                            icon: Icons.arrow_back_rounded,
                            onTap: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/home');
                              }
                            },
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                InkWell(
                                  onTap: () => _showLocationRadiusPicker(
                                      context, ref, radiusKm),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: LiveJobsColors.textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$location • $radiusKm km',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: LiveJobsColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Live Work',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: LiveJobsColors.textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          LiveJobsCircleIconButton(
                            icon: Icons.notifications_none_rounded,
                            showDotBadge: unreadCount > 0,
                            onTap: () =>
                                context.push('/live-jobs/notifications'),
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<String>(
                            onSelected: (route) => context.push(route),
                            color: LiveJobsColors.cardWhite,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: '/live-jobs/my-work',
                                child: Text('My Work'),
                              ),
                              const PopupMenuItem(
                                value: '/live-jobs/my-posted',
                                child: Text('My Posted Work'),
                              ),
                              if (isSahayak) ...const [
                                PopupMenuItem(
                                  value: '/live-jobs/earnings',
                                  child: Text('Live Work Earnings'),
                                ),
                                PopupMenuItem(
                                  value: '/live-jobs/billing',
                                  child: Text('My SAHAYAK Usage'),
                                ),
                              ],
                            ],
                            child: LiveJobsAvatar(
                              initials: _initials(viewerName),
                              radius: 20,
                              dark: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Subheader + Post Work Job CTA
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Find work opportunities near you.',
                              style: TextStyle(
                                fontSize: 13,
                                color: LiveJobsColors.textSecondary,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => context.push('/live-jobs/post'),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text(
                              'Post Work',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: LiveJobsColors.primaryDarkGreen,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      _liveWorkQuickActions(context, quickActions),
                      const SizedBox(height: 12),

                      // Search Bar + Map Button
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: LiveJobsColors.cardWhite,
                                borderRadius: BorderRadius.circular(
                                    LiveJobsDimens.pillRadius),
                                border: Border.all(
                                    color: LiveJobsColors.borderLight),
                              ),
                              child: TextField(
                                onChanged: (val) => ref
                                    .read(liveJobsSearchQueryProvider.notifier)
                                    .state = val,
                                style: const TextStyle(fontSize: 13.5),
                                decoration: const InputDecoration(
                                  hintText: 'Search work title or category...',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: LiveJobsColors.textMuted,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search,
                                    size: 20,
                                    color: LiveJobsColors.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 11),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () => context.push('/live-jobs/nearby-map'),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: LiveJobsColors.cardWhite,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: LiveJobsColors.borderLight),
                              ),
                              child: const Icon(
                                Icons.map_outlined,
                                size: 20,
                                color: LiveJobsColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Filter Chips
                      LiveJobsFilterChipRow(
                        labels: LiveJobsFeedFilter.values
                            .map((e) => e.label)
                            .toList(),
                        selectedIndex:
                            LiveJobsFeedFilter.values.indexOf(selectedFilter),
                        onSelected: (index) => ref
                            .read(liveJobsFeedFilterProvider.notifier)
                            .state = LiveJobsFeedFilter.values[index],
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),

              // Job Feed Cards or Empty State
              if (jobs.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: LiveJobsCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: LiveJobsColors.softGreenSurface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.work_off_outlined,
                              color: LiveJobsColors.primaryDarkGreen,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No work available nearby right now.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'New opportunities will appear here when clients post work in your area.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          LiveJobsPrimaryButton(
                            label: 'Reset Filters',
                            onPressed: () {
                              ref
                                  .read(liveJobsSearchQueryProvider.notifier)
                                  .state = '';
                              ref
                                  .read(liveJobsFeedFilterProvider.notifier)
                                  .state = LiveJobsFeedFilter.allJobs;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  sliver: SliverList.separated(
                    itemCount: jobs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) => _LiveJobFeedCard(
                      job: jobs[index],
                      onViewDetails: () =>
                          context.push('/live-jobs/details/${jobs[index].id}'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLocationRadiusPicker(
    BuildContext context,
    WidgetRef ref,
    int currentRadius,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: LiveJobsColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search Location & Radius',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [25, 50, 100].map((km) {
                final selected = km == currentRadius;
                return ChoiceChip(
                  label: Text('Within $km km'),
                  selected: selected,
                  selectedColor: LiveJobsColors.primaryDarkGreen,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : LiveJobsColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    ref.read(selectedRadiusKmProvider.notifier).state = km;
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return 'U';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

Widget _liveWorkQuickActions(
  BuildContext context,
  List<({String label, IconData icon, String route})> actions,
) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Your Live Work',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: LiveJobsColors.textPrimary,
        ),
      ),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, constraints) {
          final tileWidth = (constraints.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final action in actions)
                SizedBox(
                  width: tileWidth,
                  child: _LiveJobsQuickAction(
                    label: action.label,
                    icon: action.icon,
                    onTap: () => context.push(action.route),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _LiveJobsQuickAction extends StatelessWidget {
  const _LiveJobsQuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(14);
    return Material(
      color: LiveJobsColors.cardWhite,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: LiveJobsColors.borderLight),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: LiveJobsColors.primaryDarkGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: LiveJobsColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: LiveJobsColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveJobFeedCard extends StatelessWidget {
  final LiveJob job;
  final VoidCallback onViewDetails;

  const _LiveJobFeedCard({
    required this.job,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final statusPill = switch (job.status) {
      LiveJobStatus.partiallyFilled => LiveJobsStatusPill.softGreen(
          'Partially Filled • ${job.remainingVacancies} Positions Available',
        ),
      LiveJobStatus.acceptingWorkers =>
        LiveJobsStatusPill.green('Accepting Workers'),
      LiveJobStatus.fullyFilled => LiveJobsStatusPill.neutral('Fully Filled'),
      _ => LiveJobsStatusPill.neutral(job.status.name),
    };

    return LiveJobsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: statusPill,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                job.postedAgoLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: LiveJobsColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (job.promotionalAccess) ...[
            LiveJobsStatusPill.softGreen('Promotional Access'),
            const SizedBox(height: 8),
          ],
          Text(
            job.title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: LiveJobsColors.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          LiveJobsStatusPill.softGreen(job.category),
          const SizedBox(height: 8),
          Text(
            job.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: LiveJobsColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              LiveJobsAvatar(initials: job.clientInitials, radius: 13),
              const SizedBox(width: 8),
              Text(
                job.clientName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: LiveJobsColors.textPrimary,
                ),
              ),
              if (job.isClientVerified) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.verified_outlined,
                  size: 15,
                  color: LiveJobsColors.primaryDarkGreen,
                ),
              ],
              const Spacer(),
              Text(
                job.distanceKm == null
                    ? job.city
                    : '${job.city} • ${job.distanceKm!.toStringAsFixed(1)} km',
                style: const TextStyle(
                  fontSize: 12,
                  color: LiveJobsColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: LiveJobsColors.innerSurface,
                    borderRadius:
                        BorderRadius.circular(LiveJobsDimens.innerRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Daily Payment',
                        style: TextStyle(
                          fontSize: 11,
                          color: LiveJobsColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${job.dailyRateInr}/day',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: LiveJobsColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: LiveJobsColors.innerSurface,
                    borderRadius:
                        BorderRadius.circular(LiveJobsDimens.innerRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Est. Earnings (${job.durationDays} ${job.durationDays == 1 ? 'Day' : 'Days'})',
                        style: const TextStyle(
                          fontSize: 11,
                          color: LiveJobsColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${job.estTotalEarningsInr}/worker',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: LiveJobsColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${job.acceptedCount} of ${job.totalVacancies} accepted • Starts ${job.startDateLabel}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: LiveJobsColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              job.isFullyFilled
                  ? LiveJobsOutlinedButton(
                      label: 'View Details',
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 9),
                      onPressed: onViewDetails,
                    )
                  : LiveJobsPrimaryButton(
                      label: 'View Details',
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 9),
                      onPressed: onViewDetails,
                    ),
            ],
          ),
        ],
      ),
    );
  }
}
