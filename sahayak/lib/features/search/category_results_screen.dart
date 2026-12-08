import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/auth_prompt.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/marketplace_widgets.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import 'result_filters.dart';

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
  late ResultFilters _filters = widget.initialFilters;

  List<Sahayak> _apply(List<Sahayak> list) => list.where((s) {
    if (_filters.availableNow && !s.isAvailable) return false;
    if (_filters.minRating != null && s.rating < _filters.minRating!) {
      return false;
    }
    if (_filters.maxKm != null && s.distanceKm > _filters.maxKm!) {
      return false;
    }
    if (_filters.maxFee != null && s.visitFee > _filters.maxFee!) {
      return false;
    }
    return true;
  }).toList();

  void _book(Sahayak s) {
    if (ref.read(sessionProvider).isGuest) {
      showAuthPrompt(
        context,
        message: 'Sign in or register to book a Sahayak. You can keep browsing without an account.',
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
    final count = value.valueOrNull?.length;
    final favIds = ref.watch(favouritesProvider).valueOrNull ?? const <String>{};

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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChipPill(
                label: 'All',
                selected: _filters.isEmpty,
                onTap: () => setState(() => _filters = const ResultFilters()),
              ),
              const SizedBox(width: 8),
              FilterChipPill(
                label: 'Available Now',
                icon: Icons.bolt,
                selected: _filters.availableNow,
                onTap: () => setState(
                  () => _filters = _filters.copyWith(
                    availableNow: !_filters.availableNow,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChipPill(
                label: '4.8+ Rated',
                icon: Icons.star_border,
                selected: _filters.minRating == 4.8,
                onTap: () => setState(
                  () => _filters = _filters.copyWith(
                    minRating: 4.8,
                    clearMinRating: _filters.minRating == 4.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChipPill(
                label: '4.5+ Rated',
                icon: Icons.star_border,
                selected: _filters.minRating == 4.5,
                onTap: () => setState(
                  () => _filters = _filters.copyWith(
                    minRating: 4.5,
                    clearMinRating: _filters.minRating == 4.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChipPill(
                label: 'Within 2 km',
                icon: Icons.navigation_outlined,
                selected: _filters.maxKm == 2,
                onTap: () => setState(
                  () => _filters = _filters.copyWith(
                    maxKm: 2,
                    clearMaxKm: _filters.maxKm == 2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChipPill(
                label: 'Under ₹250',
                selected: _filters.maxFee == 250,
                onTap: () => setState(
                  () => _filters = _filters.copyWith(
                    maxFee: 250,
                    clearMaxFee: _filters.maxFee == 250,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AsyncBody<List<Sahayak>>(
          value: value,
          onRetry: () => ref.invalidate(sahayaksProvider(widget.categoryId)),
          isEmpty: (d) => _apply(d).isEmpty,
          emptyTitle: 'No Sahayaks found',
          emptyMessage:
              'No ${categoryName.toLowerCase()} helpers match right now. Try removing a filter.',
          builder: (all) {
            final list = _apply(all);
            final near = list.where((s) => s.distanceKm < 1).toList();
            final others = list.where((s) => s.distanceKm >= 1).toList();
            Widget card(Sahayak s) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SahayakCard(
                sahayak: s,
                isFavourite: favIds.contains(s.id),
                onToggleFavourite: widget.isGuest
                    ? null
                    : () => ref.read(favouritesProvider.notifier).toggle(s.id),
                onOpen: () => context.push('/sahayak/${s.id}'),
                onAction: () => _book(s),
              ),
            );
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
                  for (final s in near) card(s),
                ],
                if (others.isNotEmpty) ...[
                  const SectionHeader(
                    'All Sahayaks',
                    trailing: Text(
                      'Sorted by distance',
                      style: AppText.caption,
                    ),
                  ),
                  for (final s in others) card(s),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
