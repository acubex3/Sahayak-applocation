import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/providers.dart';

class _AccessGrant {
  const _AccessGrant(this.expiresAt, this.revokedAt);
  factory _AccessGrant.fromJson(Map<String, dynamic> json) => _AccessGrant(
    DateTime.parse(json['expiresAt'] as String).toLocal(),
    json['revokedAt'] == null ? null : DateTime.parse(json['revokedAt'] as String),
  );
  final DateTime expiresAt;
  final DateTime? revokedAt;
}

final _accessProvider = FutureProvider.autoDispose<List<_AccessGrant>>((ref) async {
  ref.watch(sessionProvider.select((session) => session.id));
  final response = await ref.read(apiClientProvider).get(ApiEndpoints.partnerAccess);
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

final _plansProvider = FutureProvider.autoDispose<List<_PublishedPlan>>((ref) async {
  ref.watch(sessionProvider.select((session) => session.id));
  final response = await ref.read(apiClientProvider).get('/partner/subscription-plans');
  return [
    for (final item in response['data'] as List)
      _PublishedPlan.fromJson(item as Map<String, dynamic>),
  ];
});

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.plan);
  final _PublishedPlan plan;

  IconData get _icon => switch (plan.type) {
        'WEEKLY' => Icons.date_range_outlined,
        'MONTHLY' => Icons.calendar_month_outlined,
        _ => Icons.bolt_outlined,
      };

  String get _hint => switch (plan.type) {
        'WEEKLY' => 'Valid for 7 days',
        'MONTHLY' => 'Valid for 30 days',
        'SINGLE' => 'Pay per booking',
        _ => '',
      };

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.chip,
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.label, style: AppText.title.copyWith(fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(_hint, style: AppText.caption),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.chip,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Purchases coming soon',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text('₹${plan.price}', style: AppText.mono(size: 20)),
          ],
        ),
      );
}

class SubscriptionPlansScreen extends ConsumerWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: ScrollPage(
      children: [
        const PageHeader(title: 'Subscription Plans'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: const Row(
            children: [
              Icon(Icons.workspace_premium_outlined, color: Colors.white, size: 34),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Grow your business with Sahayak.\nChoose a plan that fits you.',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('Available plans'),
        AsyncBody<List<_PublishedPlan>>(
          value: ref.watch(_plansProvider),
          onRetry: () => ref.invalidate(_plansProvider),
          builder: (plans) => plans.isEmpty
              ? const Text('No plans published yet.', style: AppText.caption)
              : Column(children: [for (final plan in plans) _PlanCard(plan)]),
        ),
        const SectionHeader('Complimentary access'),
        AsyncBody<List<_AccessGrant>>(
          value: ref.watch(_accessProvider),
          onRetry: () => ref.invalidate(_accessProvider),
          builder: (grants) {
            final active = grants.where((g) =>
              g.revokedAt == null && g.expiresAt.isAfter(DateTime.now())).toList();
            if (active.isEmpty) {
              return const Text('No active complimentary access. Contact admin.',
                  style: AppText.caption);
            }
            return Column(children: [
              for (final grant in active)
                SoftCard(
                  child: Row(
                    children: [
                      const Icon(Icons.verified_outlined, color: AppColors.success),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Active until ${MaterialLocalizations.of(context).formatFullDate(grant.expiresAt)} '
                          '${TimeOfDay.fromDateTime(grant.expiresAt).format(context)}',
                          style: AppText.body.copyWith(color: AppColors.text),
                        ),
                      ),
                    ],
                  ),
                ),
            ]);
          },
        ),
      ],
    ),
  );
}
