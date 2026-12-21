import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class MyWorkScreen extends ConsumerStatefulWidget {
  const MyWorkScreen({super.key});

  @override
  ConsumerState<MyWorkScreen> createState() => _MyWorkScreenState();
}

class _MyWorkScreenState extends ConsumerState<MyWorkScreen> {
  int _selectedFilter = 0;

  static const _filters = [
    'My Accepted',
    'Upcoming',
    'In Progress',
    'Completed',
  ];

  Future<void> _callClient(WorkerWorkItem item) async {
    final mobile = item.clientMobile?.trim();
    if (mobile == null || mobile.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Client phone number is unavailable.')),
      );
      return;
    }
    final launched = await launchUrl(Uri(scheme: 'tel', path: mobile));
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone dialer.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final workState = ref.watch(workerWorkItemsProvider);
    if (workState.isLoading) {
      return const Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (workState.hasError) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(
          child: LiveJobsErrorState(
            error: workState.error!,
            onRetry: () => ref.invalidate(workerWorkItemsProvider),
          ),
        ),
      );
    }
    final allWork = workState.requireValue;
    final isSahayak = ref.watch(liveJobsIsSahayakProvider);
    final inProgressCount = allWork
        .where((w) => w.status == WorkerAssignmentStatus.inProgress)
        .length;
    final totalEarnings = allWork.fold<int>(
      0,
      (sum, item) => sum + item.totalAmountInr,
    );

    final filtered = allWork.where((item) {
      return switch (_selectedFilter) {
        1 => item.status == WorkerAssignmentStatus.upcoming,
        2 => item.status == WorkerAssignmentStatus.inProgress,
        3 => item.status == WorkerAssignmentStatus.completed,
        _ => item.status != WorkerAssignmentStatus.completed,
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
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'My Work',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                  ),
                  if (isSahayak)
                    LiveJobsOutlinedButton(
                      label: 'Usage & Billing',
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      onPressed: () => context.push('/live-jobs/billing'),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // 3-Column KPI Row
              Row(
                children: [
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Accepted',
                      value: '${allWork.length}',
                      valueFirst: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'In Progress',
                      value: '$inProgressCount',
                      valueFirst: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Estimated',
                      value: '₹$totalEarnings',
                      valueFirst: true,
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

              // Work Cards
              if (filtered.isEmpty)
                const LiveJobsCard(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'No accepted work matches this filter.',
                        style: TextStyle(color: LiveJobsColors.textSecondary),
                      ),
                    ),
                  ),
                )
              else
                ...filtered.map((item) {
                  final isInProgress =
                      item.status == WorkerAssignmentStatus.inProgress;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LiveJobsCard(
                      borderColor: isInProgress
                          ? LiveJobsColors.primaryDarkGreen
                          : LiveJobsColors.borderLight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              isInProgress
                                  ? LiveJobsStatusPill.green(item.badgeLabel)
                                  : LiveJobsStatusPill.neutral(item.badgeLabel),
                              const Spacer(),
                              Text(
                                '₹${item.dailyRateInr}/day',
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
                            item.title,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Client: ${item.clientName} • ${item.locationLabel}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: LiveJobsColors.innerSurface,
                              borderRadius: BorderRadius.circular(
                                LiveJobsDimens.innerRadius,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Work address',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: LiveJobsColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.locationAddress,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: LiveJobsColors.textPrimary,
                                  ),
                                ),
                                if (item.clientMobile?.trim().isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 6),
                                  SelectableText(
                                    'Client phone: ${item.clientMobile}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: LiveJobsColors.primaryDarkGreen,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (isInProgress)
                            Row(
                              children: [
                                Expanded(
                                  child: LiveJobsOutlinedButton(
                                    label: 'Navigate',
                                    onPressed: () =>
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Navigation is not available for Live Work yet.',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: LiveJobsPrimaryButton(
                                    label: 'Mark Completed',
                                    onPressed: () async {
                                      try {
                                        await ref
                                            .read(liveJobsActionsProvider)
                                            .completeWork(item.id, item.jobId);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Work marked completed.'),
                                          ),
                                        );
                                      } on Exception catch (error) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                'Could not complete work: $error'),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: LiveJobsOutlinedButton(
                                    label: 'Contact Client',
                                    onPressed: () => _callClient(item),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: LiveJobsOutlinedButton(
                                    label: 'View Earnings',
                                    onPressed: () =>
                                        context.push('/live-jobs/earnings'),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
