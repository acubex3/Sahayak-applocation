
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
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

  factory _AccessGrant.fromJson(Map<String, dynamic> json) =>
      _AccessGrant(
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
      : (usageLimit! - usageCount)
          .clamp(0, usageLimit!)
          .toInt();
}

final _accessProvider =
    FutureProvider.autoDispose<List<_AccessGrant>>((ref) async {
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
      _PublishedPlan(
        json['type'] as String,
        json['price'] as int,
      );

  final String type;
  final int price;

  String get label => switch (type) {
        'WEEKLY' => 'Weekly',
        'MONTHLY' => 'Monthly',
        'SINGLE' => 'Single Booking',
        _ => type,
      };

  String get validity => switch (type) {
        'WEEKLY' => '7 days validity',
        'MONTHLY' => '30 days validity',
        'SINGLE' => '1 booking credit',
        _ => 'Subscription access',
      };

  IconData get icon => switch (type) {
        'WEEKLY' => Icons.date_range_rounded,
        'MONTHLY' => Icons.calendar_month_rounded,
        _ => Icons.bolt_rounded,
      };
}

final _plansProvider =
    FutureProvider.autoDispose<List<_PublishedPlan>>((ref) async {
  ref.watch(sessionProvider.select((session) => session.id));

  final response = await ref
      .read(apiClientProvider)
      .get('/partner/subscription-plans');

  return [
    for (final item in response['data'] as List)
      _PublishedPlan.fromJson(item as Map<String, dynamic>),
  ];
});


// --------------------------------------------------
// SWIPEABLE SUBSCRIPTION CAROUSEL
// --------------------------------------------------

// --------------------------------------------------
// HORIZONTAL SUBSCRIPTION PLANS
// --------------------------------------------------

class _PlanCarousel extends StatelessWidget {
  const _PlanCarousel({
    required this.plans,
    required this.currentPlanType,
    required this.onPurchase,
  });

  final List<_PublishedPlan> plans;
  final String? currentPlanType;
  final ValueChanged<_PublishedPlan> onPurchase;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 276,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            itemCount: plans.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final plan = plans[index];

              return SizedBox(
                width: 292,
                child: _PlanCard(
                  plan: plan,
                  isCurrent: currentPlanType == plan.type,
                  onPurchase: () => onPurchase(plan),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}


// --------------------------------------------------
// SUBSCRIPTION PLAN CARD
// --------------------------------------------------

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.isCurrent,
    required this.onPurchase,
  });

  final _PublishedPlan plan;
  final bool isCurrent;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) {
    final cardBackground =
        isCurrent ? AppColors.successBg : Colors.white;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isCurrent ? AppColors.primary : AppColors.border,
          width: isCurrent ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            color: isCurrent ? AppColors.primary : AppColors.chip,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(
                          plan.icon,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          plan.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title.copyWith(
                            fontSize: 17,
                          ),
                        ),
                      ),
                      if (isCurrent)
                        const Tag(
                          'Active',
                          bg: Colors.white,
                          fg: AppColors.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '₹${plan.price}',
                    style: AppText.mono(
                      size: 34,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 16,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            plan.validity,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body.copyWith(
                              color: AppColors.text,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: AppButton(
                      label: isCurrent ? 'Renew Plan' : 'Choose Plan',
                      icon: Icons.arrow_forward_rounded,
                      height: 44,
                      onPressed: onPurchase,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


// --------------------------------------------------
// MAIN SUBSCRIPTION SCREEN
// --------------------------------------------------

class SubscriptionPlansScreen extends ConsumerWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accessAsync = ref.watch(_accessProvider);
    final plansAsync = ref.watch(_plansProvider);

    final accessGrants =
        accessAsync.valueOrNull ?? const <_AccessGrant>[];

    final now = DateTime.now();

    final unexpiredGrants = accessGrants
        .where(
          (g) =>
              g.revokedAt == null &&
              g.expiresAt.isAfter(now),
        )
        .toList();

    final activeGrants = unexpiredGrants
        .where(
          (g) =>
              g.usageLimit == null ||
              g.usageCount < g.usageLimit!,
        )
        .toList();

    final trialGrant = unexpiredGrants
        .where((g) => g.reason == 'FREE_TRIAL')
        .firstOrNull;

    final trialRemaining =
        trialGrant?.remainingUsage ?? 0;

    final subscriptionGrants = activeGrants
        .where((g) => g.reason != 'FREE_TRIAL');

    final activeGrant =
        subscriptionGrants.fold<_AccessGrant?>(
      null,
      (latest, grant) {
        if (latest == null ||
            (grant.usageLimit == null &&
                latest.usageLimit != null)) {
          return grant;
        }

        if (grant.usageLimit != null &&
            latest.usageLimit == null) {
          return latest;
        }

        return grant.expiresAt.isAfter(latest.expiresAt)
            ? grant
            : latest;
      },
    );

    final currentPlanType =
        activeGrant?.reason?.startsWith('SUBSCRIPTION:') == true
            ? activeGrant!.reason!.split(':')[1]
            : null;

    final singleCreditsRemaining = subscriptionGrants
        .where(
          (g) =>
              g.reason?.startsWith(
                'SUBSCRIPTION:SINGLE:',
              ) ==
              true,
        )
        .fold(
          0,
          (remaining, grant) =>
              remaining + grant.remainingUsage,
        );

    final isActive =
        activeGrant != null || trialRemaining > 0;

    return Scaffold(
      body: ScrollPage(
        children: [
          // HEADER
          const PageHeader(
            title: 'Subscription',
          ),

          const SizedBox(height: 18),

          // CURRENT SUBSCRIPTION
          _buildStatusCard(
            context: context,
            isActive: isActive,
            activeGrant: activeGrant,
            trialRemaining: trialRemaining,
            currentPlanType: currentPlanType,
            singleCreditsRemaining: singleCreditsRemaining,
          ),

          const SizedBox(height: 26),

          const SizedBox(height: 4),

          // SWIPEABLE PLANS
          AsyncBody<List<_PublishedPlan>>(
            value: plansAsync,
            onRetry: () => ref.invalidate(_plansProvider),
            builder: (plans) {
              if (plans.isEmpty) {
                return const SoftCard(
                  child: Text(
                    'No subscription plans available.',
                    style: AppText.caption,
                  ),
                );
              }

              return _PlanCarousel(
                plans: plans,
                currentPlanType: currentPlanType,
                onPurchase: (plan) async {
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

                  final result =
                      await showRazorpayCheckout(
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
                  } else if (
                      (result?.status ==
                              PaymentStatus.created ||
                          result?.status ==
                              PaymentStatus.pending) &&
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
              );
            },
          ),

          const SizedBox(height: 18),
          Center(
            child: Text(
              'Terms & Conditions',
              style: AppText.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }


  // --------------------------------------------------
  // SUBSCRIPTION STATUS CARD
  // --------------------------------------------------

  Widget _buildStatusCard({
    required BuildContext context,
    required bool isActive,
    required _AccessGrant? activeGrant,
    required int trialRemaining,
    required String? currentPlanType,
    required int singleCreditsRemaining,
  }) {
    final planName = activeGrant != null
        ? currentPlanType == 'SINGLE'
            ? 'Single Booking'
            : currentPlanType ?? 'Active Access'
        : trialRemaining > 0
            ? 'Free Trial'
            : 'No Active Plan';

    final detail = activeGrant != null
        ? currentPlanType == 'SINGLE' &&
                activeGrant.usageLimit != null
            ? '$singleCreditsRemaining credits remaining'
            : 'Expires ${MaterialLocalizations.of(context).formatShortDate(activeGrant.expiresAt)}'
        : trialRemaining > 0
            ? '$trialRemaining free bookings remaining'
            : 'Choose a plan to get started';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(
                AppRadius.md,
              ),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.primary,
              size: 25,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CURRENT SUBSCRIPTION',
                  style: AppText.caption.copyWith(
                    color: AppColors.muted,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  planName,
                  style: AppText.title.copyWith(
                    fontSize: 17,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  detail,
                  style: AppText.caption.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          Tag(
            isActive ? 'Active' : 'Inactive',
            bg: Colors.white,
            fg: isActive
                ? AppColors.success
                : AppColors.muted,
          ),
        ],
      ),
    );
  }


}
