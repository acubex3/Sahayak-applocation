import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/category_style.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/marketplace_widgets.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'result_filters.dart';

/// Flipkart-inspired clean search experience adapted to SAHAYAK's green/white
/// marketplace design: back arrow, clear button, recent searches, live
/// partial-word suggestions with category thumbnails, and paginated categories.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    required this.basePath,
    required this.isGuest,
  });
  final String basePath;
  final bool isGuest;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();
  final _focusNode = FocusNode();
  ResultFilters _filters = const ResultFilters();

  @override
  void dispose() {
    _query.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openCategory(ServiceCategory c) {
    ref.read(recentSearchesProvider.notifier).add(c.name);
    context.push('${widget.basePath}/category/${c.id}', extra: _filters);
  }

  void _openSahayak(Sahayak s) {
    ref.read(recentSearchesProvider.notifier).add(s.name);
    context.push('/sahayak/${s.id}');
  }

  void _openFiltersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Filter Sahayaks', style: AppText.h2),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available Now', style: AppText.title),
                  value: _filters.availableNow,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) {
                    setModalState(() {});
                    setState(
                      () => _filters = _filters.copyWith(availableNow: v),
                    );
                  },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('4.5+ Star Rated', style: AppText.title),
                  value: _filters.minRating == 4.5,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) {
                    setModalState(() {});
                    setState(
                      () => _filters = _filters.copyWith(
                        minRating: v ? 4.5 : null,
                        clearMinRating: !v,
                      ),
                    );
                  },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Within 2 km', style: AppText.title),
                  value: _filters.maxKm == 2,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) {
                    setModalState(() {});
                    setState(
                      () => _filters = _filters.copyWith(
                        maxKm: v ? 2 : null,
                        clearMaxKm: !v,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Apply Filters',
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pagedCategories = ref.watch(paginatedCategoriesProvider);
    final categories = ref.watch(categoriesProvider);
    final sahayaks = ref.watch(sahayaksProvider(null));
    final allCategories = categories.valueOrNull ?? const [];
    final allSahayaks = sahayaks.valueOrNull ?? const [];
    final recent = ref.watch(recentSearchesProvider);
    final q = _query.text.trim().toLowerCase();

    // Dynamic partial-word matching across categories, services/rates, and Sahayaks
    final matchedCategories = q.isEmpty
        ? <ServiceCategory>[]
        : allCategories
            .where(
              (c) =>
                  c.isActive &&
                  (c.name.toLowerCase().contains(q) ||
                      c.description.toLowerCase().contains(q)),
            )
            .toList();

    final matchedSahayaks = q.isEmpty
        ? <Sahayak>[]
        : allSahayaks.where((s) {
            final hay = [
              s.name,
              s.title,
              s.shortTitle,
              ...s.skills,
              ...s.rates.map((r) => r.name),
            ].join(' ').toLowerCase();
            return hay.contains(q);
          }).toList();

    final hasQuery = q.isNotEmpty;
    final noSuggestions =
        hasQuery && matchedCategories.isEmpty && matchedSahayaks.isEmpty;

    return ScrollPage(
      onRefresh: () async {
        ref.invalidate(paginatedCategoriesProvider);
        ref.invalidate(categoriesProvider);
        ref.invalidate(sahayaksProvider(null));
      },
      children: [
        if (widget.isGuest) ...[
          const HomeTopBar(),
          const SizedBox(height: 12),
        ],
        // Flipkart-inspired top search bar with back arrow and clear button
        Row(
          children: [
            if (context.canPop()) ...[
              CircleIconButton(
                icon: Icons.arrow_back,
                size: 42,
                semanticLabel: 'Back',
                onTap: () => context.pop(),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: AppTextField(
                hint: 'Search electrician, AC repair, plumber...',
                icon: Icons.search,
                controller: _query,
                focusNode: _focusNode,
                onChanged: (_) => setState(() {}),
                onSubmitted: (val) {
                  if (val.trim().isNotEmpty) {
                    ref.read(recentSearchesProvider.notifier).add(val.trim());
                  }
                },
                suffix: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
            ),
            if (!widget.isGuest) ...[
              const SizedBox(width: 8),
              CircleIconButton(
                icon: Icons.tune,
                size: 44,
                semanticLabel: 'Filters',
                onTap: _openFiltersSheet,
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (!widget.isGuest) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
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
                  label: '4.5+ Rated',
                  icon: Icons.star_border,
                  selected: _filters.minRating == 4.5,
                  onTap: () => setState(
                    () => _filters = _filters.copyWith(
                      minRating: _filters.minRating == 4.5 ? null : 4.5,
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
                      maxKm: _filters.maxKm == 2 ? null : 2,
                      clearMaxKm: _filters.maxKm == 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Recent searches when input is empty
        if (!hasQuery && recent.isNotEmpty) ...[
          SectionHeader(
            'Recent Searches',
            action: 'Clear',
            onAction: () => ref.read(recentSearchesProvider.notifier).clear(),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final term in recent)
                FilterChipPill(
                  label: term,
                  icon: Icons.history,
                  selected: false,
                  onTap: () {
                    _query.text = term;
                    setState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],

        // Dynamic live suggestions while typing
        if (hasQuery) ...[
          const SectionHeader('Suggestions'),
          if ((categories.hasError && !categories.hasValue) ||
              (sahayaks.hasError && !sahayaks.hasValue))
            ErrorState(
              error: categories.hasError && !categories.hasValue
                  ? categories.error!
                  : sahayaks.error!,
              onRetry: () {
                ref.invalidate(categoriesProvider);
                ref.invalidate(sahayaksProvider(null));
              },
            )
          else if ((categories.isLoading && !categories.hasValue) ||
              (sahayaks.isLoading && !sahayaks.hasValue))
            const Center(child: CircularProgressIndicator())
          else if (noSuggestions)
            const EmptyState(
              icon: Icons.search_off,
              title: 'No matching services or Sahayaks',
              message:
                  'Try searching for "electrician", "cleaner", "inverter", or a Sahayak name.',
            )
          else ...[
            for (final c in matchedCategories)
              _SuggestionTile(
                icon: c.icon,
                tint: CategoryStyle.of(c.id).tint,
                iconColor: CategoryStyle.of(c.id).color,
                title: c.name,
                subtitle: 'Service Category',
                onTap: () => _openCategory(c),
              ),
            for (final s in matchedSahayaks)
              _SuggestionTile(
                icon: Icons.person_outline,
                tint: AppColors.chip,
                iconColor: AppColors.primary,
                title: s.name,
                subtitle: '${s.title} · ${s.rating} ★ · ${s.distanceLabel}',
                onTap: () => _openSahayak(s),
              ),
          ],
        ] else ...[
          const SectionHeader('All Categories'),
          AsyncBody<CategoryPageState>(
            value: pagedCategories,
            onRetry: () => ref.invalidate(paginatedCategoriesProvider),
            skeletonCount: 4,
            skeletonHeight: 90,
            isEmpty: (d) => d.items.isEmpty,
            emptyTitle: 'No service categories available',
            emptyMessage: 'Please check back shortly.',
            builder: (page) => Column(
              children: [
                CategoryGrid(categories: page.items, onTap: _openCategory),
                if (page.hasMore) ...[
                  const SizedBox(height: 12),
                  AppButton(
                    label: page.loadingMore
                        ? 'Loading...'
                        : 'Load More Categories',
                    variant: AppButtonVariant.outline,
                    onPressed: page.loadingMore
                        ? null
                        : () => runUserAction(
                            context,
                            () => ref
                                .read(paginatedCategoriesProvider.notifier)
                                .loadMore()),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SoftCard(
        radius: AppRadius.md,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title,
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const Icon(Icons.north_west, size: 16, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
