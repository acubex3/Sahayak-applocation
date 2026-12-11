import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';

/// Guest dashboard: Sahayaks with real customer ratings and the latest review.
class TopRatedSection extends ConsumerWidget {
  const TopRatedSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(sahayaksProvider(null)).valueOrNull ?? const [];
    final rated = list.where((s) => s.reviewCount > 0).toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    if (rated.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top rated Sahayaks', style: AppText.h2),
          const SizedBox(height: 4),
          const Text('Ratings and reviews from real customers.',
              style: AppText.body),
          const SizedBox(height: 10),
          for (final s in rated.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.push('/sahayak/${s.id}'),
                child: SoftCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(s.name,
                                style: AppText.h2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          const Icon(Icons.star,
                              size: 18, color: AppColors.accent),
                          const SizedBox(width: 3),
                          Text(
                              '${s.rating.toStringAsFixed(1)} (${s.reviewCount})',
                              style: AppText.caption),
                        ],
                      ),
                      Text(s.title, style: AppText.caption),
                      if (s.reviews.isNotEmpty &&
                          s.reviews.first.text.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('"${s.reviews.first.text}"',
                            style: AppText.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis),
                        Text('- ${s.reviews.first.author}',
                            style: AppText.caption),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
