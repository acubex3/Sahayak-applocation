import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class LiveJobsEarningsScreen extends ConsumerWidget {
  const LiveJobsEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earningsState = ref.watch(workerEarningsProvider);
    if (earningsState.isLoading) {
      return const Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (earningsState.hasError) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(
          child: LiveJobsErrorState(
            error: earningsState.error!,
            onRetry: () => ref.invalidate(workerEarningsProvider),
          ),
        ),
      );
    }
    final earnings = earningsState.requireValue;
    final workItems = earnings.workItems;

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
                      'Earnings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LiveJobsFilterChipRow(
                labels: const ['My Work', 'Earnings'],
                selectedIndex: 1,
                onSelected: (idx) {
                  if (idx == 0) context.go('/live-jobs/my-work');
                },
              ),
              const SizedBox(height: 14),

              // Direct Payment Info Banner
              const LiveJobsInfoBanner(
                icon: Icons.info_outline_rounded,
                message:
                    'Your work payment is arranged directly with the client.',
              ),
              const SizedBox(height: 14),

              // Dark Green Hero Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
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
                          const Text(
                            'Total Estimated Earnings',
                            style:
                                TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${earnings.totalEstimatedInr}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Avg Daily Pay',
                          style:
                              TextStyle(fontSize: 11.5, color: Colors.white70),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${earnings.averageDailyRateInr}/day',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Completed vs Upcoming Row
              Row(
                children: [
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Completed estimate',
                      value: '₹${earnings.completedEstimatedInr}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Not completed',
                      value: '₹${earnings.upcomingEstimatedInr}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              const Text(
                'Work Payment Log',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: LiveJobsColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),

              if (workItems.isEmpty)
                const LiveJobsCard(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'No accepted work is available for earnings yet.',
                        style: TextStyle(color: LiveJobsColors.textSecondary),
                      ),
                    ),
                  ),
                )
              else
                ...workItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LiveJobsCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title.replaceAll(' Required', ''),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: LiveJobsColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${item.clientName} • ${item.totalDays} ${item.totalDays == 1 ? 'day' : 'days'} × ₹${item.dailyRateInr}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: LiveJobsColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₹${item.totalAmountInr}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: LiveJobsColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              LiveJobsStatusPill.neutral('Not tracked'),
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
