import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_dialogs.dart';
import '../widgets/live_jobs_widgets.dart';

class JobApplicantsScreen extends ConsumerWidget {
  final String jobId;

  const JobApplicantsScreen({super.key, required this.jobId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobState = ref.watch(jobByIdProvider(jobId));
    final applicantsState = ref.watch(jobApplicantsProvider(jobId));
    if (jobState.isLoading || applicantsState.isLoading) {
      return const Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (jobState.hasError || applicantsState.hasError) {
      final error = jobState.error ?? applicantsState.error!;
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(
          child: LiveJobsErrorState(
            error: error,
            onRetry: () {
              ref.invalidate(jobByIdProvider(jobId));
              ref.invalidate(jobApplicantsProvider(jobId));
            },
          ),
        ),
      );
    }
    final job = jobState.requireValue;
    final applicants = applicantsState.requireValue;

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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Work Applicants',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: LiveJobsColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${job.jobCode} • ${job.title}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: LiveJobsColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  // Dark Green Summary Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: LiveJobsColors.primaryDarkGreen,
                      borderRadius:
                          BorderRadius.circular(LiveJobsDimens.cardRadius),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${job.acceptedCount} of ${job.totalVacancies} workers accepted',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${job.remainingVacancies} remaining positions open',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: LiveJobsColors.cardWhite,
                            borderRadius: BorderRadius.circular(
                                LiveJobsDimens.pillRadius),
                          ),
                          child: Text(
                            switch (job.status) {
                              LiveJobStatus.acceptingWorkers =>
                                'Accepting Workers',
                              LiveJobStatus.partiallyFilled =>
                                'Partially Filled',
                              LiveJobStatus.fullyFilled => 'Fully Filled',
                              LiveJobStatus.inProgress => 'In Progress',
                              LiveJobStatus.completed => 'Completed',
                              LiveJobStatus.cancelled => 'Cancelled',
                              LiveJobStatus.expired => 'Expired',
                            },
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: LiveJobsColors.primaryDarkGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (applicants.isEmpty)
                    const LiveJobsCard(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'No workers have accepted this work yet.',
                            style: TextStyle(
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    ...applicants.map(
                      (applicant) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LiveJobsCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  LiveJobsAvatar(
                                    initials: applicant.initials,
                                    radius: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              applicant.name,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    LiveJobsColors.textPrimary,
                                              ),
                                            ),
                                            if (applicant.isVerified) ...[
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.verified_outlined,
                                                size: 16,
                                                color: LiveJobsColors
                                                    .primaryDarkGreen,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            applicant.primarySkill ??
                                                'Skill not listed',
                                            applicant.experienceYears == null
                                                ? 'Experience not listed'
                                                : '${applicant.experienceYears} yrs exp',
                                            applicant.rating == null
                                                ? 'No rating yet'
                                                : '${applicant.rating!.toStringAsFixed(1)} ★',
                                          ].join(' • '),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: LiveJobsColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    applicant.distanceKm == null
                                        ? 'Distance unavailable'
                                        : '${applicant.distanceKm!.toStringAsFixed(1)} km',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: LiveJobsColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${applicant.acceptedAtLabel} • Contact options are not available yet',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: LiveJobsColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: LiveJobsOutlinedButton(
                                      label: 'View Profile',
                                      onPressed: () => context.push(
                                        '/live-jobs/worker-profile/${applicant.id}?jobId=$jobId',
                                        extra: applicant,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: LiveJobsPrimaryButton(
                                      label: 'Contact Worker',
                                      onPressed: () => showInAppRelaySheet(
                                        context,
                                        personName: applicant.name,
                                        roleLabel: 'Sahayaka',
                                      ),
                                    ),
                                  ),
                                ],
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
      ),
    );
  }
}
