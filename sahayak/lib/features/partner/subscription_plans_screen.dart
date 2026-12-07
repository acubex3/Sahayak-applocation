import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../payments/razorpay_checkout_sheet.dart';

class SubscriptionPlansScreen extends ConsumerStatefulWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  ConsumerState<SubscriptionPlansScreen> createState() =>
      _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState
    extends ConsumerState<SubscriptionPlansScreen> {
  String? _processingPlanId;

  Future<void> _subscribe(SubscriptionPlan plan) async {
    if (_processingPlanId != null) return;
    setState(() => _processingPlanId = plan.id);

    final profile = ref.read(sahayakProfileProvider).valueOrNull;
    if (profile == null) {
      setState(() => _processingPlanId = null);
      showToast(context, 'Your profile is still loading.');
      return;
    }
    final record = await showRazorpayCheckout(
      context,
      ref,
      purpose: PaymentPurpose.subscription,
      title: '${plan.name} (${plan.durationLabel})',
      amountInr: plan.priceInr,
      userName: profile.fullName,
      userEmail: profile.email,
      userPhone: profile.mobile,
      referenceLabel: plan.code,
    );

    if (!mounted) return;
    setState(() => _processingPlanId = null);

    if (record == null) return;
    if (record.status == PaymentStatus.paid && record.paymentId != null) {
      // Activated ONLY after backend verification succeeded in verifyAndRecord.
      ref
          .read(activeSubscriptionProvider.notifier)
          .activateVerified(plan: plan, verifiedPaymentId: record.paymentId!);
      await showSuccessDialog(
        context,
        title: 'Subscription Activated',
        message:
            '${plan.name} is now active. Transaction ${record.paymentId} verified by backend.',
      );
    } else if (record.status == PaymentStatus.failed) {
      showToast(
        context,
        record.failureReason ?? 'Payment failed. Subscription was not activated.',
      );
    } else {
      showToast(context, 'Payment cancelled.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(subscriptionPlansProvider);
    final current = ref.watch(activeSubscriptionProvider);

    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Subscription Plans',
            subtitle: 'Grow your earnings on SAHAYAK',
          ),
          const SizedBox(height: 12),
          if (current != null) ...[
            SoftCard(
              gradient: AppColors.bannerGradient,
              borderColor: null,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Current Plan: ${current.plan.name}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Tag(
                        current.isActive ? 'Active' : 'Expired',
                        bg: current.isActive
                            ? AppColors.accent
                            : AppColors.errorBg,
                        fg: current.isActive
                            ? AppColors.primaryDark
                            : AppColors.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (current.expiresAt != null)
                    Text(
                      'Expires on ${formatWhen(current.expiresAt!)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFDDEFD8),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          current.autoRenew
                              ? 'Auto-renewal is enabled'
                              : 'Auto-renewal is off',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: current.autoRenew,
                        activeThumbColor: AppColors.accent,
                        onChanged: (_) => ref
                            .read(activeSubscriptionProvider.notifier)
                            .toggleAutoRenew(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          const Text(
            'Plans are verified securely on the backend before activation.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          for (final plan in plans)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PlanCard(
                plan: plan,
                isCurrent:
                    current != null &&
                    current.isActive &&
                    current.plan.id == plan.id,
                busy: _processingPlanId == plan.id,
                onSelect: () => _subscribe(plan),
              ),
            ),
          Center(
            child: TextButton(
              onPressed: () => context.push('/legal'),
              child: const Text(
                'Read Commission & Subscription Policy',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.isCurrent,
    required this.busy,
    required this.onSelect,
  });

  final SubscriptionPlan plan;
  final bool isCurrent;
  final bool busy;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      borderColor: plan.isPopular
          ? AppColors.accent
          : (isCurrent ? AppColors.primary : AppColors.border),
      color: plan.isPopular ? const Color(0xFFFFFCF3) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.name, style: AppText.h2),
                    Text(plan.tagline, style: AppText.caption),
                  ],
                ),
              ),
              if (plan.isPopular)
                const Tag(
                  'POPULAR',
                  bg: AppColors.accent,
                  fg: AppColors.primaryDark,
                )
              else if (isCurrent)
                const Tag(
                  'CURRENT',
                  bg: AppColors.successBg,
                  fg: AppColors.success,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                rupees(plan.priceInr),
                style: AppText.mono(
                  size: 24,
                  color: AppColors.primary,
                  weight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Text('/ ${plan.durationLabel}', style: AppText.caption),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.border),
          ),
          for (final b in plan.benefits)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 15,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(b, style: AppText.body)),
                ],
              ),
            ),
          if (plan.limitations.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final l in plan.limitations)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(l, style: AppText.caption)),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 12),
          AppButton(
            label: busy
                ? 'Processing...'
                : isCurrent
                ? 'Renew ${plan.name}'
                : 'Choose ${plan.name}',
            variant: plan.isPopular
                ? AppButtonVariant.primary
                : AppButtonVariant.outline,
            onPressed: busy ? null : onSelect,
          ),
        ],
      ),
    );
  }
}
