// import 'package:flutter/material.dart' hide Text;
// import 'package:sahayak/core/l10n/l10n.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';

// import '../../core/theme/app_colors.dart';
// import '../../core/theme/app_tokens.dart';
// import '../../core/utils/city_label.dart';
// import '../../core/widgets/async_states.dart';
// import '../../core/widgets/ad_banner.dart';
// import '../../core/widgets/common.dart';
// import '../../core/widgets/marketplace_widgets.dart';
// import '../../core/widgets/scroll_page.dart';
// import '../../data/models.dart';
// import '../../data/app_data_providers.dart';
// import '../../data/providers.dart';
// import 'live_jobs_banner.dart';

// String _areaCityLabel(String? locationLabel, String? address) =>
//     areaCityLabel(locationLabel, address);

// void _showFullAddress(BuildContext outerContext, String address) {
//   showDialog<void>(
//     context: outerContext,
//     builder: (dialogContext) => AlertDialog(
//       title: const Text('Full Address'),
//       content: SingleChildScrollView(
//         child: Text(address.isEmpty ? 'No saved address yet.' : address),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.pop(dialogContext),
//           child: const Text('Done'),
//         ),
//         if (address.isNotEmpty)
//           TextButton(
//             onPressed: () {
//               Navigator.pop(dialogContext);
//               outerContext.push('/edit-profile');
//             },
//             child: const Text('Edit Address'),
//           ),
//       ],
//     ),
//   );
// }

// class UserHomeScreen extends ConsumerWidget {
//   const UserHomeScreen({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final session = ref.watch(sessionProvider);
//     final nearby = ref.watch(sahayaksProvider(null));
//     final categories = ref.watch(categoriesProvider);
//     final userProfile = ref.watch(userProfileProvider).valueOrNull;
//     final popular =
//         (categories.valueOrNull ?? const <ServiceCategory>[]).take(4).toList();
//     final firstName = session.name.split(' ').first;
//     final locationParts = _areaCityLabel(
//       userProfile?.locationLabel,
//       userProfile?.address,
//     )
//         .split(',')
//         .map((part) => part.trim())
//         .where((part) => part.isNotEmpty)
//         .toList();
//     final bannerCity = locationParts.length > 1 ? locationParts.last : null;
//     final bannerArea = locationParts.length > 1 ? locationParts.first : null;

//     return ScrollPage(
//       onRefresh: () async {
//         ref.invalidate(sahayaksProvider(null));
//         ref.invalidate(categoriesProvider);
//       },
//       children: [
//         HomeTopBar(
//           trailing: CircleIconButton(
//             icon: Icons.notifications_none,
//             showDot: ref.watch(unreadNotificationsCountProvider) > 0,
//             semanticLabel: 'Notifications',
//             onTap: () => context.push('/notifications'),
//           ),
//         ),
//         const SizedBox(height: 12),
//         Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Welcome back, $firstName', style: AppText.caption),
//             const SizedBox(height: 2),
//             const Text('Find a Sahayak', style: AppText.h1),
//             const SizedBox(height: 6),
//             Align(
//               alignment: Alignment.centerLeft,
//               child: Material(
//                 color: AppColors.chip,
//                 shape: const StadiumBorder(),
//                 clipBehavior: Clip.antiAlias,
//                 child: InkWell(
//                   onTap: () => _showFullAddress(
//                     context,
//                     userProfile?.address.trim() ?? '',
//                   ),
//                   child: Padding(
//                     padding:
//                         const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(
//                           Icons.location_on,
//                           size: 13,
//                           color: AppColors.success,
//                         ),
//                         const SizedBox(width: 4),
//                         Flexible(
//                           child: Text(
//                             _areaCityLabel(
//                               userProfile?.locationLabel,
//                               userProfile?.address,
//                             ),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             style: const TextStyle(
//                               fontSize: 10.5,
//                               fontWeight: FontWeight.w700,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 12),
//         AppTextField(
//           hint: 'Search electrician, plumber, tutor...',
//           icon: Icons.search,
//           readOnly: true,
//           onTap: () => context.go('/search'),
//         ),
//         const SizedBox(height: 14),
//         PromoBanner(
//           targeting: (
//             newUser: false,
//             city: bannerCity,
//             area: bannerArea,
//           ),
//         ),
//         SectionHeader(
//           'Popular Services',
//           action: 'See all',
//           onAction: () => context.go('/search'),
//         ),
//         if (categories.hasError && !categories.hasValue)
//           ErrorState(
//               error: categories.error!,
//               onRetry: () => ref.invalidate(categoriesProvider))
//         else if (categories.isLoading && !categories.hasValue)
//           const Center(child: CircularProgressIndicator(strokeWidth: 2))
//         else if (popular.isEmpty)
//           const Text('No services available right now.', style: AppText.body)
//         else
//           Row(
//             children: [
//               for (var i = 0; i < popular.length; i++) ...[
//                 Expanded(
//                   child: _PopularTile(
//                     category: popular[i],
//                     onTap: () =>
//                         context.go('/search/category/${popular[i].id}'),
//                   ),
//                 ),
//                 if (i != popular.length - 1) const SizedBox(width: 8),
//               ],
//             ],
//           ),
//         const SizedBox(height: 16),
//         const LiveJobsBanner(),
//         const AdBanner(position: 'CUSTOMER_HOME'),
//         const SizedBox(height: 18),
//         const SectionHeader(
//           'Nearby Sahayaks',
//           trailing: Text(
//             'Top rated',
//             style: TextStyle(fontSize: 10.5, color: AppColors.muted),
//           ),
//         ),
//         AsyncBody<List<Sahayak>>(
//           value: nearby,
//           onRetry: () => ref.invalidate(sahayaksProvider(null)),
//           isEmpty: (d) => d.isEmpty,
//           emptyTitle: 'No Sahayaks nearby',
//           emptyMessage: 'Try again in a little while or change your location.',
//           skeletonCount: 2,
//           skeletonHeight: 64,
//           builder: (list) => Column(
//             children: [
//               for (final s in list.take(2))
//                 Padding(
//                   padding: const EdgeInsets.only(bottom: 8),
//                   child: NearbySahayakRow(
//                     sahayak: s,
//                     onOpen: () => context.push('/sahayak/${s.id}'),
//                     onBook: () => context.push('/book/${s.id}'),
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
// }

// class _PopularTile extends StatelessWidget {
//   const _PopularTile({required this.category, required this.onTap});
//   final ServiceCategory category;
//   final VoidCallback onTap;

//   @override
//   Widget build(BuildContext context) {
//     return SoftCard(
//       radius: AppRadius.md,
//       padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
//       onTap: onTap,
//       child: Column(
//         children: [
//           Container(
//             width: 30,
//             height: 30,
//             decoration: const BoxDecoration(
//               color: AppColors.chip,
//               shape: BoxShape.circle,
//             ),
//             child: Icon(category.icon, size: 15, color: AppColors.primary),
//           ),
//           const SizedBox(height: 5),
//           Text(
//             category.name == 'Tuition Teacher' ? 'Tutor' : category.name,
//             maxLines: 1,
//             overflow: TextOverflow.ellipsis,
//             style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700),
//           ),
//         ],
//       ),
//     );
//   }
// }


import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/city_label.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/ad_banner.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/marketplace_widgets.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import 'live_jobs_banner.dart';

String _areaCityLabel(String? locationLabel, String? address) =>
    areaCityLabel(locationLabel, address);

void _showFullAddress(BuildContext outerContext, String address) {
  showDialog<void>(
    context: outerContext,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Full Address'),
      content: SingleChildScrollView(
        child: Text(address.isEmpty ? 'No saved address yet.' : address),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Done'),
        ),
        if (address.isNotEmpty)
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              outerContext.push('/edit-profile');
            },
            child: const Text('Edit Address'),
          ),
      ],
    ),
  );
}

class UserHomeScreen extends ConsumerWidget {
  const UserHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final nearby = ref.watch(sahayaksProvider(null));
    final categories = ref.watch(categoriesProvider);
    final userProfile = ref.watch(userProfileProvider).valueOrNull;

    final popular =
        (categories.valueOrNull ?? const <ServiceCategory>[])
            .take(4)
            .toList();

    final firstName = session.name.split(' ').first;

    final locationParts = _areaCityLabel(
      userProfile?.locationLabel,
      userProfile?.address,
    )
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    final bannerCity =
        locationParts.length > 1 ? locationParts.last : null;
    final bannerArea =
        locationParts.length > 1 ? locationParts.first : null;

    return ScrollPage(
      onRefresh: () async {
        ref.invalidate(sahayaksProvider(null));
        ref.invalidate(categoriesProvider);
      },
      children: [
        HomeTopBar(
          trailing: CircleIconButton(
            icon: Icons.notifications_none,
            showDot:
                ref.watch(unreadNotificationsCountProvider) > 0,
            semanticLabel: 'Notifications',
            onTap: () => context.push('/notifications'),
          ),
        ),

        const SizedBox(height: 12),

        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back, $firstName',
              style: AppText.caption,
            ),
            const SizedBox(height: 2),
            const Text(
              'Find a Sahayak',
              style: AppText.h1,
            ),
            const SizedBox(height: 6),

            Align(
              alignment: Alignment.centerLeft,
              child: Material(
                color: AppColors.chip,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _showFullAddress(
                    context,
                    userProfile?.address.trim() ?? '',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 13,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _areaCityLabel(
                              userProfile?.locationLabel,
                              userProfile?.address,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        AppTextField(
          hint: 'Search electrician, plumber, tutor...',
          icon: Icons.search,
          readOnly: true,
          onTap: () => context.go('/search'),
        ),

        const SizedBox(height: 14),

        // PROFESSIONAL PROMOTIONAL BANNER
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: PromoBanner(
              targeting: (
                newUser: false,
                city: bannerCity,
                area: bannerArea,
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        SectionHeader(
          'Popular Services',
          action: 'See all',
          onAction: () => context.go('/search'),
        ),

        if (categories.hasError && !categories.hasValue)
          ErrorState(
            error: categories.error!,
            onRetry: () => ref.invalidate(categoriesProvider),
          )
        else if (categories.isLoading && !categories.hasValue)
          const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (popular.isEmpty)
          const Text(
            'No services available right now.',
            style: AppText.body,
          )
        else
          Row(
            children: [
              for (var i = 0; i < popular.length; i++) ...[
                Expanded(
                  child: _PopularTile(
                    category: popular[i],
                    onTap: () =>
                        context.go('/search/category/${popular[i].id}'),
                  ),
                ),
                if (i != popular.length - 1)
                  const SizedBox(width: 8),
              ],
            ],
          ),

        const SizedBox(height: 16),

        const LiveJobsBanner(),

        const SizedBox(height: 14),

        // PROFESSIONAL ADVERTISEMENT BANNER
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: const AspectRatio(
            aspectRatio: 16 / 9,
            child: AdBanner(
              position: 'CUSTOMER_HOME',
            ),
          ),
        ),

        const SizedBox(height: 18),

        const SectionHeader(
          'Nearby Sahayaks',
          trailing: Text(
            'Top rated',
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors.muted,
            ),
          ),
        ),

        AsyncBody<List<Sahayak>>(
          value: nearby,
          onRetry: () => ref.invalidate(sahayaksProvider(null)),
          isEmpty: (d) => d.isEmpty,
          emptyTitle: 'No Sahayaks nearby',
          emptyMessage:
              'Try again in a little while or change your location.',
          skeletonCount: 2,
          skeletonHeight: 64,
          builder: (list) => Column(
            children: [
              for (final s in list.take(2))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NearbySahayakRow(
                    sahayak: s,
                    onOpen: () =>
                        context.push('/sahayak/${s.id}'),
                    onBook: () =>
                        context.push('/book/${s.id}'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PopularTile extends StatelessWidget {
  const _PopularTile({
    required this.category,
    required this.onTap,
  });

  final ServiceCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        vertical: 10,
        horizontal: 2,
      ),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.chip,
              shape: BoxShape.circle,
            ),
            child: Icon(
              category.icon,
              size: 15,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            category.name == 'Tuition Teacher'
                ? 'Tutor'
                : category.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

