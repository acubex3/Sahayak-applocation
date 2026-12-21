import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/auth_prompt.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import 'work_gallery.dart';

String _lastSeenLabel(DateTime lastSeen) {
  final diff = DateTime.now().difference(lastSeen);
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'yesterday';
  return '${diff.inDays}d ago';
}

class SahayakDetailsScreen extends ConsumerStatefulWidget {
  const SahayakDetailsScreen({super.key, required this.sahayakId});
  final String sahayakId;

  @override
  ConsumerState<SahayakDetailsScreen> createState() =>
      _SahayakDetailsScreenState();
}

class _SahayakDetailsScreenState extends ConsumerState<SahayakDetailsScreen> {
  int _rate = 0;

  void _book(Sahayak s) {
    if (ref.read(sessionProvider).isGuest) {
      showAuthPrompt(
        context,
        message:
            'Sign in or register to book a Sahayak. You can keep browsing without an account.',
      );
    } else {
      context.push('/book/${s.id}?rate=$_rate');
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(sahayakProvider(widget.sahayakId));
    final sahayak = value.valueOrNull;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: PageHeader(
                title: 'Sahayak Details',
                trailing: Consumer(
                  builder: (context, ref, _) {
                    final isFav = (ref.watch(favouritesProvider).valueOrNull ??
                            const <String>{})
                        .contains(widget.sahayakId);
                    return CircleIconButton(
                      icon: isFav ? Icons.favorite : Icons.favorite_border,
                      fg: isFav ? AppColors.error : AppColors.text,
                      semanticLabel: isFav
                          ? 'Remove from favourites'
                          : 'Add to favourites',
                      onTap: () {
                        if (ref.read(sessionProvider).isGuest) {
                          showAuthPrompt(
                            context,
                            message:
                                'Sign in to save Sahayaks to your favourites.',
                          );
                          return;
                        }
                        runUserAction(
                          context,
                          () => ref
                              .read(favouritesProvider.notifier)
                              .toggle(widget.sahayakId),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  AsyncBody<Sahayak>(
                    value: value,
                    onRetry: () =>
                        ref.invalidate(sahayakProvider(widget.sahayakId)),
                    skeletonCount: 4,
                    skeletonHeight: 110,
                    builder: (s) => _Body(
                      sahayak: s,
                      selectedRate: _rate,
                      onRate: (i) => setState(() => _rate = i),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: sahayak == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sahayak.rates.isEmpty
                              ? 'No services available'
                              : 'Service price',
                          style: AppText.caption,
                        ),
                        if (sahayak.rates.isNotEmpty)
                          Text(
                            rupees(
                              sahayak
                                  .rates[
                                      _rate.clamp(0, sahayak.rates.length - 1)]
                                  .price,
                            ),
                            style: AppText.mono(size: 18),
                          ),
                      ],
                    ),
                    const Spacer(),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 150,
                      child: AppButton(
                        label: 'Book Sahayak',
                        height: 46,
                        onPressed: () => sahayak.rates.isEmpty
                            ? showToast(
                                context,
                                '${sahayak.name} has no approved service price yet. Please check back soon.',
                              )
                            : _book(sahayak),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.sahayak,
    required this.selectedRate,
    required this.onRate,
  });
  final Sahayak sahayak;
  final int selectedRate;
  final ValueChanged<int> onRate;

  Widget _stat(String top, String bottom, {Color? color}) => Expanded(
        child: Column(
          children: [
            Text(
              top,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color ?? AppColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(bottom, style: AppText.caption),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = sahayak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SoftCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  AvatarCircle(name: s.name, size: 64, photoPath: s.photoPath),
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
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (s.verified) ...[
                              const SizedBox(width: 5),
                              const VerifiedTick(size: 16),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${s.title} · ${s.experienceYears} yrs exp',
                          style: AppText.body,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 13,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${s.rating} (${s.reviewCount}) · ${s.distanceLabel}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: s.online
                                    ? AppColors.success
                                    : AppColors.muted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              s.online
                                  ? 'Online'
                                  : s.lastSeenAt == null
                                      ? 'Availability unknown'
                                      : 'Last seen ${_lastSeenLabel(s.lastSeenAt!)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: s.online
                                    ? AppColors.success
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                children: [
                  _stat('${s.jobsDone}', 'Work completed'),
                  _stat('Verified', 'ID checked', color: AppColors.success),
                ],
              ),
            ],
          ),
        ),
        const SectionHeader('About & Skills'),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.about.isEmpty
                    ? '${s.name} offers ${s.title.toLowerCase()} services.'
                    : s.about,
                style: AppText.body.copyWith(color: AppColors.text),
              ),
              if (s.skills.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final k in s.skills) Tag(k)],
                ),
              ],
            ],
          ),
        ),
        if (s.media.isNotEmpty) ...[
          SectionHeader(
            'Previous Work',
            trailing: Text('${s.media.length} items', style: AppText.caption),
          ),
          WorkGallery(media: s.media),
        ],
        const SectionHeader('Transparent Rates'),
        if (s.rates.isEmpty)
          const Text(
            'No approved service prices yet. Please check back later.',
            style: AppText.caption,
          ),
        for (var i = 0; i < s.rates.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              button: true,
              selected: i == selectedRate,
              label: '${s.rates[i].name}, ${rupees(s.rates[i].price)}',
              child: SoftCard(
                radius: AppRadius.md,
                color: i == selectedRate ? AppColors.chip : Colors.white,
                borderColor:
                    i == selectedRate ? AppColors.primary : AppColors.border,
                onTap: () => onRate(i),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.rates[i].name, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(s.rates[i].description, style: AppText.caption),
                        ],
                      ),
                    ),
                    Text(
                      rupees(s.rates[i].price),
                      style: AppText.mono(size: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
        _ReviewsSection(sahayak: s),
      ],
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  const _ReviewsSection({required this.sahayak});

  final Sahayak sahayak;

  @override
  Widget build(BuildContext context) {
    final reviews = sahayak.reviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Recent Reviews',
          trailing:
              Text('${sahayak.reviewCount} reviews', style: AppText.caption),
        ),
        if (reviews.isNotEmpty || sahayak.reviewCount > 0) ...[
          _RatingSummary(
            average: sahayak.rating,
            reviewCount: sahayak.reviewCount,
            reviews: reviews,
          ),
          if (reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Reviews are unavailable right now.',
                style: AppText.caption,
              ),
            )
          else ...[
            for (final review in reviews.take(3)) ...[
              _ReviewItem(review: review),
              const Divider(height: 20, color: AppColors.border),
            ],
            if (reviews.length > 3)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _AllReviewsScreen(sahayak: sahayak),
                    ),
                  ),
                  child: const Text('See all reviews'),
                ),
              ),
          ],
        ] else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No reviews yet', style: AppText.caption),
          ),
      ],
    );
  }
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({
    required this.average,
    required this.reviewCount,
    required this.reviews,
  });

  final double average;
  final int reviewCount;
  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    final counts = [
      for (var stars = 5; stars >= 1; stars--)
        reviews.where((review) => review.rating.round() == stars).length,
    ];
    final maxCount =
        counts.fold<int>(0, (max, count) => count > max ? count : max);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            children: [
              Text(
                average.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 36,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              _ReviewStars(rating: average, size: 17),
              const SizedBox(height: 2),
              Text('$reviewCount reviews', style: AppText.caption),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var index = 0; index < counts.length; index++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          child: Text(
                            '${5 - index}',
                            style: AppText.caption,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              minHeight: 6,
                              value:
                                  maxCount == 0 ? 0 : counts[index] / maxCount,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 22,
                          child: Text(
                            '${counts[index]}',
                            style: AppText.caption,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewStars extends StatelessWidget {
  const _ReviewStars({required this.rating, this.size = 14});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: L10n.tr('Rated ${rating.toStringAsFixed(1)} out of 5 stars'),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  rating >= star
                      ? Icons.star
                      : rating >= star - 0.5
                          ? Icons.star_half
                          : Icons.star_border,
                  size: size,
                  color:
                      rating >= star - 0.5 ? AppColors.accent : AppColors.muted,
                ),
            ],
          ),
        ),
      );
}

class _ReviewItem extends StatefulWidget {
  const _ReviewItem({required this.review});

  final Review review;

  @override
  State<_ReviewItem> createState() => _ReviewItemState();
}

class _ReviewItemState extends State<_ReviewItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final comment = review.text.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.successBg,
                child: Text(
                  review.author.trim().isEmpty
                      ? '?'
                      : review.author.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  review.author,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              _ReviewStars(rating: review.rating),
              Text(review.when, style: AppText.caption),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final textPainter = TextPainter(
                  text: TextSpan(text: comment, style: AppText.body),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  maxLines: 4,
                )..layout(maxWidth: constraints.maxWidth);
                final isLong = textPainter.didExceedMaxLines;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment,
                      maxLines: _expanded ? null : 4,
                      overflow: _expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: AppText.body,
                    ),
                    if (isLong)
                      TextButton(
                        onPressed: () => setState(() => _expanded = !_expanded),
                        child: Text(_expanded ? 'Read less' : 'Read more'),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _AllReviewsScreen extends StatelessWidget {
  const _AllReviewsScreen({required this.sahayak});

  final Sahayak sahayak;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('See all reviews')),
        body: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: sahayak.reviews.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return _RatingSummary(
                average: sahayak.rating,
                reviewCount: sahayak.reviewCount,
                reviews: sahayak.reviews,
              );
            }
            return Column(
              children: [
                _ReviewItem(review: sahayak.reviews[index - 1]),
                if (index < sahayak.reviews.length)
                  const Divider(height: 20, color: AppColors.border),
              ],
            );
          },
        ),
      );
}
