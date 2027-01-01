import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_dialogs.dart';
import '../widgets/live_jobs_widgets.dart';

class JobDetailsScreen extends ConsumerStatefulWidget {
  final String jobId;

  const JobDetailsScreen({super.key, required this.jobId});

  @override
  ConsumerState<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends ConsumerState<JobDetailsScreen> {
  bool _isAccepting = false;

  @override
  Widget build(BuildContext context) {
    final jobId = widget.jobId;
    final jobState = ref.watch(jobByIdProvider(jobId));

    if (jobState.isLoading) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        appBar: AppBar(title: const Text('Work Details')),
        body: const SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (jobState.hasError) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        appBar: AppBar(title: const Text('Work Details')),
        body: SafeArea(
          child: LiveJobsErrorState(
            error: jobState.error!,
            onRetry: () => ref.invalidate(jobByIdProvider(jobId)),
          ),
        ),
      );
    }
    final job = jobState.requireValue;
    final canAccept = (job.status == LiveJobStatus.acceptingWorkers ||
            job.status == LiveJobStatus.partiallyFilled) &&
        job.remainingVacancies > 0;

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  LiveJobsCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => popOrGoToLiveJobsDashboard(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Work Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                  ),
                  LiveJobsCircleIconButton(
                    icon: Icons.flag_outlined,
                    onTap: () async {
                      final reason =
                          await showReportBlockSheet(context, job.clientName);
                      if (reason == null || !context.mounted) return;
                      try {
                        await ref.read(liveJobsActionsProvider).submitReport(
                              jobId: job.id,
                              reason: reason,
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Safety report submitted.')),
                        );
                      } on Exception catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Could not submit report: $error')),
                        );
                      }
                    },
                  ),
                  if (!job.isOwner) ...[
                    const SizedBox(width: 8),
                    LiveJobsCircleIconButton(
                      icon: Icons.block_outlined,
                      onTap: () async {
                        final confirmed = await showBlockUserConfirmation(
                          context,
                          job.clientName,
                        );
                        if (confirmed != true || !context.mounted) return;
                        try {
                          await ref
                              .read(liveJobsActionsProvider)
                              .blockUser(jobId: job.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('User blocked.'),
                            ),
                          );
                          popOrGoToLiveJobsDashboard(context);
                        } on Exception catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Could not block user: $error')),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                child: Column(
                  children: [
                    // Header Card
                    LiveJobsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              switch (job.status) {
                                LiveJobStatus.acceptingWorkers =>
                                  LiveJobsStatusPill.green('Accepting Workers'),
                                LiveJobStatus.partiallyFilled =>
                                  LiveJobsStatusPill.softGreen(
                                    'Partially Filled • ${job.remainingVacancies} Left',
                                  ),
                                LiveJobStatus.fullyFilled =>
                                  LiveJobsStatusPill.neutral('Fully Filled'),
                                LiveJobStatus.inProgress =>
                                  LiveJobsStatusPill.green('In Progress'),
                                LiveJobStatus.completed =>
                                  LiveJobsStatusPill.neutral('Completed'),
                                LiveJobStatus.cancelled =>
                                  LiveJobsStatusPill.neutral('Cancelled'),
                                LiveJobStatus.expired =>
                                  LiveJobsStatusPill.neutral('Expired'),
                              },
                              const Spacer(),
                              Text(
                                job.postedDateLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: LiveJobsColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            job.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          LiveJobsStatusPill.softGreen(job.category),
                          const SizedBox(height: 6),
                          Text(
                            'Experience: ${job.experiencePreferred}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (job.expiresAt != null) ...[
                      _ExpiryCountdownCard(expiresAt: job.expiresAt!),
                      const SizedBox(height: 12),
                    ],

                    // 2-Column Payment & Vacancies Highlight
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: LiveJobsColors.primaryDarkGreen,
                              borderRadius: BorderRadius.circular(
                                  LiveJobsDimens.cardRadius),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Daily Payment',
                                  style: TextStyle(
                                      fontSize: 11.5, color: Colors.white70),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹${job.dailyRateInr}/day',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Est. ₹${job.estTotalEarningsInr} total',
                                  style: const TextStyle(
                                      fontSize: 11.5, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LiveJobsCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Vacancies',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: LiveJobsColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${job.remainingVacancies} of ${job.totalVacancies} Left',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: LiveJobsColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${job.acceptedCount} worker${job.acceptedCount == 1 ? '' : 's'} accepted',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: LiveJobsColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Work Details Card
                    LiveJobsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Work Details',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            job.fullDetails,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Dates',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: LiveJobsColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      job.dateRangeLabel,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: LiveJobsColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Working Hours',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: LiveJobsColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      job.workingHoursLabel,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: LiveJobsColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Location Card
                    LiveJobsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Location',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: LiveJobsColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                job.distanceKm == null
                                    ? 'Distance unavailable'
                                    : '${job.distanceKm!.toStringAsFixed(1)} km away',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: LiveJobsColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: LiveJobsColors.innerSurface,
                              borderRadius: BorderRadius.circular(
                                  LiveJobsDimens.innerRadius),
                              border:
                                  Border.all(color: LiveJobsColors.borderLight),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 18,
                                  color: LiveJobsColors.primaryDarkGreen,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        job.city,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: LiveJobsColors.textPrimary,
                                        ),
                                      ),
                                      if (job.landmarkNote
                                          .trim()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          job.landmarkNote,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: LiveJobsColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Client Card
                    LiveJobsCard(
                      child: Row(
                        children: [
                          LiveJobsAvatar(
                            initials: job.clientInitials,
                            radius: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      job.clientName,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: LiveJobsColors.textPrimary,
                                      ),
                                    ),
                                    if (job.isClientVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_outlined,
                                        size: 16,
                                        color: LiveJobsColors.primaryDarkGreen,
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${job.clientJobsPosted} work requests posted • ${job.clientRating == null ? 'No rating yet' : '${job.clientRating!.toStringAsFixed(1)} rating'}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: LiveJobsColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Direct Client Payment Notice
                    const LiveJobsInfoBanner(
                      icon: Icons.payments_outlined,
                      title: 'Direct Client Payment',
                      message:
                          'Payment is arranged directly between the client and worker and is not tracked in the app. No platform charges are being generated while billing is unconfigured.',
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Sticky CTA
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: const BoxDecoration(
                color: LiveJobsColors.scaffoldBg,
                border: Border(
                  top: BorderSide(color: LiveJobsColors.borderLight),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LiveJobsPrimaryButton(
                      isLoading: _isAccepting,
                      label: canAccept
                          ? _isAccepting
                              ? 'Accepting...'
                              : 'Accept This Work'
                          : job.status == LiveJobStatus.cancelled
                              ? 'Work Cancelled'
                              : job.status == LiveJobStatus.completed
                                  ? 'Work Completed'
                                  : job.status == LiveJobStatus.expired
                                      ? 'Work Expired'
                                      : job.status == LiveJobStatus.inProgress
                                          ? 'Work In Progress'
                                          : 'All Positions Filled',
                      onPressed: !canAccept || _isAccepting
                          ? null
                          : () async {
                              final confirmed =
                                  await showAcceptJobConfirmationSheet(
                                context,
                                job: job,
                              );
                              if (confirmed == true && context.mounted) {
                                setState(() => _isAccepting = true);
                                try {
                                  await ref
                                      .read(liveJobsActionsProvider)
                                      .acceptJob(job.id);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text('You accepted "${job.title}".'),
                                    ),
                                  );
                                  context.push('/live-jobs/my-work');
                                } on Exception catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'Could not accept work: $error')),
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() => _isAccepting = false);
                                  }
                                }
                              }
                            },
                    ),
                    if (canAccept)
                      TextButton.icon(
                        onPressed: () => context.push(
                          '/live-jobs/subscriptions?scope=ACCEPT',
                        ),
                        icon: const Icon(
                          Icons.workspace_premium_outlined,
                          size: 18,
                        ),
                        label: const Text('View accepting plans'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiryCountdownCard extends StatefulWidget {
  const _ExpiryCountdownCard({required this.expiresAt});

  final DateTime expiresAt;

  @override
  State<_ExpiryCountdownCard> createState() => _ExpiryCountdownCardState();
}

class _ExpiryCountdownCardState extends State<_ExpiryCountdownCard> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.expiresAt.difference(_now);
    final remainingLabel = remaining.isNegative
        ? 'Expired'
        : remaining.inDays > 0
            ? '${remaining.inDays}d ${remaining.inHours.remainder(24)}h '
                '${remaining.inMinutes.remainder(60)}m'
            : remaining.inHours > 0
                ? '${remaining.inHours}h ${remaining.inMinutes.remainder(60)}m '
                    '${remaining.inSeconds.remainder(60)}s'
                : '${remaining.inMinutes}m ${remaining.inSeconds.remainder(60)}s';
    return LiveJobsCard(
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_bottom_rounded,
            color: LiveJobsColors.primaryDarkGreen,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Time remaining to accept this work',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LiveJobsColors.textSecondary,
              ),
            ),
          ),
          Text(
            remainingLabel,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: LiveJobsColors.primaryDarkGreen,
            ),
          ),
        ],
      ),
    );
  }
}
