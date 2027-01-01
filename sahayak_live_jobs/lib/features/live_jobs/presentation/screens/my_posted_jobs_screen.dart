import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_dialogs.dart';
import '../widgets/live_jobs_widgets.dart';

class MyPostedJobsScreen extends ConsumerStatefulWidget {
  const MyPostedJobsScreen({super.key});

  @override
  ConsumerState<MyPostedJobsScreen> createState() => _MyPostedJobsScreenState();
}

class _MyPostedJobsScreenState extends ConsumerState<MyPostedJobsScreen> {
  int _selectedFilter = 0;
  final Set<String> _cancelingIds = {};

  static const _filters = [
    'All',
    'Active',
    'Pending Responses',
    'In Progress',
    'Completed',
  ];

  @override
  Widget build(BuildContext context) {
    final postedState = ref.watch(postedJobsProvider);
    if (postedState.isLoading) {
      return const Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (postedState.hasError) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(
          child: LiveJobsErrorState(
            error: postedState.error!,
            onRetry: () => ref.invalidate(postedJobsProvider),
          ),
        ),
      );
    }
    final summary = postedState.requireValue;
    final allPosted = summary.jobs;

    final filtered = allPosted.where((job) {
      return switch (_selectedFilter) {
        1 => job.status == LiveJobStatus.acceptingWorkers ||
            job.status == LiveJobStatus.partiallyFilled ||
            job.status == LiveJobStatus.fullyFilled,
        2 => job.acceptedCount == 0 &&
            job.status != LiveJobStatus.cancelled &&
            job.status != LiveJobStatus.expired &&
            job.status != LiveJobStatus.completed,
        3 => job.status == LiveJobStatus.inProgress,
        4 => job.status == LiveJobStatus.completed,
        _ => true,
      };
    }).toList();

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top App Bar
              Row(
                children: [
                  LiveJobsCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => popOrGoToLiveJobsDashboard(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'My Posted Work',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/live-jobs/post'),
                    icon: const Icon(Icons.add, size: 15),
                    label: const Text(
                      'Post Work',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LiveJobsColors.primaryDarkGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Info Banner
              const LiveJobsInfoBanner(
                message:
                    'Post work, find workers and manage your requirements without any posting or hiring fees.',
              ),
              const SizedBox(height: 14),

              // 2x2 KPI Grid
              Row(
                children: [
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Total Posted',
                      value: '${summary.totalPosted}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Active Work',
                      value: '${summary.activeJobs}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Workers Accepted',
                      value: '${summary.workersAccepted}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Completed',
                      value: '${summary.completedJobs}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Filter Chips
              LiveJobsFilterChipRow(
                labels: _filters,
                selectedIndex: _selectedFilter,
                onSelected: (idx) => setState(() => _selectedFilter = idx),
              ),
              const SizedBox(height: 14),

              // Posted Job Cards
              if (filtered.isEmpty)
                const LiveJobsCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'No posted work matches this filter.',
                        style: TextStyle(color: LiveJobsColors.textSecondary),
                      ),
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (job) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LiveJobsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                job.jobCode,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: LiveJobsColors.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              switch (job.status) {
                                LiveJobStatus.acceptingWorkers =>
                                  LiveJobsStatusPill.green('Accepting Workers'),
                                LiveJobStatus.partiallyFilled =>
                                  LiveJobsStatusPill.softGreen(
                                      'Partially Filled'),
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
                            ],
                          ),
                          const SizedBox(height: 8),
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
                            '${job.acceptedCount} of ${job.totalVacancies} workers accepted • ${job.remainingVacancies} vacancies left • ${job.durationDays} Days • ₹${job.dailyRateInr}/day',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: LiveJobsPrimaryButton(
                                  label:
                                      'View Applicants (${job.acceptedCount})',
                                  onPressed: () => context
                                      .push('/live-jobs/applicants/${job.id}'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              LiveJobsOutlinedButton(
                                isLoading: _cancelingIds.contains(job.id),
                                label: _cancelingIds.contains(job.id)
                                    ? 'Cancelling...'
                                    : 'Cancel',
                                onPressed: _cancelingIds.contains(job.id) ||
                                        job.status == LiveJobStatus.completed ||
                                        job.status == LiveJobStatus.cancelled ||
                                        job.status == LiveJobStatus.inProgress
                                    ? null
                                    : () async {
                                        final confirmed =
                                            await showCancelJobDialog(
                                          context,
                                          job.title,
                                        );
                                        if (confirmed == true &&
                                            !_cancelingIds.contains(job.id)) {
                                          setState(
                                              () => _cancelingIds.add(job.id));
                                          try {
                                            await ref
                                                .read(liveJobsActionsProvider)
                                                .cancelJob(job.id);
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'Work cancelled. Accepted workers have been notified.'),
                                              ),
                                            );
                                          } on Exception catch (error) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                  content: Text(
                                                      'Could not cancel work: $error')),
                                            );
                                          } finally {
                                            if (mounted) {
                                              setState(() =>
                                                  _cancelingIds.remove(job.id));
                                            }
                                          }
                                        }
                                      },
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
      ),
    );
  }
}
