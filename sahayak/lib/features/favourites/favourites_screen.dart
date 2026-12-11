import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouritesProvider);
    final sahayaksAsync = ref.watch(sahayaksProvider(null));

    return Scaffold(
      body: ScrollPage(
        onRefresh: () async => ref.invalidate(sahayaksProvider(null)),
        children: [
          const PageHeader(
            title: 'Favourite Sahayaks',
            subtitle: 'Saved professionals for quick booking',
          ),
          const SizedBox(height: 12),
          AsyncBody<Set<String>>(
            value: favourites,
            onRetry: () => ref.invalidate(favouritesProvider),
            builder: (favIds) => AsyncBody<List<Sahayak>>(
              value: sahayaksAsync,
              onRetry: () => ref.invalidate(sahayaksProvider(null)),
              isEmpty: (all) => all.where((s) => favIds.contains(s.id)).isEmpty,
              emptyIcon: Icons.favorite_border,
              emptyTitle: 'No Favourite Sahayaks Yet',
              emptyMessage:
                  'Tap the heart icon on any Sahayak profile or listing to save them here across your devices.',
              builder: (all) {
                final saved = all.where((s) => favIds.contains(s.id)).toList();
                return Column(
                  children: [
                    for (final s in saved)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SoftCard(
                          onTap: () => context.push('/sahayak/${s.id}'),
                          child: Row(
                            children: [
                              AvatarCircle(
                                name: s.name,
                                size: 50,
                                photoPath: s.photoPath,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            s.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppText.title.copyWith(
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        if (s.verified) ...[
                                          const SizedBox(width: 4),
                                          const VerifiedTick(),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.shortTitle} · ${s.rating} ★ (${s.reviewCount})',
                                      style: AppText.caption,
                                    ),
                                    const SizedBox(height: 4),
                                    Tag(
                                      s.isAvailable
                                          ? 'Available'
                                          : 'Busy · ${s.busyUntil ?? 'Later'}',
                                      bg: s.isAvailable
                                          ? AppColors.successBg
                                          : AppColors.chip,
                                      fg: s.isAvailable
                                          ? AppColors.success
                                          : AppColors.muted,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove from favourites',
                                icon: const Icon(
                                  Icons.favorite,
                                  color: AppColors.error,
                                ),
                                onPressed: () => runUserAction(
                                  context,
                                  () => ref
                                      .read(favouritesProvider.notifier)
                                      .toggle(s.id),
                                  success: '${s.name} removed from favourites.',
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
          ),
        ],
      ),
    );
  }
}
