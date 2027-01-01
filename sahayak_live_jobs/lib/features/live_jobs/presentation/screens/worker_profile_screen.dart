import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_dialogs.dart';
import '../widgets/live_jobs_widgets.dart';

class WorkerProfileScreen extends ConsumerWidget {
  final String workerId;
  final String jobId;
  final JobApplicant? applicant;

  const WorkerProfileScreen({
    super.key,
    required this.workerId,
    required this.jobId,
    this.applicant,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final worker = applicant;
    if (worker == null || worker.id != workerId) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        appBar: AppBar(title: const Text('Worker Profile')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Profile details are available from this work’s accepted workers list.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            children: [
              Row(
                children: [
                  LiveJobsCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => popOrGoToLiveJobsDashboard(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Worker Profile',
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
                          await showReportBlockSheet(context, worker.name);
                      if (reason == null || !context.mounted) return;
                      try {
                        await ref.read(liveJobsActionsProvider).submitReport(
                              jobId: jobId,
                              targetUserId: worker.id,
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
                  const SizedBox(width: 8),
                  LiveJobsCircleIconButton(
                    icon: Icons.block_outlined,
                    onTap: () async {
                      final confirmed = await showBlockUserConfirmation(
                        context,
                        worker.name,
                      );
                      if (confirmed != true || !context.mounted) return;
                      try {
                        await ref.read(liveJobsActionsProvider).blockUser(
                              jobId: jobId,
                              targetUserId: worker.id,
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('User blocked.')),
                        );
                        context.pop();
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
              ),
              const SizedBox(height: 16),
              LiveJobsCard(
                child: Column(
                  children: [
                    LiveJobsAvatar(
                      initials: worker.initials,
                      radius: 34,
                      dark: true,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          worker.name,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (worker.isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_outlined,
                            size: 18,
                            color: LiveJobsColors.primaryDarkGreen,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${worker.primarySkill ?? 'Skill not listed'} • ${worker.distanceKm == null ? 'Distance unavailable' : '${worker.distanceKm!.toStringAsFixed(1)} km away'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: LiveJobsColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: LiveJobsMetricTile(
                            label: 'Rating',
                            value: worker.rating == null
                                ? 'Not rated'
                                : '${worker.rating!.toStringAsFixed(1)} ★',
                            valueFirst: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LiveJobsMetricTile(
                            label: 'Experience',
                            value: worker.experienceYears == null
                                ? 'Not listed'
                                : '${worker.experienceYears} yrs',
                            valueFirst: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LiveJobsMetricTile(
                            label: 'Work Done',
                            value: worker.jobsCompleted?.toString() ??
                                'Not listed',
                            valueFirst: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              LiveJobsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'About & Skills',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      worker.bio?.trim().isNotEmpty == true
                          ? worker.bio!
                          : 'No public profile description available.',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: LiveJobsColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (worker.skills.isEmpty)
                      const Text(
                        'No skills are listed on the profile.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: LiveJobsColors.textSecondary,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: worker.skills
                            .map((skill) => LiveJobsStatusPill.softGreen(skill))
                            .toList(),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: LiveJobsPrimaryButton(
                  label: 'Contact Worker',
                  onPressed: () => showInAppRelaySheet(
                    context,
                    personName: worker.name,
                    roleLabel: 'Sahayaka',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
