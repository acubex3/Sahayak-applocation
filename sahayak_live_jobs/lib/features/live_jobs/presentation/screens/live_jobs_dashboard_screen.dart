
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

    final unreadCount =
        notificationsState.valueOrNull?.where((n) => n.isUnread).length ?? 0;

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: jobsState.when(
          loading: () => const LiveJobsLoadingState(),
          error: (error, _) => LiveJobsErrorState(
            error: error,
            onRetry: () => ref.invalidate(liveJobsFeedProvider),
          ),
          data: (jobs) => CustomScrollView(
            slivers: [
              if (notificationsState.hasError)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Text(
                      'Notifications unavailable.',
                      style: TextStyle(
                        color: LiveJobsColors.statusDueText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),

              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                    context,
                                    ref,
                                    radiusKm,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: LiveJobsColors.textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '$location • $radiusKm km',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color:
                                                LiveJobsColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Live Work',
                                  style: TextStyle(
                                    fontSize: 23,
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

                      const SizedBox(height: 14),

                      // Post Work
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              context.push('/live-jobs/post'),
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text(
                            'Post Work',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                LiveJobsColors.primaryDarkGreen,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 10,
                            ),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Search and map
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: LiveJobsColors.cardWhite,
                                borderRadius: BorderRadius.circular(
                                  LiveJobsDimens.pillRadius,
                                ),
                                border: Border.all(
                                  color: LiveJobsColors.borderLight,
                                ),
                              ),
                              child: TextField(
                                onChanged: (val) => ref
                                    .read(
                                      liveJobsSearchQueryProvider.notifier,
                                    )
                                    .state = val,
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  hintText: 'Search jobs...',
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
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () =>
                                context.push('/live-jobs/nearby-map'),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: LiveJobsColors.cardWhite,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: LiveJobsColors.borderLight,
                                ),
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

                      // Filters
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

              // Job list
              if (jobs.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: LiveJobsCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 28,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: const BoxDecoration(
                              color: LiveJobsColors.softGreenSurface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.work_off_outlined,
                              color: LiveJobsColors.primaryDarkGreen,
                              size: 25,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No jobs found',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Try changing your search or filters.',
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
                                  .read(
                                    liveJobsSearchQueryProvider.notifier,
                                  )
                                  .state = '';
                              ref
                                  .read(
                                    liveJobsFeedFilterProvider.notifier,
                                  )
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
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) => _LiveJobFeedCard(
                      job: jobs[index],
                      onViewDetails: () => context.push(
                        '/live-jobs/details/${jobs[index].id}',
                      ),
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
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search Location & Radius',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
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
                    color: selected
                        ? Colors.white
                        : LiveJobsColors.textPrimary,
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

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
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
    final statusLabel = switch (job.status) {
      LiveJobStatus.partiallyFilled =>
        '${job.remainingVacancies} spots left',
      LiveJobStatus.acceptingWorkers => 'Hiring',
      LiveJobStatus.fullyFilled => 'Filled',
      _ => job.status.name,
    };

    final statusPill = switch (job.status) {
      LiveJobStatus.partiallyFilled =>
        LiveJobsStatusPill.softGreen(statusLabel),
      LiveJobStatus.acceptingWorkers =>
        LiveJobsStatusPill.green(statusLabel),
      LiveJobStatus.fullyFilled =>
        LiveJobsStatusPill.neutral(statusLabel),
      _ => LiveJobsStatusPill.neutral(statusLabel),
    };

    return LiveJobsCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status and posting time
          Row(
            children: [
              statusPill,
              const Spacer(),
              Text(
                job.postedAgoLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: LiveJobsColors.textMuted,
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

          // Job title
          Text(
            job.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: LiveJobsColors.textPrimary,
            ),
          ),

          const SizedBox(height: 6),

          // Category
          Text(
            job.category,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: LiveJobsColors.primaryDarkGreen,
            ),
          ),

          const SizedBox(height: 7),

          // Short description
          Text(
            job.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: LiveJobsColors.textSecondary,
            ),
          ),

          const SizedBox(height: 12),

          // Client and location
          Row(
            children: [
              LiveJobsAvatar(
                initials: job.clientInitials,
                radius: 13,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        job.clientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: LiveJobsColors.textPrimary,
                        ),
                      ),
                    ),
                    if (job.isClientVerified) ...[
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: LiveJobsColors.primaryDarkGreen,
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: LiveJobsColors.textSecondary,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  job.distanceKm == null
                      ? job.city
                      : '${job.distanceKm!.toStringAsFixed(1)} km',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: LiveJobsColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Payment details
          Row(
            children: [
              Expanded(
                child: _JobInfoBox(
                  label: 'Daily pay',
                  value: '₹${job.dailyRateInr}',
                  suffix: '/day',
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _JobInfoBox(
                  label: 'Total earnings',
                  value: '₹${job.estTotalEarningsInr}',
                  suffix: '/worker',
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Vacancies and action
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${job.acceptedCount}/${job.totalVacancies} workers',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Starts ${job.startDateLabel}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: LiveJobsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              job.isFullyFilled
                  ? LiveJobsOutlinedButton(
                      label: 'View Details',
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),
                      onPressed: onViewDetails,
                    )
                  : LiveJobsPrimaryButton(
                      label: 'View Details',
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),
                      onPressed: onViewDetails,
                    ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JobInfoBox extends StatelessWidget {
  const _JobInfoBox({
    required this.label,
    required this.value,
    required this.suffix,
  });

  final String label;
  final String value;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: LiveJobsColors.innerSurface,
        borderRadius: BorderRadius.circular(
          LiveJobsDimens.innerRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: LiveJobsColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: LiveJobsColors.textPrimary,
                  ),
                ),
                TextSpan(
                  text: suffix,
                  style: const TextStyle(
                    fontSize: 10,
                    color: LiveJobsColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
