import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/ad_banner.dart';
import '../../core/widgets/auth_prompt.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/marketplace_widgets.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import 'result_filters.dart';
import 'search_ad_placements.dart';

class CategoryResultsScreen extends ConsumerStatefulWidget {
  const CategoryResultsScreen({
    super.key,
    required this.categoryId,
    required this.basePath,
    required this.isGuest,
    this.initialFilters = const ResultFilters(),
  });

  final String categoryId;
  final String basePath;
  final bool isGuest;
  final ResultFilters initialFilters;

  @override
  ConsumerState<CategoryResultsScreen> createState() =>
      _CategoryResultsScreenState();
}

class _CategoryResultsScreenState extends ConsumerState<CategoryResultsScreen> {
  List<Sahayak> _visibleSahayaks(List<Sahayak> list) => list
      .where((s) => s.id != widget.initialFilters.excludedSahayakId)
      .toList();

  void _book(Sahayak s) {
    if (ref.read(sessionProvider).isGuest) {
      showAuthPrompt(
        context,
        message:
            'Sign in or register to book a Sahayak. You can keep browsing without an account.',
      );
    } else {
      context.push('/book/${s.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <ServiceCategory>[];
    ServiceCategory? category;
    for (final c in categories) {
      if (c.id == widget.categoryId) {
        category = c;
        break;
      }
    }
    final categoryName = category?.name ?? 'Service';
    final value = ref.watch(sahayaksProvider(widget.categoryId));
    final count = value.valueOrNull == null
        ? null
        : _visibleSahayaks(value.valueOrNull!).length;
    final favIds =
        ref.watch(favouritesProvider).valueOrNull ?? const <String>{};

    return ScrollPage(
      onRefresh: () async =>
          ref.invalidate(sahayaksProvider(widget.categoryId)),
      children: [
        PageHeader(
          title: '$categoryName Sahayaks',
          subtitle: count == null ? null : '$count verified helpers',
          fallback: widget.basePath,
          trailing: widget.isGuest
              ? null
              : CircleIconButton(
                  icon: Icons.notifications_none,
                  showDot: ref.watch(unreadNotificationsCountProvider) > 0,
                  semanticLabel: 'Notifications',
                  onTap: () => context.push('/notifications'),
                ),
        ),
        const SizedBox(height: 12),
        AsyncBody<List<Sahayak>>(
          value: value,
          onRetry: () => ref.invalidate(sahayaksProvider(widget.categoryId)),
          isEmpty: (d) => _visibleSahayaks(d).isEmpty,
          emptyTitle: 'No Sahayaks found',
          emptyMessage:
              'No ${categoryName.toLowerCase()} helpers match right now. Try removing a filter.',
          builder: (all) {
            final list = _visibleSahayaks(all);
            final near =
                list.where((s) => s.hasDistance && s.distanceKm < 1).toList();
            final others =
                list.where((s) => !s.hasDistance || s.distanceKm >= 1).toList();
            final adInsertions = searchResultAdInsertions(list.length).toSet();
            Widget card(Sahayak s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SahayakCard(
                    sahayak: s,
                    isFavourite: favIds.contains(s.id),
                    onToggleFavourite: widget.isGuest
                        ? null
                        : () => runUserAction(
                            context,
                            () => ref
                                .read(favouritesProvider.notifier)
                                .toggle(s.id)),
                    onOpen: () => context.push('/sahayak/${s.id}'),
                    onAction: () => _book(s),
                  ),
                );
            List<Widget> cardsWithAds(List<Sahayak> group, int offset) {
              final widgets = <Widget>[];
              for (var index = 0; index < group.length; index++) {
                final fullIndex = offset + index;
                widgets.add(card(group[index]));
                if (adInsertions.contains(fullIndex + 1)) {
                  widgets.add(const AdBanner(position: 'SEARCH_RESULTS'));
                }
              }
              return widgets;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (near.isNotEmpty) ...[
                  const SectionHeader(
                    'Nearby Sahayaks',
                    trailing: Tag(
                      'Within 1 km',
                      bg: AppColors.successBg,
                      fg: AppColors.success,
                    ),
                  ),
                  ...cardsWithAds(near, 0),
                ],
                if (others.isNotEmpty) ...[
                  const SectionHeader(
                    'All Sahayaks',
                    trailing: Text(
                      'Sorted by distance',
                      style: AppText.caption,
                    ),
                  ),
                  ...cardsWithAds(others, near.length),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
