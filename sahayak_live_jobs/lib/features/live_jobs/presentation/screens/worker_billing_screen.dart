import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class WorkerBillingScreen extends ConsumerWidget {
  const WorkerBillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billingState = ref.watch(workerBillingProvider);
    if (billingState.isLoading) {
      return const Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (billingState.hasError) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(
          child: LiveJobsErrorState(
            error: billingState.error!,
            onRetry: () => ref.invalidate(workerBillingProvider),
          ),
        ),
      );
    }
    final billing = billingState.requireValue;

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
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My SAHAYAK Usage',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: LiveJobsColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Sahayaka-only platform billing',
                        style: TextStyle(
                          fontSize: 12,
                          color: LiveJobsColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Separate Financial Transactions Notice
              const LiveJobsInfoBanner(
                title: 'Separate Financial Transactions',
                message:
                    'Client payments are arranged directly and are not tracked here. No platform charges or invoices are generated until an admin billing policy and payment flow are configured.',
              ),
              const SizedBox(height: 14),

              // Outstanding Balance Card
              LiveJobsCard(
                borderColor: LiveJobsColors.primaryDarkGreen,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Outstanding Balance',
                            style: TextStyle(
                              fontSize: 12,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${billing.outstandingBalanceInr}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            billing.outstandingBalanceInr == 0
                                ? billing.billingConfigured
                                    ? 'No outstanding charges'
                                    : 'Billing is not configured'
                                : billing.dueDateLabel ?? 'Payment due',
                            style: const TextStyle(
                              fontSize: 12,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    LiveJobsPrimaryButton(
                      label: billing.outstandingBalanceInr > 0
                          ? 'Payment unavailable'
                          : billing.billingConfigured
                              ? 'No charges'
                              : 'Not configured',
                      onPressed: null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2x2 Stats Grid
              Row(
                children: [
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Work Completed',
                      value: '${billing.jobsCompleted}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Free Allowance Used',
                      value: billing.freeAllowanceTotal == null
                          ? 'Not configured'
                          : '${billing.freeAllowanceUsed} / ${billing.freeAllowanceTotal}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Total Charges',
                      value: '₹${billing.totalChargesInr}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LiveJobsMetricTile(
                      label: 'Amount Paid',
                      value: '₹${billing.amountPaidInr}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              const Text(
                'Billing & Invoice History',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: LiveJobsColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),

              if (billing.invoices.isEmpty)
                const LiveJobsCard(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: Text(
                        'No invoices are available.',
                        style: TextStyle(color: LiveJobsColors.textSecondary),
                      ),
                    ),
                  ),
                )
              else
                ...billing.invoices.map(
                  (inv) => Padding(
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
                                  inv.invoiceId,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: LiveJobsColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  inv.periodAndMeta,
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
                                '₹${inv.amountInr}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: LiveJobsColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              inv.status == InvoiceStatus.due
                                  ? LiveJobsStatusPill.due('Due')
                                  : LiveJobsStatusPill.green('Paid'),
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
