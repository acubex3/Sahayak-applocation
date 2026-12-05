import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';

class PaymentHistoryScreen extends ConsumerWidget {
  const PaymentHistoryScreen({super.key});

  (Color bg, Color fg, String label) _statusStyle(PaymentStatus s) =>
      switch (s) {
        PaymentStatus.paid => (AppColors.successBg, AppColors.success, 'Paid'),
        PaymentStatus.pending ||
        PaymentStatus.created => (AppColors.infoBg, AppColors.info, 'Pending'),
        PaymentStatus.failed => (AppColors.errorBg, AppColors.error, 'Failed'),
        PaymentStatus.cancelled => (
          AppColors.chip,
          AppColors.muted,
          'Cancelled',
        ),
        PaymentStatus.refunded => (
          AppColors.infoBg,
          AppColors.info,
          'Refunded',
        ),
      };

  String _purposeLabel(PaymentPurpose p) => switch (p) {
    PaymentPurpose.booking => 'Service Booking Payment',
    PaymentPurpose.subscription => 'Sahayak Subscription',
    PaymentPurpose.commissionSettlement => 'Platform Commission Settlement',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(paymentHistoryProvider);

    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Payment History',
            subtitle: 'Transactions, commissions & subscriptions',
          ),
          const SizedBox(height: 12),
          SoftCard(
            color: AppColors.panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Payment & Commission Model', style: AppText.title),
                const SizedBox(height: 4),
                const Text(
                  'SAHAYAK distinguishes customer payments, platform commission (10% default, reduced on Pro/Elite plans), Sahayak net earnings, subscription charges, and refunds.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => context.push('/legal'),
                  child: const Text(
                    'View Payment & Commission Policy',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No transactions yet',
              message: 'Your booking, subscription, and commission payments appear here.',
            )
          else
            for (final tx in history) _TransactionCard(
              tx: tx,
              statusStyle: _statusStyle(tx.status),
              purposeLabel: _purposeLabel(tx.purpose),
            ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.tx,
    required this.statusStyle,
    required this.purposeLabel,
  });

  final PaymentRecord tx;
  final (Color bg, Color fg, String label) statusStyle;
  final String purposeLabel;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = statusStyle;
    final c = tx.commission;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tx.title,
                    style: AppText.title.copyWith(fontSize: 13.5),
                  ),
                ),
                Tag(label, bg: bg, fg: fg),
              ],
            ),
            const SizedBox(height: 4),
            Text(purposeLabel, style: AppText.caption),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  rupees(tx.amountInr),
                  style: AppText.mono(
                    size: 16,
                    color: AppColors.primary,
                    weight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(formatWhen(tx.createdAt), style: AppText.caption),
              ],
            ),
            if (tx.paymentId != null) ...[
              const SizedBox(height: 4),
              Text('Txn ID: ${tx.paymentId}', style: AppText.caption),
            ],
            Text('Order ID: ${tx.orderId}', style: AppText.caption),
            if (tx.failureReason != null && tx.status != PaymentStatus.paid) ...[
              const SizedBox(height: 6),
              Text(
                tx.failureReason!,
                style: const TextStyle(fontSize: 11, color: AppColors.error),
              ),
            ],
            if (c != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: AppColors.border),
              ),
              _splitRow('Customer Payment', rupees(c.customerPaidInr)),
              _splitRow(
                'SAHAYAK Commission (${(c.platformCommissionRate * 100).round()}%)',
                rupees(c.platformCommissionInr),
              ),
              _splitRow('Sahayak Net Earnings', rupees(c.sahayakEarningsInr)),
              if (c.refundAmountInr > 0)
                _splitRow('Refunded', rupees(c.refundAmountInr)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _splitRow(String label, String val) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppText.caption)),
        Text(val, style: AppText.mono(size: 11.5)),
      ],
    ),
  );
}
