
// import 'package:flutter/material.dart' hide Text;
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:sahayak/core/l10n/l10n.dart';

// import '../../core/network/api_endpoints.dart';
// import '../../core/theme/app_colors.dart';
// import '../../core/theme/app_tokens.dart';
// import '../../core/widgets/common.dart';
// import '../../core/widgets/scroll_page.dart';
// import '../../data/app_data_providers.dart';
// import '../../data/models.dart';
// import '../../data/providers.dart';
// import 'razorpay_checkout_sheet.dart';

// class _LiveWorkPlan {
//   const _LiveWorkPlan({
//     required this.type,
//     required this.price,
//   });

//   factory _LiveWorkPlan.fromJson(Map<String, dynamic> json) =>
//       _LiveWorkPlan(
//         type: json['type'] as String,
//         price: (json['price'] as num).toInt(),
//       );

//   final String type;
//   final int price;

//   String get label => switch (type) {
//     'WEEKLY' => 'Weekly',
//     'MONTHLY' => 'Monthly',
//     'SINGLE' => 'Single Use',
//     _ => type,
//   };

//   String get duration => switch (type) {
//     'WEEKLY' => 'Valid for 7 days',
//     'MONTHLY' => 'Valid for 30 days',
//     'SINGLE' => 'One post or acceptance',
//     _ => '',
//   };

//   String get description => switch (type) {
//     'WEEKLY' =>
//       'Post or accept jobs throughout the week.\nConnect with nearby users and Sahayaks.\nIdeal for regular short-term work.',
//     'MONTHLY' =>
//       'Enjoy uninterrupted access for 30 days.\nExplore more temporary work opportunities.\nPerfect for regular service providers.',
//     'SINGLE' =>
//       'Get access for one job post or acceptance.\nA simple option for occasional work.\nPay only when you need it.',
//     _ =>
//       'Access Live Work opportunities with this plan.\nConnect with nearby users and Sahayaks.\nChoose a plan that suits your needs.',
//   };
// }

// final _liveWorkPlansProvider = FutureProvider.autoDispose
//     .family<List<_LiveWorkPlan>, String>((ref, scope) async {
//       final response = await ref
//           .read(apiClientProvider)
//           .get(
//             ApiEndpoints.liveWorkSubscriptionPlans,
//             queryParams: {'scope': scope},
//           );

//       final items = response['data'] as List? ?? const [];

//       return items
//           .whereType<Map>()
//           .map(
//             (item) => _LiveWorkPlan.fromJson(
//               item.map((key, value) => MapEntry('$key', value)),
//             ),
//           )
//           .toList();
//     });

// final _liveWorkAccessProvider = FutureProvider.autoDispose
//     .family<List<Map<String, dynamic>>, String>((ref, product) async {
//       final response = await ref
//           .read(apiClientProvider)
//           .get(
//             ApiEndpoints.accessGrants,
//             queryParams: {'product': product},
//           );

//       final items = response['data'] as List? ?? const [];

//       return items
//           .whereType<Map>()
//           .map((item) => item.map((key, value) => MapEntry('$key', value)))
//           .toList();
//     });

// class LiveWorkSubscriptionScreen extends ConsumerStatefulWidget {
//   const LiveWorkSubscriptionScreen({
//     super.key,
//     this.initialScope = 'POST',
//   });

//   final String initialScope;

//   @override
//   ConsumerState<LiveWorkSubscriptionScreen> createState() =>
//       _LiveWorkSubscriptionScreenState();
// }

// class _LiveWorkSubscriptionScreenState
//     extends ConsumerState<LiveWorkSubscriptionScreen> {
//   late String _scope;

//   @override
//   void initState() {
//     super.initState();
//     _scope = widget.initialScope == 'ACCEPT' ? 'ACCEPT' : 'POST';
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isPartner = ref.watch(
//       sessionProvider.select(
//         (session) => session.role == UserRole.partner,
//       ),
//     );

//     String? userName;
//     String? userEmail;
//     String? userPhone;

//     if (isPartner) {
//       final profile = ref.watch(sahayakProfileProvider).valueOrNull;
//       userName = profile?.fullName;
//       userEmail = profile?.email;
//       userPhone = profile?.mobile;
//     } else {
//       final profile = ref.watch(userProfileProvider).valueOrNull;
//       userName = profile?.fullName;
//       userEmail = profile?.email;
//       userPhone = profile?.mobile;
//     }

//     final product =
//         _scope == 'POST' ? 'LIVE_WORK_POST' : 'LIVE_WORK_ACCEPT';

//     final purpose = _scope == 'POST'
//         ? PaymentPurpose.liveWorkPostSubscription
//         : PaymentPurpose.liveWorkAcceptSubscription;

//     return Scaffold(
//       body: ScrollPage(
//         children: [
//           const PageHeader(
//             title: 'Live Work plans',
//             subtitle: 'Choose a plan that works best for you.',
//           ),

//           const SizedBox(height: 16),

//           // Post / Accept Tabs
//           SegmentTabs(
//             labels: const ['Post Work', 'Accept Work'],
//             index: _scope == 'POST' ? 0 : 1,
//             onChanged: (index) {
//               setState(() {
//                 _scope = index == 0 ? 'POST' : 'ACCEPT';
//               });
//             },
//           ),

//           const SizedBox(height: 16),

//           // Access Status
//           _AccessStatus(product: product),

//           const SizedBox(height: 22),

//           // Subscription Heading
//           const SectionHeader('Choose Your Plan'),

//           const SizedBox(height: 5),

//           const Text(
//             'Swipe to explore available subscription plans.',
//             style: TextStyle(
//               fontSize: 12,
//               color: Colors.grey,
//             ),
//           ),

//           const SizedBox(height: 16),

//           // Swipeable Subscription Cards
//           ref.watch(_liveWorkPlansProvider(_scope)).when(
//             loading: () => const Center(
//               child: Padding(
//                 padding: EdgeInsets.all(30),
//                 child: CircularProgressIndicator(),
//               ),
//             ),

//             error: (error, _) => SoftCard(
//               child: Text('Could not load plans: $error'),
//             ),

//             data: (plans) {
//               if (plans.isEmpty) {
//                 return const SoftCard(
//                   child: Text(
//                     'No plans are currently published. '
//                     'Contact support or try again later.',
//                   ),
//                 );
//               }

//               return SizedBox(
//                 height: 320,
//                 child: ListView.separated(
//                   scrollDirection: Axis.horizontal,
//                   padding: const EdgeInsets.only(
//                     right: 8,
//                     bottom: 4,
//                   ),
//                   itemCount: plans.length,
//                   separatorBuilder: (_, _) =>
//                       const SizedBox(width: 14),
//                   itemBuilder: (context, index) {
//                     final plan = plans[index];

//                     return _PlanCard(
//                       plan: plan,
//                       onPurchase: () async {
//                         final name = userName?.trim() ?? '';
//                         final email = userEmail?.trim() ?? '';
//                         final phone = userPhone?.trim() ?? '';

//                         if (name.isEmpty ||
//                             email.isEmpty ||
//                             phone.isEmpty) {
//                           showToast(
//                             context,
//                             'Complete your profile before purchasing a plan.',
//                           );
//                           return;
//                         }

//                         final payment = await showRazorpayCheckout(
//                           context,
//                           ref,
//                           purpose: purpose,
//                           title:
//                               '${_scope == 'POST' ? 'Live Work posting' : 'Live Work acceptance'} - ${plan.label}',
//                           amountInr: plan.price,
//                           userName: name,
//                           userEmail: email,
//                           userPhone: phone,
//                           referenceLabel: plan.type,
//                         );

//                         if (payment?.status == PaymentStatus.paid &&
//                             context.mounted) {
//                           ref.invalidate(
//                             _liveWorkAccessProvider(product),
//                           );

//                           showToast(
//                             context,
//                             'Live Work access activated.',
//                           );
//                         }
//                       },
//                     );
//                   },
//                 ),
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }
// }

// // --------------------------------------------------
// // ACCESS STATUS
// // --------------------------------------------------

// class _AccessStatus extends ConsumerWidget {
//   const _AccessStatus({required this.product});

//   final String product;

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     return ref.watch(_liveWorkAccessProvider(product)).when(
//       loading: () => const LinearProgressIndicator(),

//       error: (error, _) => SoftCard(
//         child: Text('Could not load access status: $error'),
//       ),

//       data: (grants) {
//         final now = DateTime.now();

//         final active = grants.where((grant) {
//           final revokedAt = grant['revokedAt'];

//           final expiresAt = DateTime.tryParse(
//             grant['expiresAt'] as String? ?? '',
//           );

//           final limit = grant['usageLimit'] as int?;
//           final used = grant['usageCount'] as int? ?? 0;

//           return revokedAt == null &&
//               expiresAt != null &&
//               expiresAt.isAfter(now) &&
//               (limit == null || used < limit);
//         }).toList();

//         if (active.isEmpty) {
//           return const SoftCard(
//             color: AppColors.infoBg,
//             borderColor: null,
//             child: Text(
//               'No active access is available. You may use Admin-granted free access or purchase a plan.',
//             ),
//           );
//         }

//         final grant = active.first;
//         final limit = grant['usageLimit'] as int?;
//         final used = grant['usageCount'] as int? ?? 0;

//         final expiry = DateTime.parse(
//           grant['expiresAt'] as String,
//         ).toLocal();

//         return SoftCard(
//           color: AppColors.successBg,
//           borderColor: null,
//           child: Text(
//             grant['reason'] == 'FREE_TRIAL'
//                 ? 'Admin-granted free access: '
//                     '${((limit ?? 0) - used).clamp(0, limit ?? 0)} '
//                     'use(s) remaining.'
//                 : 'Access active until '
//                     '${MaterialLocalizations.of(context).formatShortDate(expiry)}.',
//           ),
//         );
//       },
//     );
//   }
// }

// // --------------------------------------------------
// // SWIPEABLE SUBSCRIPTION CARD
// // --------------------------------------------------

// class _PlanCard extends StatelessWidget {
//   const _PlanCard({
//     required this.plan,
//     required this.onPurchase,
//   });

//   final _LiveWorkPlan plan;
//   final VoidCallback onPurchase;

//   static const Color primaryGreen = Color(0xFF005426);

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: 285,
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(22),
//         border: Border.all(
//           color: AppColors.border,
//           width: 1,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: primaryGreen.withValues(alpha: 0.06),
//             blurRadius: 14,
//             offset: const Offset(0, 5),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Plan Label
//           Container(
//             padding: const EdgeInsets.symmetric(
//               horizontal: 12,
//               vertical: 6,
//             ),
//             decoration: BoxDecoration(
//               color: const Color(0xFFEAF3EC),
//               borderRadius: BorderRadius.circular(30),
//             ),
//             child: Text(
//               plan.label.toUpperCase(),
//               style: const TextStyle(
//                 color: primaryGreen,
//                 fontSize: 10,
//                 fontWeight: FontWeight.w800,
//                 letterSpacing: 0.7,
//               ),
//             ),
//           ),

//           const SizedBox(height: 13),

//           // Price
//           Text(
//             '₹${plan.price}',
//             style: const TextStyle(
//               color: primaryGreen,
//               fontSize: 30,
//               fontWeight: FontWeight.w800,
//               letterSpacing: -0.8,
//             ),
//           ),

//           const SizedBox(height: 3),

//           Text(
//             plan.duration,
//             style: const TextStyle(
//               color: Colors.grey,
//               fontSize: 12,
//               fontWeight: FontWeight.w500,
//             ),
//           ),

//           const SizedBox(height: 15),

//           Container(
//             height: 1,
//             color: const Color(0xFFECEFEC),
//           ),

//           const SizedBox(height: 14),

//           // Three-line Description
//           Text(
//             plan.description,
//             maxLines: 3,
//             style: const TextStyle(
//               color: Color(0xFF555555),
//               fontSize: 12,
//               height: 1.6,
//               fontWeight: FontWeight.w500,
//             ),
//           ),

//           const Spacer(),

//           // Purchase Button
//           SizedBox(
//             width: double.infinity,
//             child: AppButton(
//               label: 'Purchase Plan',
//               icon: Icons.lock_outline_rounded,
//               onPressed: onPurchase,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }



import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'razorpay_checkout_sheet.dart';

// --------------------------------------------------
// LIVE WORK PLAN MODEL
// --------------------------------------------------

class _LiveWorkPlan {
  const _LiveWorkPlan({
    required this.type,
    required this.price,
  });

  factory _LiveWorkPlan.fromJson(Map<String, dynamic> json) =>
      _LiveWorkPlan(
        type: json['type'] as String,
        price: (json['price'] as num).toInt(),
      );

  final String type;
  final int price;

  String get label => switch (type) {
        'WEEKLY' => 'Weekly',
        'MONTHLY' => 'Monthly',
        'SINGLE' => 'Single Use',
        _ => type,
      };

  String get duration => switch (type) {
        'WEEKLY' => 'Valid for 7 days',
        'MONTHLY' => 'Valid for 30 days',
        'SINGLE' => 'One post or acceptance',
        _ => 'Subscription access',
      };

  IconData get icon => switch (type) {
        'WEEKLY' => Icons.date_range_rounded,
        'MONTHLY' => Icons.calendar_month_rounded,
        'SINGLE' => Icons.bolt_rounded,
        _ => Icons.workspace_premium_rounded,
      };
}

// --------------------------------------------------
// PROVIDERS – EXISTING API CONNECTIONS
// --------------------------------------------------

final _liveWorkPlansProvider = FutureProvider.autoDispose
    .family<List<_LiveWorkPlan>, String>((ref, scope) async {
  final response = await ref.read(apiClientProvider).get(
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
  final response = await ref.read(apiClientProvider).get(
    ApiEndpoints.accessGrants,
    queryParams: {'product': product},
  );

  final items = response['data'] as List? ?? const [];

  return items
      .whereType<Map>()
      .map(
        (item) => item.map(
          (key, value) => MapEntry('$key', value),
        ),
      )
      .toList();
});

// --------------------------------------------------
// SWIPEABLE PLAN CAROUSEL
// --------------------------------------------------

class _LiveWorkPlanCarousel extends StatefulWidget {
  const _LiveWorkPlanCarousel({
    required this.plans,
    required this.onPurchase,
  });

  final List<_LiveWorkPlan> plans;
  final ValueChanged<_LiveWorkPlan> onPurchase;

  @override
  State<_LiveWorkPlanCarousel> createState() =>
      _LiveWorkPlanCarouselState();
}

class _LiveWorkPlanCarouselState
    extends State<_LiveWorkPlanCarousel> {
  late final PageController _controller;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 250,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.plans.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final plan = widget.plans[index];

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                ),
                child: _LiveWorkPlanCard(
                  plan: plan,
                  onPurchase: () => widget.onPurchase(plan),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            widget.plans.length,
            (index) {
              final selected = index == _currentIndex;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                margin: const EdgeInsets.symmetric(
                  horizontal: 3,
                ),
                width: selected ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(20),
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
// PROFESSIONAL PLAN CARD
// --------------------------------------------------

class _LiveWorkPlanCard extends StatelessWidget {
  const _LiveWorkPlanCard({
    required this.plan,
    required this.onPurchase,
  });

  final _LiveWorkPlan plan;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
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
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(
                    AppRadius.md,
                  ),
                ),
                child: Icon(
                  plan.icon,
                  color: AppColors.primary,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  plan.label,
                  style: AppText.title.copyWith(
                    fontSize: 18,
                  ),
                ),
              ),

              const Icon(
                Icons.swipe_rounded,
                color: AppColors.muted,
                size: 19,
              ),
            ],
          ),

          const SizedBox(height: 22),

          Text(
            '₹${plan.price}',
            style: AppText.mono(
              size: 32,
              color: AppColors.text,
            ),
          ),

          const SizedBox(height: 6),

          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.success,
                size: 16,
              ),
              const SizedBox(width: 7),
              Text(
                plan.duration,
                style: AppText.body.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
          ),

          const Spacer(),

          AppButton(
            label: 'Purchase Plan',
            icon: Icons.arrow_forward_rounded,
            height: 44,
            onPressed: onPurchase,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// MAIN SCREEN
// --------------------------------------------------

class LiveWorkSubscriptionScreen extends ConsumerStatefulWidget {
  const LiveWorkSubscriptionScreen({
    super.key,
    this.initialScope = 'POST',
  });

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
    _scope = widget.initialScope == 'ACCEPT'
        ? 'ACCEPT'
        : 'POST';
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = ref.watch(
      sessionProvider.select(
        (session) => session.role == UserRole.partner,
      ),
    );

    String? userName;
    String? userEmail;
    String? userPhone;

    if (isPartner) {
      final profile = ref.watch(
        sahayakProfileProvider,
      ).valueOrNull;

      userName = profile?.fullName;
      userEmail = profile?.email;
      userPhone = profile?.mobile;
    } else {
      final profile = ref.watch(
        userProfileProvider,
      ).valueOrNull;

      userName = profile?.fullName;
      userEmail = profile?.email;
      userPhone = profile?.mobile;
    }

    final product = _scope == 'POST'
        ? 'LIVE_WORK_POST'
        : 'LIVE_WORK_ACCEPT';

    final purpose = _scope == 'POST'
        ? PaymentPurpose.liveWorkPostSubscription
        : PaymentPurpose.liveWorkAcceptSubscription;

    return Scaffold(
      body: ScrollPage(
        children: [
          // HEADER
          const PageHeader(
            title: 'Live Work Plans',
            subtitle: 'Choose your access plan.',
          ),

          const SizedBox(height: 18),

          // POST / ACCEPT SELECTION
          SegmentTabs(
            labels: const [
              'Post Work',
              'Accept Work',
            ],
            index: _scope == 'POST' ? 0 : 1,
            onChanged: (index) {
              setState(() {
                _scope = index == 0 ? 'POST' : 'ACCEPT';
              });
            },
          ),

          const SizedBox(height: 18),

          // ACCESS STATUS
          _AccessStatus(product: product),

          const SizedBox(height: 26),

          // PLAN SECTION
          const SectionHeader('Choose Your Plan'),

          const SizedBox(height: 12),

          // SWIPEABLE PLANS
          ref.watch(_liveWorkPlansProvider(_scope)).when(
                loading: () => const SizedBox(
                  height: 230,
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),

                error: (error, stack) => SoftCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.muted,
                        size: 30,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Unable to load plans.',
                        style: AppText.body,
                      ),
                      TextButton(
                        onPressed: () {
                          ref.invalidate(
                            _liveWorkPlansProvider(_scope),
                          );
                        },
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),

                data: (plans) {
                  if (plans.isEmpty) {
                    return const SoftCard(
                      child: Text(
                        'No plans available.',
                        style: AppText.caption,
                      ),
                    );
                  }

                  return _LiveWorkPlanCarousel(
                    plans: plans,
                    onPurchase: (plan) async {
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

                      final payment =
                          await showRazorpayCheckout(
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

                      if (payment?.status ==
                              PaymentStatus.paid &&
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
                  );
                },
              ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// ACCESS STATUS
// --------------------------------------------------

class _AccessStatus extends ConsumerWidget {
  const _AccessStatus({
    required this.product,
  });

  final String product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(
      _liveWorkAccessProvider(product),
    ).when(
      loading: () => const LinearProgressIndicator(),

      error: (error, stack) => SoftCard(
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppColors.muted,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Unable to load access status.',
                style: AppText.body,
              ),
            ),
            IconButton(
              onPressed: () {
                ref.invalidate(
                  _liveWorkAccessProvider(product),
                );
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),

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
          return _statusContainer(
            icon: Icons.lock_outline_rounded,
            title: 'No active access',
            subtitle: 'Purchase a plan to get started.',
            isActive: false,
          );
        }

        final grant = active.first;
        final limit = grant['usageLimit'] as int?;
        final used = grant['usageCount'] as int? ?? 0;

        final expiry = DateTime.parse(
          grant['expiresAt'] as String,
        ).toLocal();

        final remaining = limit == null
            ? null
            : (limit - used).clamp(0, limit);

        final isTrial = grant['reason'] == 'FREE_TRIAL';

        final subtitle = isTrial
            ? '${remaining ?? 0} free uses remaining'
            : 'Valid until ${MaterialLocalizations.of(context).formatShortDate(expiry)}';

        return _statusContainer(
          icon: Icons.verified_rounded,
          title: isTrial ? 'Free access active' : 'Access active',
          subtitle: subtitle,
          isActive: true,
        );
      },
    );
  }

  Widget _statusContainer({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.successBg
            : AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(
                AppRadius.md,
              ),
            ),
            child: Icon(
              icon,
              color: isActive
                  ? AppColors.success
                  : AppColors.muted,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.title.copyWith(
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppText.caption.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),

          if (isActive)
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.success,
            ),
        ],
      ),
    );
  }
}

