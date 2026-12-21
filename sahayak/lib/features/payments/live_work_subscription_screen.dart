import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'razorpay_checkout_sheet.dart';

class _LiveWorkPlan {
  const _LiveWorkPlan({required this.type, required this.price});

  factory _LiveWorkPlan.fromJson(Map<String, dynamic> json) => _LiveWorkPlan(
    type: json['type'] as String,
    price: (json['price'] as num).toInt(),
  );

  final String type;
  final int price;

  String get label => switch (type) {
    'WEEKLY' => 'Weekly',
    'MONTHLY' => 'Monthly',
    'SINGLE' => 'Single use',
    _ => type,
  };

  String get duration => switch (type) {
    'WEEKLY' => 'Valid for 7 days',
    'MONTHLY' => 'Valid for 30 days',
    'SINGLE' => 'One post or acceptance',
    _ => '',
  };
}

final _liveWorkPlansProvider = FutureProvider.autoDispose
    .family<List<_LiveWorkPlan>, String>((ref, scope) async {
      final response = await ref
          .read(apiClientProvider)
          .get(
            ApiEndpoints.liveWorkSubscriptionPlans,
            queryParams: {'scope': scope},
          );
      final items = response['data'] as List? ?? const [];
      return items
          .whereType<Map>()
          .map(
            (item) => _LiveWorkPlan.fromJson(
              item.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .toList();
    });

final _liveWorkAccessProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, product) async {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.accessGrants, queryParams: {'product': product});
      final items = response['data'] as List? ?? const [];
      return items
          .whereType<Map>()
          .map((item) => item.map((key, value) => MapEntry('$key', value)))
          .toList();
    });

class LiveWorkSubscriptionScreen extends ConsumerStatefulWidget {
  const LiveWorkSubscriptionScreen({super.key, this.initialScope = 'POST'});

  final String initialScope;

  @override
  ConsumerState<LiveWorkSubscriptionScreen> createState() =>
      _LiveWorkSubscriptionScreenState();
}

class _LiveWorkSubscriptionScreenState
    extends ConsumerState<LiveWorkSubscriptionScreen> {
  late String _scope;

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope == 'ACCEPT' ? 'ACCEPT' : 'POST';
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = ref.watch(
      sessionProvider.select((session) => session.role == UserRole.partner),
    );
    String? userName;
    String? userEmail;
    String? userPhone;
    if (isPartner) {
      final profile = ref.watch(sahayakProfileProvider).valueOrNull;
      userName = profile?.fullName;
      userEmail = profile?.email;
      userPhone = profile?.mobile;
    } else {
      final profile = ref.watch(userProfileProvider).valueOrNull;
      userName = profile?.fullName;
      userEmail = profile?.email;
      userPhone = profile?.mobile;
    }

    final product = _scope == 'POST' ? 'LIVE_WORK_POST' : 'LIVE_WORK_ACCEPT';
    final purpose = _scope == 'POST'
        ? PaymentPurpose.liveWorkPostSubscription
        : PaymentPurpose.liveWorkAcceptSubscription;

    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Live Work plans',
            subtitle: 'Posting and accepting work have separate access.',
          ),
          const SizedBox(height: 12),
          SegmentTabs(
            labels: const ['Post Work', 'Accept Work'],
            index: _scope == 'POST' ? 0 : 1,
            onChanged: (index) =>
                setState(() => _scope = index == 0 ? 'POST' : 'ACCEPT'),
          ),
          const SizedBox(height: 12),
          _AccessStatus(product: product),
          const SizedBox(height: 14),
          const SectionHeader('Available plans'),
          ref
              .watch(_liveWorkPlansProvider(_scope))
              .when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, _) =>
                    SoftCard(child: Text('Could not load plans: $error')),
                data: (plans) => plans.isEmpty
                    ? const SoftCard(
                        child: Text(
                          'No plans are currently published. Contact support or try again later.',
                        ),
                      )
                    : Column(
                        children: [
                          for (final plan in plans)
                            _PlanCard(
                              plan: plan,
                              onPurchase: () async {
                                final name = userName?.trim() ?? '';
                                final email = userEmail?.trim() ?? '';
                                final phone = userPhone?.trim() ?? '';
                                if (name.isEmpty ||
                                    email.isEmpty ||
                                    phone.isEmpty) {
                                  showToast(
                                    context,
                                    'Complete your profile before purchasing a plan.',
                                  );
                                  return;
                                }
                                final payment = await showRazorpayCheckout(
                                  context,
                                  ref,
                                  purpose: purpose,
                                  title:
                                      '${_scope == 'POST' ? 'Live Work posting' : 'Live Work acceptance'} - ${plan.label}',
                                  amountInr: plan.price,
                                  userName: name,
                                  userEmail: email,
                                  userPhone: phone,
                                  referenceLabel: plan.type,
                                );
                                if (payment?.status == PaymentStatus.paid &&
                                    context.mounted) {
                                  ref.invalidate(
                                    _liveWorkAccessProvider(product),
                                  );
                                  showToast(
                                    context,
                                    'Live Work access activated.',
                                  );
                                }
                              },
                            ),
                        ],
                      ),
              ),
        ],
      ),
    );
  }
}

class _AccessStatus extends ConsumerWidget {
  const _AccessStatus({required this.product});

  final String product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(_liveWorkAccessProvider(product))
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) =>
              SoftCard(child: Text('Could not load access status: $error')),
          data: (grants) {
            final now = DateTime.now();
            final active = grants.where((grant) {
              final revokedAt = grant['revokedAt'];
              final expiresAt = DateTime.tryParse(
                grant['expiresAt'] as String? ?? '',
              );
              final limit = grant['usageLimit'] as int?;
              final used = grant['usageCount'] as int? ?? 0;
              return revokedAt == null &&
                  expiresAt != null &&
                  expiresAt.isAfter(now) &&
                  (limit == null || used < limit);
            }).toList();
            if (active.isEmpty) {
              return const SoftCard(
                color: AppColors.infoBg,
                borderColor: null,
                child: Text(
                  'No active access is available. You may use Admin-granted free access or purchase a plan.',
                ),
              );
            }
            final grant = active.first;
            final limit = grant['usageLimit'] as int?;
            final used = grant['usageCount'] as int? ?? 0;
            final expiry = DateTime.parse(
              grant['expiresAt'] as String,
            ).toLocal();
            return SoftCard(
              color: AppColors.successBg,
              borderColor: null,
              child: Text(
                grant['reason'] == 'FREE_TRIAL'
                    ? 'Admin-granted free access: ${((limit ?? 0) - used).clamp(0, limit ?? 0)} use(s) remaining.'
                    : 'Access active until ${MaterialLocalizations.of(context).formatShortDate(expiry)}.',
              ),
            );
          },
        );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.onPurchase});

  final _LiveWorkPlan plan;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(plan.label, style: AppText.title),
        const SizedBox(height: 6),
        Text('₹${plan.price}', style: AppText.mono(size: 28)),
        Text(plan.duration, style: AppText.caption),
        const SizedBox(height: 12),
        AppButton(
          label: 'Purchase plan',
          icon: Icons.lock_outline,
          onPressed: onPurchase,
        ),
      ],
    ),
  );
}
