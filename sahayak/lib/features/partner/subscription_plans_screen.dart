import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../payments/razorpay_checkout_sheet.dart';

class _AccessGrant {
  const _AccessGrant(
    this.expiresAt,
    this.revokedAt,
    this.reason,
    this.usageLimit,
    this.usageCount,
  );
  factory _AccessGrant.fromJson(Map<String, dynamic> json) => _AccessGrant(
    DateTime.parse(json['expiresAt'] as String).toLocal(),
    json['revokedAt'] == null
        ? null
        : DateTime.parse(json['revokedAt'] as String),
    json['reason'] as String?,
    json['usageLimit'] as int?,
    (json['usageCount'] as int?) ?? 0,
  );
  final DateTime expiresAt;
  final DateTime? revokedAt;
  final String? reason;
  final int? usageLimit;
  final int usageCount;

  int get remainingUsage => usageLimit == null
      ? 0
      : (usageLimit! - usageCount).clamp(0, usageLimit!).toInt();
}

final _accessProvider = FutureProvider.autoDispose<List<_AccessGrant>>((
  ref,
) async {
  ref.watch(sessionProvider.select((session) => session.id));
  final response = await ref
      .read(apiClientProvider)
      .get(ApiEndpoints.partnerAccess);
  return [
    for (final item in response['data'] as List)
      _AccessGrant.fromJson(item as Map<String, dynamic>),
  ];
});

class _PublishedPlan {
  const _PublishedPlan(this.type, this.price);
  factory _PublishedPlan.fromJson(Map<String, dynamic> json) =>
      _PublishedPlan(json['type'] as String, json['price'] as int);
  final String type;
  final int price;

  String get label => switch (type) {
    'WEEKLY' => 'Weekly',
    'MONTHLY' => 'Monthly',
    'SINGLE' => 'Single booking',
    _ => type,
  };
}

final _plansProvider = FutureProvider.autoDispose<List<_PublishedPlan>>((
  ref,
) async {
  ref.watch(sessionProvider.select((session) => session.id));
  final response = await ref
      .read(apiClientProvider)
      .get('/partner/subscription-plans');
  return [
    for (final item in response['data'] as List)
      _PublishedPlan.fromJson(item as Map<String, dynamic>),
  ];
});

class _PlanCard extends StatelessWidget {
  const _PlanCard(
    this.plan, {
    required this.isCurrent,
    required this.onPurchase,
  });
  final _PublishedPlan plan;
  final bool isCurrent;
  final VoidCallback onPurchase;

  IconData get _icon => switch (plan.type) {
    'WEEKLY' => Icons.date_range_outlined,
    'MONTHLY' => Icons.calendar_month_outlined,
    _ => Icons.bolt_outlined,
  };

  String get _hint => switch (plan.type) {
    'WEEKLY' => 'Valid for 7 days',
    'MONTHLY' => 'Valid for 30 days',
    'SINGLE' => 'One booking credit',
    _ => '',
  };

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: isCurrent ? AppColors.successBg : Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(
        color: isCurrent ? AppColors.primary : AppColors.border,
        width: isCurrent ? 1.5 : 1,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isCurrent ? Colors.white : AppColors.chip,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(_icon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                plan.label,
                style: AppText.title.copyWith(fontSize: 16),
              ),
            ),
            if (isCurrent)
              const Tag(
                'Current Plan',
                bg: Colors.white,
                fg: AppColors.primary,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '₹${plan.price}',
          style: AppText.mono(size: 30, color: AppColors.text),
        ),
        const SizedBox(height: 2),
        Text(_hint, style: AppText.body.copyWith(color: AppColors.muted)),
        const SizedBox(height: 14),
        const Divider(height: 1, color: AppColors.border),
        const SizedBox(height: 12),
        AppButton(
          label: isCurrent ? 'Renew plan' : 'Purchase plan',
          icon: Icons.lock_outline,
          height: 44,
          onPressed: onPurchase,
        ),
      ],
    ),
  );
}

class SubscriptionPlansScreen extends ConsumerWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accessGrants = ref.watch(_accessProvider).valueOrNull ?? const [];
    final now = DateTime.now();
    final unexpiredGrants = accessGrants
        .where((g) => g.revokedAt == null && g.expiresAt.isAfter(now))
        .toList();
    final activeGrants = unexpiredGrants
        .where((g) => g.usageLimit == null || g.usageCount < g.usageLimit!)
        .toList();
    final trialGrants = unexpiredGrants.where(
      (grant) => grant.reason == 'FREE_TRIAL',
    );
    final trialGrant = trialGrants.isEmpty ? null : trialGrants.first;
    final trialRemaining = trialGrant?.remainingUsage ?? 0;
    final subscriptionGrants = activeGrants.where(
      (grant) => grant.reason != 'FREE_TRIAL',
    );
    final activeSubscriptionGrant = subscriptionGrants.fold<_AccessGrant?>(
      null,
      (latest, grant) {
        if (latest == null ||
            grant.usageLimit == null && latest.usageLimit != null) {
          return grant;
        }
        if (grant.usageLimit != null && latest.usageLimit == null) {
          return latest;
        }
        return grant.expiresAt.isAfter(latest.expiresAt) ? grant : latest;
      },
    );
    final activeGrant = activeSubscriptionGrant;
    final singleCreditsRemaining = subscriptionGrants
        .where(
          (grant) => grant.reason?.startsWith('SUBSCRIPTION:SINGLE:') == true,
        )
        .fold(0, (remaining, grant) => remaining + grant.remainingUsage);
    final currentPlanType =
        activeGrant?.reason?.startsWith('SUBSCRIPTION:') == true
        ? activeGrant!.reason!.split(':')[1]
        : null;
    final isActive = activeGrant != null || trialRemaining > 0;
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Choose Your Plan',
            subtitle: 'Grow your business with the right Sahayak plan.',
          ),
          const SizedBox(height: 14),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.workspace_premium_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Subscription Status', style: AppText.title),
                    ),
                    Tag(
                      activeGrant == null && trialRemaining > 0
                          ? '$trialRemaining free accepts'
                          : isActive
                          ? 'Active'
                          : 'Not active',
                      bg: isActive ? AppColors.successBg : AppColors.panel,
                      fg: isActive ? AppColors.success : AppColors.muted,
                    ),
                  ],
                ),
                const Divider(height: 22, color: AppColors.border),
                Row(
                  children: [
                    Expanded(
                      child: _SubscriptionStatusField(
                        label: 'Current Plan',
                        value: isActive
                            ? (currentPlanType == 'SINGLE'
                                  ? 'Single booking credit'
                                  : currentPlanType ??
                                        (activeGrant == null
                                            ? 'Free booking trial'
                                            : 'Active access'))
                            : (trialGrant != null
                                  ? 'Free trial used'
                                  : 'No active plan'),
                      ),
                    ),
                    Expanded(
                      child: _SubscriptionStatusField(
                        label: currentPlanType == 'SINGLE'
                            ? 'Credits remaining'
                            : 'Renewal Date',
                        value: activeGrant != null
                            ? currentPlanType == 'SINGLE' &&
                                      activeGrant.usageLimit != null
                                  ? '$singleCreditsRemaining booking'
                                  : MaterialLocalizations.of(
                                      context,
                                    ).formatShortDate(activeGrant.expiresAt)
                            : trialRemaining > 0
                            ? '$trialRemaining free acceptances left'
                            : 'Not applicable',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SectionHeader('Available Plans'),
          AsyncBody<List<_PublishedPlan>>(
            value: ref.watch(_plansProvider),
            onRetry: () => ref.invalidate(_plansProvider),
            builder: (plans) => plans.isEmpty
                ? const Text('No plans published yet.', style: AppText.caption)
                : Column(
                    children: [
                      for (final plan in plans)
                        _PlanCard(
                          plan,
                          isCurrent: currentPlanType == plan.type,
                          onPurchase: () async {
                            final profile = ref
                                .read(sahayakProfileProvider)
                                .valueOrNull;
                            if (profile == null) {
                              showToast(
                                context,
                                'Your profile is still loading.',
                              );
                              return;
                            }
                            final result = await showRazorpayCheckout(
                              context,
                              ref,
                              purpose: PaymentPurpose.subscription,
                              title: '${plan.label} subscription',
                              amountInr: plan.price,
                              userName: profile.fullName,
                              userEmail: profile.email,
                              userPhone: profile.mobile,
                              referenceLabel: plan.type,
                            );
                            if (result?.status == PaymentStatus.paid &&
                                context.mounted) {
                              ref.invalidate(_accessProvider);
                              showToast(
                                context,
                                'Subscription access activated.',
                              );
                            } else if ((result?.status ==
                                        PaymentStatus.created ||
                                    result?.status == PaymentStatus.pending) &&
                                context.mounted) {
                              ref.invalidate(_accessProvider);
                              Future<void>.delayed(
                                const Duration(seconds: 5),
                                () {
                                  if (context.mounted) {
                                    ref.invalidate(_accessProvider);
                                  }
                                },
                              );
                            }
                          },
                        ),
                    ],
                  ),
          ),
          const SectionHeader('Complimentary Access'),
          AsyncBody<List<_AccessGrant>>(
            value: ref.watch(_accessProvider),
            onRetry: () => ref.invalidate(_accessProvider),
            builder: (grants) {
              final active = grants
                  .where(
                    (g) =>
                        g.revokedAt == null &&
                        g.expiresAt.isAfter(DateTime.now()) &&
                        g.reason != 'FREE_TRIAL',
                  )
                  .toList();
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SoftCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.card_giftcard_outlined,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              trialGrant == null
                                  ? 'No free booking access is currently granted.'
                                  : '$trialRemaining of ${trialGrant.usageLimit ?? 0} free booking acceptances remaining.',
                              style: AppText.body.copyWith(
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (active.isEmpty)
                    const SoftCard(
                      child: Text(
                        'No other active complimentary access.',
                        style: AppText.caption,
                      ),
                    ),
                  for (final grant in active)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                grant.reason == 'FREE_TRIAL'
                                    ? '${grant.remainingUsage} of ${grant.usageLimit} free booking acceptances remaining.'
                                    : 'Active until ${MaterialLocalizations.of(context).formatFullDate(grant.expiresAt)} '
                                          '${TimeOfDay.fromDateTime(grant.expiresAt).format(context)}',
                                style: AppText.body.copyWith(
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SubscriptionStatusField extends StatelessWidget {
  const _SubscriptionStatusField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.title,
      ),
    ],
  );
}
