import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../app/config/app_config.dart';
import '../../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'category_style.dart';
import 'common.dart';

// ----------------------------------------------------------- Promo banner

class BannerSlide {
  const BannerSlide(this.tag, this.titleLight, this.titleWhite, this.subtitle);
  final String tag;
  final String titleLight;
  final String titleWhite;
  final String subtitle;
}

const List<BannerSlide> kBannerSlides = [
  BannerSlide(
    'Live Helper Map',
    'Find helpers',
    'on the live map',
    'Spot active plumbers, electricians, and errands near your street.',
  ),
  BannerSlide(
    'Verified Sahayaks',
    'Trusted help',
    'at your doorstep',
    'Every Sahayak is identity-checked and rated by real customers.',
  ),
  BannerSlide(
    'Transparent Rates',
    'Know the price',
    'before you book',
    'See service prices up front and pay the Sahayak directly.',
  ),
];

class PromoBanner extends StatefulWidget {
  const PromoBanner({super.key, this.slides = kBannerSlides});
  final List<BannerSlide> slides;

  @override
  State<PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<PromoBanner> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_controller.hasClients) return;
      final next = (_page + 1) % widget.slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return Container(
      height: 180 + (textScale - 1) * 300,
      decoration: BoxDecoration(
        gradient: AppColors.bannerGradient,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(
            right: 14,
            top: 12,
            child: Icon(Icons.location_on, color: AppColors.accent, size: 22),
          ),
          Positioned(
            right: 40,
            bottom: 14,
            child: Icon(
              Icons.location_on,
              color: Colors.white.withValues(alpha: 0.12),
              size: 34,
            ),
          ),
          PageView.builder(
            controller: _controller,
            itemCount: widget.slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final s = widget.slides[i];
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        s.tag,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.titleLight,
                      style: const TextStyle(
                        fontSize: 21,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.bannerTitle,
                      ),
                    ),
                    Text(
                      s.titleWhite,
                      style: const TextStyle(
                        fontSize: 21,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.35,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          // Centered indicators: white with transparency, active one is solid.
          // A faint dark pill keeps them visible on any banner colour.
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.slides.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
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

// ---------------------------------------------------------------- Ad card

/// Placeholder ad card matching the "Google Ads" card in the designs.
/// Swap for a real AdMob native ad widget when ads are enabled.
typedef MetaAdBuilder = Widget? Function(
  BuildContext context,
  String placementId,
  Widget fallback,
);

final metaAdBuilderProvider = Provider<MetaAdBuilder?>((ref) => null);

class MetaAdSlot extends ConsumerWidget {
  const MetaAdSlot({
    super.key,
    required this.placementId,
    required this.fallback,
    this.builder,
  });

  final String placementId;
  final Widget fallback;
  final MetaAdBuilder? builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<int>(
      valueListenable: AppConfig.runtimeConfigRevision,
      builder: (context, _, __) {
        final buildAd = AppConfig.adProvider == 'ADMOB' &&
                AppConfig.isAdPlacementEnabled('native')
            ? builder ?? ref.watch(metaAdBuilderProvider)
            : null;
        return buildAd?.call(context, placementId, fallback) ?? fallback;
      },
    );
  }
}

class AdCard extends StatelessWidget {
  const AdCard({
    super.key,
    required this.title,
    required this.body,
    required this.domain,
    required this.icon,
  });

  final String title;
  final String body;
  final String domain;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Tag('AD'),
              SizedBox(width: 6),
              Text('Google Ads', style: AppText.caption),
              Spacer(),
              Icon(Icons.info_outline, size: 14, color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.title.copyWith(fontSize: 14)),
                    const SizedBox(height: 3),
                    Text(body, style: AppText.body.copyWith(fontSize: 11)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  domain,
                  style: AppText.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Material(
                color: AppColors.chip,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => showComingSoon(context, 'Ad links'),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Learn More',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.open_in_new, size: 11),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ Category UI

class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, required this.onTap});
  final ServiceCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(category.id);
    return Semantics(
      button: true,
      label: category.name,
      child: SoftCard(
        radius: AppRadius.md,
        borderColor: style.tint,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: style.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(category.icon, size: 18, color: style.color),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    required this.categories,
    required this.onTap,
  });
  final List<ServiceCategory> categories;
  final ValueChanged<ServiceCategory> onTap;

  @override
  Widget build(BuildContext context) {
    // Tile height follows the user's font scale so labels never overflow.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 130,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 92 * scale,
      ),
      itemBuilder: (_, i) => CategoryTile(
        category: categories[i],
        onTap: () => onTap(categories[i]),
      ),
    );
  }
}

// ---------------------------------------------------------- Provider cards

/// Compact row used on the user home screen ("Nearby Sahayaks").
String _presenceTime(DateTime lastSeen) {
  final diff = DateTime.now().difference(lastSeen);
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'yesterday';
  return '${diff.inDays}d ago';
}

class NearbySahayakRow extends StatelessWidget {
  const NearbySahayakRow({
    super.key,
    required this.sahayak,
    required this.onOpen,
    required this.onBook,
  });
  final Sahayak sahayak;
  final VoidCallback onOpen;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(10),
      radius: AppRadius.md,
      onTap: onOpen,
      child: Row(
        children: [
          AvatarCircle(
              name: sahayak.name, size: 44, photoPath: sahayak.photoPath),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        sahayak.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title.copyWith(fontSize: 13.5),
                      ),
                    ),
                    if (sahayak.verified) ...[
                      const SizedBox(width: 4),
                      const VerifiedTick(),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${sahayak.shortTitle} · ${sahayak.rating} ★ · ${sahayak.distanceLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  sahayak.online
                      ? 'Online'
                      : sahayak.lastSeenAt == null
                          ? 'Last seen recently'
                          : 'Last seen ${_presenceTime(sahayak.lastSeenAt!)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: sahayak.online ? AppColors.success : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppButton(
            label: 'Book',
            expand: false,
            height: 38,
            onPressed: onBook,
          ),
        ],
      ),
    );
  }
}

/// Full provider card used on the category results screen.
class SahayakCard extends StatelessWidget {
  const SahayakCard({
    super.key,
    required this.sahayak,
    required this.onOpen,
    required this.onAction,
    this.isFavourite = false,
    this.onToggleFavourite,
  });
  final Sahayak sahayak;
  final VoidCallback onOpen;
  final VoidCallback onAction;
  final bool isFavourite;
  final VoidCallback? onToggleFavourite;

  @override
  Widget build(BuildContext context) {
    final available = sahayak.isAvailable;
    return SoftCard(
      padding: const EdgeInsets.all(12),
      onTap: onOpen,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AvatarCircle(
                  name: sahayak.name, size: 46, photoPath: sahayak.photoPath),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            sahayak.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title.copyWith(fontSize: 14),
                          ),
                        ),
                        if (sahayak.verified) ...[
                          const SizedBox(width: 4),
                          const VerifiedTick(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${sahayak.experienceYears} yrs exp · ${sahayak.distanceLabel} · ${sahayak.rating} ★ (${sahayak.reviewCount})',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sahayak.online
                          ? 'Online'
                          : sahayak.lastSeenAt == null
                              ? 'Availability unknown'
                              : 'Last seen ${_presenceTime(sahayak.lastSeenAt!)}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: sahayak.online
                            ? AppColors.success
                            : AppColors.muted,
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  available
                      ? const Tag(
                          'Available',
                          bg: AppColors.successBg,
                          fg: AppColors.success,
                        )
                      : Tag(
                          'Busy · ${sahayak.busyUntil ?? ''}'.trim(),
                          bg: AppColors.chip,
                          fg: AppColors.muted,
                        ),
                  if (onToggleFavourite != null) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: onToggleFavourite,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          isFavourite ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color:
                              isFavourite ? AppColors.error : AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              Text(
                sahayak.visitFee == 0
                    ? 'No visit fee'
                    : '${rupees(sahayak.visitFee)} / visit',
                style: AppText.caption,
              ),
              const Spacer(),
              SizedBox(
                width: 112,
                child: AppButton(
                  label: available ? 'Book' : 'Schedule',
                  variant: available
                      ? AppButtonVariant.primary
                      : AppButtonVariant.outline,
                  height: 40,
                  onPressed: onAction,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
