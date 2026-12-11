import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../data/app_data_providers.dart';
import '../../data/free_quota.dart';
import '../../data/models.dart';
import '../payments/razorpay_checkout_sheet.dart';
import 'partner_widgets.dart';

/// Earnings computed from completed bookings. The 10% app fee comes from the
/// design; confirm the real commission rule with the backend.
class PartnerEarningsScreen extends ConsumerStatefulWidget {
  const PartnerEarningsScreen({super.key});

  @override
  ConsumerState<PartnerEarningsScreen> createState() =>
      _PartnerEarningsScreenState();
}

class _PartnerEarningsScreenState extends ConsumerState<PartnerEarningsScreen> {
  static const _labels = ['Today', 'This Week', 'This Month'];
  static const _titles = [
    "Today's Direct Earnings",
    'Last 7 Days Earnings',
    'Last 30 Days Earnings',
  ];
  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  int _tab = 0;

  double get _feeRate {
    final sub = ref.watch(activeSubscriptionProvider);
    if (sub != null && sub.isActive && sub.plan.commissionRateOverride != null) {
      return sub.plan.commissionRateOverride!;
    }
    return 0.10;
  }


  @override
  Widget build(BuildContext context) {
    final all = ref.watch(partnerBookingsProvider);
    final now = DateTime.now();
    final done =
        all
            .where(
              (b) =>
                  b.status == BookingStatus.completed && b.completedAt != null,
            )
            .toList()
          ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

    bool inPeriod(Booking b) {
      final t = b.completedAt!;
      return switch (_tab) {
        0 => sameDay(t, now),
        1 => now.difference(t).inDays < 7,
        _ => now.difference(t).inDays < 30,
      };
    }

    final period = done.where(inPeriod).toList();
    final earnings = period.fold<int>(0, (a, b) => a + b.finalAmount);
    final quota = FreeQuota.of(all);
    final commission = period.fold<int>(0, (a, b) => a + quota.fee(b, _feeRate));

    // Last 7 days, oldest -> today.
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day - (6 - i)),
    );
    final totals = [
      for (final d in days)
        done
            .where((b) => sameDay(b.completedAt!, d))
            .fold<int>(0, (a, b) => a + b.finalAmount),
    ];
    final maxTotal = totals.fold<int>(0, (a, b) => a > b ? a : b);
    final weekTotal = totals.fold<int>(0, (a, b) => a + b);

    return ScrollPage(
      children: [
        const Text('Earnings', style: AppText.h1),
        const SizedBox(height: 2),
        const Text(
          'Track direct customer payments and app commission due',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        SegmentTabs(
          labels: _labels,
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 14),
        SoftCard(
          gradient: AppColors.bannerGradient,
          borderColor: null,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _titles[_tab],
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            rupees(earnings),
                            style: AppText.mono(
                              size: 28,
                              color: Colors.white,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (commission > 0)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Commission Due',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rupees(commission),
                          style: AppText.mono(
                            size: 18,
                            color: AppColors.accent,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      commission > 0
                          ? '${(_feeRate * 100).round()}% app fee · Net earnings ${rupees(earnings - commission)}'
                          : quota.exhausted
                              ? 'No commission due for this period'
                              : 'Free clients: ${quota.used} of $freeClientLimit used · no commission',
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFFDDEFD8),
                      ),
                    ),
                  ),
                  if (commission > 0) ...[
                    const SizedBox(width: 10),
                    AppButton(
                      label: 'Pay Commission',
                      icon: Icons.payments_outlined,
                      variant: AppButtonVariant.amber,
                      expand: false,
                      height: 40,
                      fontSize: 12,
                      onPressed: () async {
                        final profile = ref.read(sahayakProfileProvider).valueOrNull;
                        if (profile == null) {
                          showToast(context, 'Your profile is still loading.');
                          return;
                        }
                        final rec = await showRazorpayCheckout(
                          context,
                          ref,
                          purpose: PaymentPurpose.commissionSettlement,
                          title: 'Platform Commission Settlement',
                          amountInr: commission,
                          userName: profile.fullName,
                          userEmail: profile.email,
                          userPhone: profile.mobile,
                        );
                        if (rec != null && rec.status == PaymentStatus.paid && context.mounted) {
                          await showSuccessDialog(
                            context,
                            title: 'Commission Settled',
                            message: 'Paid ${rupees(commission)}. Transaction ID: ${rec.paymentId ?? rec.orderId}.',
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        SectionHeader(
          'Weekly Breakdown',
          trailing: Text(
            rupees(weekTotal),
            style: AppText.mono(size: 12, color: AppColors.muted),
          ),
        ),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: maxTotal == 0
                                    ? 0.04
                                    : (totals[i] / maxTotal).clamp(0.04, 1.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: i == 6
                                        ? AppColors.accent
                                        : (totals[i] == maxTotal &&
                                              maxTotal > 0)
                                        ? AppColors.primary
                                        : AppColors.chip,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _letters[days[i].weekday - 1],
                            style: AppText.caption.copyWith(
                              fontWeight: i == 6
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SectionHeader('Jobs & Commission', action: 'Payment History', onAction: () => context.push('/payments')),
        if (done.isEmpty)
          const EmptyState(
            icon: Icons.payments_outlined,
            title: 'No completed jobs yet',
            message: 'Completed jobs and their amounts appear here.',
          ),
        for (final b in done.take(8))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SoftCard(
              radius: AppRadius.md,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.chip,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bolt,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.service,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title,
                        ),
                        Text(
                          '${formatWhen(b.completedAt!)} · Direct',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '+${rupees(b.finalAmount)}',
                        style: AppText.mono(size: 13.5),
                      ),
                      Text(
                        quota.isFree(b) ? 'Free client' : '${rupees(quota.fee(b, _feeRate))} fee',
                        style: AppText.caption.copyWith(fontSize: 9.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
