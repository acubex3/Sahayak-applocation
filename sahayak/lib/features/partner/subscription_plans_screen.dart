import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_endpoints.dart';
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

class SubscriptionPlansScreen extends ConsumerWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: ScrollPage(
      children: [
        const PageHeader(title: 'Subscription Plans'),
        const SizedBox(height: 12),
        const Text('Purchases are not available yet.',
            style: AppText.body),
        const SectionHeader('Available plans'),
        AsyncBody<List<_PublishedPlan>>(
          value: ref.watch(_plansProvider),
          onRetry: () => ref.invalidate(_plansProvider),
          builder: (plans) => plans.isEmpty
              ? const Text('No plans published yet.', style: AppText.caption)
              : Column(
                  children: [
                    for (final plan in plans)
                      SoftCard(child: ListTile(
                        title: Text(plan.label),
                        trailing: Text('₹${plan.price}'),
                        subtitle: const Text('Purchases coming soon'),
                      )),
                  ],
                ),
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
                SoftCard(child: Text('Active until ${MaterialLocalizations.of(context).formatFullDate(grant.expiresAt)} '
                    '${TimeOfDay.fromDateTime(grant.expiresAt).format(context)}')),
            ]);
          },
        ),
      ],
    ),
  );
}
