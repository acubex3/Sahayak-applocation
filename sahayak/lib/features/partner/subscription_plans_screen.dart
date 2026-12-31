import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  String get validity => switch (type) {
    'WEEKLY' => 'Valid for 7 days',
    'MONTHLY' => 'Valid for 30 days',
    'SINGLE' => 'Includes one booking credit',
    _ => 'Access details shown after purchase',
  };

  IconData get icon => switch (type) {
    'WEEKLY' => Icons.date_range_outlined,
    'MONTHLY' => Icons.calendar_month_outlined,
    _ => Icons.bolt_outlined,
  };
}

final publishedSubscriptionPlansProvider =
    FutureProvider.autoDispose<List<_PublishedPlan>>((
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

class _PlanCarousel extends StatefulWidget {
  const _PlanCarousel({
    required this.plans,
    required this.currentPlanType,
    required this.onPurchase,
  });

  final List<_PublishedPlan> plans;
  final String? currentPlanType;
  final ValueChanged<_PublishedPlan> onPurchase;

  @override
  State<_PlanCarousel> createState() => _PlanCarouselState();
}

class _PlanCarouselState extends State<_PlanCarousel> {
  late final PageController _controller;
  late String _selectedType;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.9);
    _selectedType = widget.plans.any((plan) => plan.type == 'MONTHLY')
        ? 'MONTHLY'
        : widget.plans.first.type;
  }

  @override
  void didUpdateWidget(covariant _PlanCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.plans.any((plan) => plan.type == _selectedType)) {
      _selectedType = widget.plans.first.type;
      _index = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> get _availableTypes =>
      widget.plans.map((plan) => plan.type).toSet().toList();

  List<_PublishedPlan> get _visiblePlans =>
      widget.plans.where((plan) => plan.type == _selectedType).toList();

  @override
  Widget build(BuildContext context) {
    final visiblePlans = _visiblePlans;
    final showTypePicker = _availableTypes.length > 1;
    return Column(
      children: [
        if (showTypePicker) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final type in _availableTypes)
                ChoiceChip(
                  label: Text(
                    widget.plans.firstWhere((plan) => plan.type == type).label,
                  ),
                  selected: type == _selectedType,
                  onSelected: (_) {
                    setState(() {
                      _selectedType = type;
                      _index = 0;
                    });
                    _controller.jumpToPage(0);
                  },
                  selectedColor: AppColors.successBg,
                  side: const BorderSide(color: AppColors.border),
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        SizedBox(
          height: 350,
          child: PageView.builder(
            key: ValueKey(_selectedType),
            controller: _controller,
            itemCount: visiblePlans.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) {
              final plan = visiblePlans[index];
              final isCurrent = widget.currentPlanType == plan.type;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _PlanCard(
                  plan,
                  isCurrent: isCurrent,
                  onPurchase: () => widget.onPurchase(plan),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < visiblePlans.length; index++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _index == index ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: _index == index ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(
    this.plan, {
    required this.isCurrent,
    required this.onPurchase,
  });

  final _PublishedPlan plan;
  final bool isCurrent;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: isCurrent ? AppColors.successBg : Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(
        color: isCurrent ? AppColors.primary : AppColors.border,
        width: isCurrent ? 1.5 : 1,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A173B32),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(plan.icon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                plan.label,
                style: AppText.title.copyWith(fontSize: 17),
              ),
            ),
            if (isCurrent)
              const Tag('Current', bg: Colors.white, fg: AppColors.primary),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          rupees(plan.price),
          style: AppText.mono(size: 32, color: AppColors.text),
        ),
        const SizedBox(height: 4),
        Text(plan.validity, style: AppText.body),
        const SizedBox(height: 16),
        const Divider(height: 1, color: AppColors.border),
        const SizedBox(height: 14),
        const _PlanBenefit(
          icon: Icons.verified_user_outlined,
          text: 'Secure payment checkout',
        ),
        const SizedBox(height: 10),
        const _PlanBenefit(
          icon: Icons.bolt_outlined,
          text: 'Access activates after payment verification',
        ),
        const Spacer(),
        AppButton(
          label: isCurrent ? 'Renew plan' : 'Choose this plan',
          icon: Icons.arrow_forward_rounded,
          onPressed: onPurchase,
          height: 46,
        ),
      ],
    ),
  );
}

class _PlanBenefit extends StatelessWidget {
  const _PlanBenefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 17, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: AppText.caption)),
    ],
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
            title: 'Plans for your business',
            subtitle: 'Choose access that fits the way you work.',
          ),
          const SizedBox(height: 14),
          _SubscriptionStatusCard(
            activeGrant: activeGrant,
            currentPlanType: currentPlanType,
            isActive: isActive,
            trialGrant: trialGrant,
            trialRemaining: trialRemaining,
            singleCreditsRemaining: singleCreditsRemaining,
          ),
          const SectionHeader('Choose your plan'),
          AsyncBody<List<_PublishedPlan>>(
            value: ref.watch(publishedSubscriptionPlansProvider),
            onRetry: () => ref.invalidate(publishedSubscriptionPlansProvider),
            builder: (plans) => plans.isEmpty
                ? const SoftCard(
                    child: Text(
                      'No plans are available right now.',
                      style: AppText.body,
                    ),
                  )
                : _PlanCarousel(
                    plans: plans,
                    currentPlanType: currentPlanType,
                    onPurchase: (plan) async {
                      final profile = ref
                          .read(sahayakProfileProvider)
                          .valueOrNull;
                      if (profile == null) {
                        showToast(context, 'Your profile is still loading.');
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
                        showToast(context, 'Subscription access activated.');
                      } else if ((result?.status == PaymentStatus.created ||
                              result?.status == PaymentStatus.pending) &&
                          context.mounted) {
                        ref.invalidate(_accessProvider);
                        Future<void>.delayed(const Duration(seconds: 5), () {
                          if (context.mounted) ref.invalidate(_accessProvider);
                        });
                      }
                    },
                  ),
          ),
          const SectionHeader('Complimentary access'),
          AsyncBody<List<_AccessGrant>>(
            value: ref.watch(_accessProvider),
            onRetry: () => ref.invalidate(_accessProvider),
            builder: (grants) {
              final active = grants
                  .where(
                    (grant) =>
                        grant.revokedAt == null &&
                        grant.expiresAt.isAfter(DateTime.now()) &&
                        grant.reason != 'FREE_TRIAL',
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
                                'Active until ${MaterialLocalizations.of(context).formatFullDate(grant.expiresAt)} '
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
          const SectionHeader('Why partners choose Sahayak'),
          const SoftCard(
            child: Column(
              children: [
                _ValuePoint(
                  icon: Icons.event_available_outlined,
                  title: 'Get booking access',
                  detail: 'Use an available plan to accept customer bookings.',
                ),
                Divider(height: 22, color: AppColors.border),
                _ValuePoint(
                  icon: Icons.receipt_long_outlined,
                  title: 'Know your access status',
                  detail:
                      'See active access and remaining credits in one place.',
                ),
                Divider(height: 22, color: AppColors.border),
                _ValuePoint(
                  icon: Icons.lock_outline,
                  title: 'Pay securely',
                  detail: 'Payments are handled through the in-app checkout.',
                ),
              ],
            ),
          ),
          const SectionHeader('Frequently asked questions'),
          const _SubscriptionFaq(),
          const SizedBox(height: 12),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => context.push('/legal'),
                  child: const Text('Terms & policies'),
                ),
                TextButton(
                  onPressed: () => context.push('/support'),
                  child: const Text('Contact support'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionStatusCard extends StatelessWidget {
  const _SubscriptionStatusCard({
    required this.activeGrant,
    required this.currentPlanType,
    required this.isActive,
    required this.trialGrant,
    required this.trialRemaining,
    required this.singleCreditsRemaining,
  });

  final _AccessGrant? activeGrant;
  final String? currentPlanType;
  final bool isActive;
  final _AccessGrant? trialGrant;
  final int trialRemaining;
  final int singleCreditsRemaining;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.all(16),
    color: const Color(0xFFF0F7F2),
    borderColor: const Color(0xFFD8E9DB),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.workspace_premium_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Your access', style: AppText.title)),
            Tag(
              activeGrant == null && trialRemaining > 0
                  ? '$trialRemaining free left'
                  : isActive
                  ? 'Active'
                  : 'Not active',
              bg: isActive ? AppColors.successBg : AppColors.panel,
              fg: isActive ? AppColors.success : AppColors.muted,
            ),
          ],
        ),
        const Divider(height: 24, color: AppColors.border),
        Row(
          children: [
            Expanded(
              child: _SubscriptionStatusField(
                label: 'Current plan',
                value: isActive
                    ? (currentPlanType == 'SINGLE'
                          ? 'Single booking'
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
                    : 'Access expires',
                value: activeGrant != null
                    ? currentPlanType == 'SINGLE' &&
                              activeGrant!.usageLimit != null
                          ? '$singleCreditsRemaining booking'
                          : MaterialLocalizations.of(
                              context,
                            ).formatShortDate(activeGrant!.expiresAt)
                    : trialRemaining > 0
                    ? '$trialRemaining free acceptances'
                    : 'Not applicable',
              ),
            ),
          ],
        ),
      ],
    ),
  );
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
      const SizedBox(height: 4),
      Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppText.title,
      ),
    ],
  );
}

class _ValuePoint extends StatelessWidget {
  const _ValuePoint({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: AppColors.primary, size: 20),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.title),
            const SizedBox(height: 3),
            Text(detail, style: AppText.caption),
          ],
        ),
      ),
    ],
  );
}

class _SubscriptionFaq extends StatelessWidget {
  const _SubscriptionFaq();

  static const _items = [
    (
      'When does my access start?',
      'Access is updated after the payment is verified. You can check the current status at the top of this screen.',
    ),
    (
      'What does a single booking plan include?',
      'A single booking plan provides one booking credit. Any remaining credit is shown in your access status.',
    ),
    (
      'What if my payment is pending?',
      'Allow a short time for verification, then refresh this screen. If access still has not updated, contact support with your payment details.',
    ),
  ];

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var index = 0; index < _items.length; index++) ...[
          if (index > 0) const Divider(height: 1, color: AppColors.border),
          ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            title: Text(_items[index].$1, style: AppText.title),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(_items[index].$2, style: AppText.body),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
