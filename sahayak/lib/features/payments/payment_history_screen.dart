import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/providers.dart';
import '../../data/models.dart';

class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() =>
      _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !ref.read(sessionProvider).isGuest) {
        ref
            .read(paymentHistoryProvider.notifier)
            .refresh()
            .then((_) {}, onError: (_) {});
      }
    });
  }

  (Color bg, Color fg, String label) _statusStyle(
    PaymentStatus s,
  ) => switch (s) {
    PaymentStatus.paid => (AppColors.successBg, AppColors.success, 'Paid'),
    PaymentStatus.pending ||
    PaymentStatus.created => (AppColors.infoBg, AppColors.info, 'Pending'),
    PaymentStatus.failed => (AppColors.errorBg, AppColors.error, 'Failed'),
    PaymentStatus.cancelled => (AppColors.chip, AppColors.muted, 'Cancelled'),
    PaymentStatus.refunded => (AppColors.infoBg, AppColors.info, 'Refunded'),
    PaymentStatus.refundPending => (
      AppColors.infoBg,
      AppColors.info,
      'Refund pending',
    ),
    PaymentStatus.refundFailed => (
      AppColors.errorBg,
      AppColors.error,
      'Refund failed',
    ),
  };

  String _purposeLabel(PaymentPurpose p) => switch (p) {
    PaymentPurpose.booking => 'Service Booking Payment',
    PaymentPurpose.bookingPlatformFee => 'Booking Platform Charge',
    PaymentPurpose.subscription => 'Sahayak Subscription',
    PaymentPurpose.commissionSettlement => 'Platform Commission Settlement',
    PaymentPurpose.liveWorkPostSubscription => 'Live Work Posting Subscription',
    PaymentPurpose.liveWorkAcceptSubscription =>
      'Live Work Acceptance Subscription',
  };

  bool _isSubscriptionPurpose(PaymentPurpose purpose) => switch (purpose) {
    PaymentPurpose.subscription ||
    PaymentPurpose.liveWorkPostSubscription ||
    PaymentPurpose.liveWorkAcceptSubscription => true,
    PaymentPurpose.booking ||
    PaymentPurpose.bookingPlatformFee ||
    PaymentPurpose.commissionSettlement => false,
  };

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(paymentHistoryProvider);
    final subscriptions = history
        .where((tx) => _isSubscriptionPurpose(tx.purpose))
        .toList();
    final paymentTransactions = history
        .where((tx) => !_isSubscriptionPurpose(tx.purpose))
        .toList();
    final isPartner = ref.watch(sessionProvider).role == UserRole.partner;
    final jobs =
        (isPartner
                ? ref.watch(partnerBookingsProvider)
                : ref.watch(bookingStoreProvider))
            .where(
              (b) =>
                  b.status == BookingStatus.completed && b.completion != null,
            )
            .toList()
          ..sort(
            (a, b) => (b.completedAt ?? b.createdAt).compareTo(
              a.completedAt ?? a.createdAt,
            ),
          );
    final totalJobAmount = jobs.fold<int>(0, (a, b) => a + b.finalAmount);

    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Payment History',
            subtitle: 'Subscriptions and job payments, shown separately',
          ),
          const SizedBox(height: 12),
          SegmentTabs(
            labels: [
              isPartner ? 'Earnings & payments' : 'Service payments',
              'Subscriptions',
            ],
            index: _selectedTab,
            onChanged: (index) => setState(() => _selectedTab = index),
          ),
          const SizedBox(height: 12),
          if (_selectedTab == 0) ...[
            SoftCard(
              color: AppColors.panel,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPartner ? 'Total received' : 'Total paid',
                          style: AppText.caption,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rupees(totalJobAmount),
                          style: AppText.mono(
                            size: 22,
                            color: AppColors.primary,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${jobs.length} job${jobs.length == 1 ? '' : 's'}',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                isPartner
                    ? 'Completed job amounts show what you received directly from clients.'
                    : 'Service job amounts show what you paid directly to each Sahayak.',
                style: AppText.caption,
              ),
            ),
            const SizedBox(height: 6),
            if (jobs.isEmpty && paymentTransactions.isEmpty)
              const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No payments yet',
                message: 'Completed jobs and their bill breakdown appear here.',
              ),
            for (final b in jobs)
              _JobPaymentCard(booking: b, isPartner: isPartner),
            for (final tx in paymentTransactions)
              _TransactionCard(
                tx: tx,
                statusStyle: _statusStyle(tx.status),
                purposeLabel: _purposeLabel(tx.purpose),
              ),
          ] else ...[
            if (subscriptions.isEmpty)
              const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No subscriptions yet',
                message: 'Your subscription transactions will appear here.',
              ),
            for (final tx in subscriptions)
              _TransactionCard(
                tx: tx,
                statusStyle: _statusStyle(tx.status),
                purposeLabel: _purposeLabel(tx.purpose),
              ),
          ],
        ],
      ),
    );
  }
}

class _JobPaymentCard extends StatelessWidget {
  const _JobPaymentCard({required this.booking, required this.isPartner});
  final Booking booking;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final c = b.completion!;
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
                    b.service,
                    style: AppText.title.copyWith(fontSize: 13.5),
                  ),
                ),
                const Tag(
                  'Paid',
                  bg: AppColors.successBg,
                  fg: AppColors.success,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${b.reference} � ${isPartner ? b.customerName : b.sahayakName}',
              style: AppText.caption,
            ),
            Text(
              formatWhen(b.completedAt ?? b.createdAt),
              style: AppText.caption,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1, color: AppColors.border),
            ),
            _row('Service charge', rupees(c.serviceAmount)),
            for (final m in c.materials)
              _row('Material: ${m.name}', rupees(m.amount)),
            if (c.materials.length > 1)
              _row('Materials total', rupees(c.materialsTotal)),
            if (c.additionalCharges > 0)
              _row('Additional charges', rupees(c.additionalCharges)),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Divider(height: 1, color: AppColors.border),
            ),
            _row(
              isPartner ? 'Total received' : 'Total paid',
              rupees(b.finalAmount),
              bold: true,
            ),
            const Text('Paid directly to the Sahayak', style: AppText.caption),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String val, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: bold
                ? AppText.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  )
                : AppText.caption,
          ),
        ),
        Text(
          val,
          style: AppText.mono(
            size: 11.5,
            weight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

class _TransactionCard extends ConsumerWidget {
  const _TransactionCard({
    required this.tx,
    required this.statusStyle,
    required this.purposeLabel,
  });

  final PaymentRecord tx;
  final (Color bg, Color fg, String label) statusStyle;
  final String purposeLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            if (tx.failureReason != null &&
                tx.status != PaymentStatus.paid &&
                tx.status != PaymentStatus.cancelled) ...[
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
            if (tx.status == PaymentStatus.created) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Cancel pending payment?'),
                        content: const Text(
                          'This abandons the current payment order so you can choose another plan.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Keep payment'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Cancel payment'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
                    try {
                      await ref
                          .read(apiClientProvider)
                          .post(ApiEndpoints.paymentOrderCancel(tx.id));
                      await ref.read(paymentHistoryProvider.notifier).refresh();
                      if (context.mounted) {
                        showToast(context, 'Payment order cancelled.');
                      }
                    } on AppException catch (error) {
                      if (context.mounted) showToast(context, error.message);
                    }
                  },
                  child: const Text('Cancel payment'),
                ),
              ),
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
