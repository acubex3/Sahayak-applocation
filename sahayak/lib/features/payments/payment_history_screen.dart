
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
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
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !ref.read(sessionProvider).isGuest) {
        ref.read(paymentHistoryProvider.notifier).refresh().then(
              (_) {},
              onError: (_) {},
            );
      }
    });
  }

  (Color bg, Color fg, String label) _statusStyle(PaymentStatus s) =>
      switch (s) {
        PaymentStatus.paid => (
            AppColors.successBg,
            AppColors.success,
            'Paid',
          ),
        PaymentStatus.pending || PaymentStatus.created => (
            AppColors.infoBg,
            AppColors.info,
            'Pending',
          ),
        PaymentStatus.failed => (
            AppColors.errorBg,
            AppColors.error,
            'Failed',
          ),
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
        PaymentPurpose.commissionSettlement =>
          'Platform Commission Settlement',
        PaymentPurpose.liveWorkPostSubscription =>
          'Live Work Posting Subscription',
        PaymentPurpose.liveWorkAcceptSubscription =>
          'Live Work Acceptance Subscription',
      };

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(paymentHistoryProvider);
    final isPartner = ref.watch(sessionProvider).role == UserRole.partner;

    final jobs = (isPartner
            ? ref.watch(partnerBookingsProvider)
            : ref.watch(bookingStoreProvider))
        .where(
          (b) => b.status == BookingStatus.completed && b.completion != null,
        )
        .toList()
      ..sort(
        (a, b) => (b.completedAt ?? b.createdAt)
            .compareTo(a.completedAt ?? a.createdAt),
      );

    final totalPaid = jobs.fold<int>(0, (a, b) => a + b.finalAmount);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Payment History',
            subtitle: 'Your payments and transaction details',
          ),

          const SizedBox(height: 16),

          // Payment summary
          _PaymentSummaryCard(
            total: totalPaid,
            count: jobs.length,
            isPartner: isPartner,
          ),

          const SizedBox(height: 24),

          // Service payments
          _SectionHeading(
            title: 'Service Payments',
            subtitle: 'Completed job payments',
            count: jobs.length,
          ),

          const SizedBox(height: 12),

          if (jobs.isEmpty)
            const _CompactEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No service payments yet',
              message: 'Your completed service payments will appear here.',
            )
          else
            for (final b in jobs)
              _JobPaymentCard(
                booking: b,
                isPartner: isPartner,
              ),

          const SizedBox(height: 22),

          // Online transactions
          _SectionHeading(
            title: 'Transactions',
            subtitle: 'Online payments and subscriptions',
            count: history.length,
          ),

          const SizedBox(height: 12),

          if (history.isEmpty)
            const _CompactEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No transactions yet',
              message: 'Your online payment records will appear here.',
            )
          else
            for (final tx in history)
              _TransactionCard(
                tx: tx,
                statusStyle: _statusStyle(tx.status),
                purposeLabel: _purposeLabel(tx.purpose),
              ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// PAYMENT SUMMARY
// ------------------------------------------------------------

class _PaymentSummaryCard extends StatelessWidget {
  const _PaymentSummaryCard({
    required this.total,
    required this.count,
    required this.isPartner,
  });

  final int total;
  final int count;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Text(
                isPartner ? 'Payment Overview' : 'Payment Overview',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.receipt_long_outlined,
                color: Colors.white70,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            isPartner ? 'Total received' : 'Total paid',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            rupees(total),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white70,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                '$count completed ${count == 1 ? 'job' : 'jobs'}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// SECTION HEADING
// ------------------------------------------------------------

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.count,
  });

  final String title;
  final String subtitle;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: AppColors.chip,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// EMPTY STATE
// ------------------------------------------------------------

class _CompactEmptyState extends StatelessWidget {
  const _CompactEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 25,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 32,
            color: AppColors.muted,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// SERVICE PAYMENT CARD
// ------------------------------------------------------------

class _JobPaymentCard extends StatelessWidget {
  const _JobPaymentCard({
    required this.booking,
    required this.isPartner,
  });

  final Booking booking;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final c = b.completion!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.handyman_outlined,
                    color: AppColors.success,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.service,
                        style: AppText.title.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        b.reference,
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                const Tag(
                  'Paid',
                  bg: AppColors.successBg,
                  fg: AppColors.success,
                ),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 15,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    isPartner ? b.customerName : b.sahayakName,
                    style: AppText.caption,
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    formatWhen(b.completedAt ?? b.createdAt),
                    style: AppText.caption,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(
                height: 1,
                color: AppColors.border,
              ),
            ),

            const Text(
              'BILL BREAKDOWN',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.muted,
              ),
            ),

            const SizedBox(height: 11),

            _billRow('Service charge', rupees(c.serviceAmount)),

            for (final m in c.materials)
              _billRow(
                'Material: ${m.name}',
                rupees(m.amount),
              ),

            if (c.materials.length > 1)
              _billRow(
                'Materials total',
                rupees(c.materialsTotal),
              ),

            if (c.additionalCharges > 0)
              _billRow(
                'Additional charges',
                rupees(c.additionalCharges),
              ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(
                height: 1,
                color: AppColors.border,
              ),
            ),

            Row(
              children: [
                Expanded(
                  child: Text(
                    isPartner ? 'Total received' : 'Total paid',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
                Text(
                  rupees(b.finalAmount),
                  style: AppText.mono(
                    size: 17,
                    color: AppColors.primary,
                    weight: FontWeight.w800,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 11),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 15,
                    color: AppColors.success,
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Paid directly to the Sahayak',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.success,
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

  Widget _billRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ),
          Text(
            value,
            style: AppText.mono(
              size: 12,
              weight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// ONLINE TRANSACTION CARD
// ------------------------------------------------------------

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
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 19,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    tx.title,
                    style: AppText.title.copyWith(fontSize: 14),
                  ),
                ),
                Tag(label, bg: bg, fg: fg),
              ],
            ),

            const SizedBox(height: 7),

            Padding(
              padding: const EdgeInsets.only(left: 49),
              child: Text(
                purposeLabel,
                style: AppText.caption,
              ),
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9F7),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Amount',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rupees(tx.amountInr),
                          style: AppText.mono(
                            size: 19,
                            color: AppColors.primary,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Date',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          formatWhen(tx.createdAt),
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 13),

            _detailRow('Order ID', tx.orderId),

            if (tx.paymentId != null)
              _detailRow('Transaction ID', tx.paymentId!),

            if (tx.failureReason != null &&
                tx.status != PaymentStatus.paid) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        tx.failureReason!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (c != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 13),
                child: Divider(
                  height: 1,
                  color: AppColors.border,
                ),
              ),

              const Text(
                'PAYMENT BREAKDOWN',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.muted,
                ),
              ),

              const SizedBox(height: 11),

              _splitRow(
                'Customer payment',
                rupees(c.customerPaidInr),
              ),

              _splitRow(
                'SAHAYAK Commission '
                '(${(c.platformCommissionRate * 100).round()}%)',
                rupees(c.platformCommissionInr),
              ),

              _splitRow(
                'Sahayak net earnings',
                rupees(c.sahayakEarningsInr),
              ),

              if (c.refundAmountInr > 0)
                _splitRow(
                  'Refunded',
                  rupees(c.refundAmountInr),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _splitRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ),
          Text(
            value,
            style: AppText.mono(size: 12),
          ),
        ],
      ),
    );
  }
}
