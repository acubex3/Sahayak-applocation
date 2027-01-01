import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config/app_config.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart'
    show HomeBannerTargeting, homeBannersProvider;
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'category_style.dart';
import 'common.dart';

// ----------------------------------------------------------- Promo banner

class BannerSlide {
  const BannerSlide(
    this.tag,
    this.titleLight,
    this.titleWhite,
    this.subtitle, {
    this.config,
  });
  final String tag;
  final String titleLight;
  final String titleWhite;
  final String subtitle;
  final HomeBannerConfig? config;

  factory BannerSlide.fromConfig(HomeBannerConfig config) => BannerSlide(
    config.tagText ?? '',
    config.headlineLine1,
    config.headlineLine2 ?? '',
    config.subtitle ?? '',
    config: config,
  );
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
    'Sahayak profiles include verification and customer ratings.',
  ),
  BannerSlide(
    'Transparent Rates',
    'Know the price',
    'before you book',
    'See service prices up front and pay the Sahayak directly.',
  ),
];

const _curatedBannerFonts = {
  'Roboto',
  'Open Sans',
  'Lato',
  'Poppins',
  'Montserrat',
};

class PromoBanner extends ConsumerStatefulWidget {
  const PromoBanner({
    super.key,
    this.slides,
    this.targeting = const (newUser: false, city: null, area: null),
  });

  final List<BannerSlide>? slides;
  final HomeBannerTargeting targeting;

  @override
  ConsumerState<PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends ConsumerState<PromoBanner>
    with WidgetsBindingObserver {
  final PageController _controller = PageController();
  Timer? _timer;
  int _page = 0;
  int _timerInterval = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer(5);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref.read(homeBannersProvider(widget.targeting).notifier).refresh(),
      );
    }
  }

  void _startTimer(int seconds) {
    if (_timerInterval == seconds) return;
    _timer?.cancel();
    _timerInterval = seconds;
    _timer = Timer.periodic(Duration(seconds: seconds), (_) {
      final current = ref
          .read(homeBannersProvider(widget.targeting))
          .valueOrNull;
      final slides = current == null || current.isEmpty
          ? widget.slides ?? kBannerSlides
          : current.map(BannerSlide.fromConfig).toList();
      if (slides.length < 2 || !_controller.hasClients) return;
      final animation =
          slides[_page.clamp(0, slides.length - 1)].config?.animationConfig ??
          const <String, dynamic>{};
      if (animation['autoplay'] == false) return;
      final loop = animation['loop'] != false;
      if (!loop && _page >= slides.length - 1) return;
      final next = (_page + 1) % slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remote =
        ref.watch(homeBannersProvider(widget.targeting)).valueOrNull ??
        const [];
    final slides = remote.isNotEmpty
        ? remote.map(BannerSlide.fromConfig).toList()
        : widget.slides ?? kBannerSlides;
    if (_page >= slides.length) {
      _page = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) _controller.jumpToPage(0);
      });
    }
    final currentAnimation =
        slides[_page.clamp(0, slides.length - 1)].config?.animationConfig ??
        const <String, dynamic>{};
    final interval = currentAnimation['intervalSeconds'];
    _startTimer(interval is num ? interval.toInt().clamp(2, 60) : 5);
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return Container(
      height: 180 + (textScale - 1) * 300,
      decoration: BoxDecoration(
        color: _backgroundColor(slides[_page.clamp(0, slides.length - 1)]),
        gradient: _backgroundGradient(
          slides[_page.clamp(0, slides.length - 1)],
        ),
        borderRadius: BorderRadius.circular(
          _radius(slides[_page.clamp(0, slides.length - 1)]),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (_resolveImageUrl(
                slides[_page.clamp(0, slides.length - 1)]
                        .config
                        ?.backgroundImageUrl ??
                    '',
              )
              case final imageUrl when imageUrl.isNotEmpty)
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: _resolveImageUrl(imageUrl),
                fit: _imageFit(slides[_page.clamp(0, slides.length - 1)]),
                placeholder: (_, __) =>
                    const ColoredBox(color: Colors.transparent),
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          if (slides[_page.clamp(0, slides.length - 1)].config != null)
            Positioned.fill(
              child: ColoredBox(
                color: _overlayColor(slides[_page.clamp(0, slides.length - 1)]),
              ),
            ),
          if (_foregroundImage(slides[_page.clamp(0, slides.length - 1)])
              case final foreground when foreground != null)
            foreground,
          ..._decorativeIcons(slides[_page.clamp(0, slides.length - 1)]),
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
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final slide = slides[i];
              final fade =
                  slide.config?.animationConfig['transition'] == 'fade';
              final hasForeground = _resolveImageUrl(
                slide.config?.foregroundImageUrl ?? '',
              ).isNotEmpty;
              return AnimatedOpacity(
                opacity: !fade || i == _page ? 1 : 0,
                duration: const Duration(milliseconds: 350),
                child: InkWell(
                  onTap: slide.config == null
                      ? null
                      : () => _openBanner(context, slide.config!),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      14,
                      hasForeground ? 120 : 16,
                      30,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (slide.tag.isNotEmpty) ...[
                          _entryAnimation(
                            slide,
                            'tag',
                            Text(
                              slide.tag,
                              textAlign: _textAlignment(slide, 'tag'),
                              style: _textStyle(
                                slide,
                                'tag',
                                const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        _entryAnimation(
                          slide,
                          'headlineLine1',
                          Text(
                            slide.titleLight,
                            textAlign: _textAlignment(slide, 'headlineLine1'),
                            style: _textStyle(
                              slide,
                              'headlineLine1',
                              const TextStyle(
                                fontSize: 21,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.bannerTitle,
                              ),
                            ),
                          ),
                        ),
                        if (slide.titleWhite.isNotEmpty)
                          _entryAnimation(
                            slide,
                            'headlineLine2',
                            Text(
                              slide.titleWhite,
                              textAlign: _textAlignment(slide, 'headlineLine2'),
                              style: _textStyle(
                                slide,
                                'headlineLine2',
                                const TextStyle(
                                  fontSize: 21,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        if (slide.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          _entryAnimation(
                            slide,
                            'subtitle',
                            Text(
                              slide.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: _textAlignment(slide, 'subtitle'),
                              style: _textStyle(
                                slide,
                                'subtitle',
                                const TextStyle(
                                  fontSize: 10.5,
                                  height: 1.35,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (slide.config?.buttonText case final buttonText?)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: _entryAnimation(
                              slide,
                              'button',
                              Text(
                                buttonText,
                                textAlign: _textAlignment(slide, 'button'),
                                style: _textStyle(
                                  slide,
                                  'button',
                                  const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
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
            child: currentAnimation['showDots'] == false
                ? const SizedBox.shrink()
                : Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < slides.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _page ? 18 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == _page
                                    ? _indicatorColor(
                                        currentAnimation,
                                        'activeDotColor',
                                        Colors.white,
                                      )
                                    : _indicatorColor(
                                        currentAnimation,
                                        'inactiveDotColor',
                                        Colors.white.withValues(alpha: 0.45),
                                      ),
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

  double _radius(BannerSlide slide) {
    final value = slide.config?.styleConfig['cornerRadius'];
    if (value is! num) return 16;
    return value.toDouble().clamp(12, 16);
  }

  Widget? _foregroundImage(BannerSlide slide) {
    final config = slide.config;
    final url = _resolveImageUrl(config?.foregroundImageUrl ?? '');
    if (config == null || url.isEmpty) return null;
    final raw = config.styleConfig['foreground'];
    final settings = raw is Map ? raw : const <String, dynamic>{};
    final x = _boundedNumber(settings['alignmentX'], 0.84, -1, 1);
    final y = _boundedNumber(settings['alignmentY'], 0.45, -1, 1);
    final width = _boundedNumber(settings['width'], 112, 24, 240);
    final height = _boundedNumber(settings['height'], 132, 24, 240);
    final opacity = _boundedNumber(settings['opacity'], 1, 0, 1);
    return Positioned.fill(
      child: Align(
        alignment: Alignment(x, y),
        child: IgnorePointer(
          child: _entryAnimation(
            slide,
            'image',
            Opacity(
              opacity: opacity,
              child: CachedNetworkImage(
                imageUrl: url,
                width: width,
                height: height,
                fit: BoxFit.contain,
                placeholder: (_, __) => SizedBox(
                  width: width,
                  height: height,
                  child: const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _decorativeIcons(BannerSlide slide) {
    final raw = slide.config?.styleConfig['decorativeIcons'];
    if (raw is! List) return const [];
    final widgets = <Widget>[];
    for (final item in raw.take(12)) {
      if (item is! Map) continue;
      final icon = _bannerIcon(item['icon']);
      if (icon == null) continue;
      final alignment = Alignment(
        _boundedNumber(item['alignmentX'], 0, -1, 1),
        _boundedNumber(item['alignmentY'], 0, -1, 1),
      );
      widgets.add(
        Positioned.fill(
          child: Align(
            alignment: alignment,
            child: IgnorePointer(
              child: Opacity(
                opacity: _boundedNumber(item['opacity'], 0.25, 0, 1),
                child: Icon(
                  icon,
                  size: _boundedNumber(item['size'], 24, 8, 96),
                  color: _parseColor(item['color']) ?? Colors.white,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  IconData? _bannerIcon(Object? value) => switch (value) {
    'location' => Icons.location_on,
    'verified' => Icons.verified,
    'star' => Icons.star,
    'bolt' => Icons.bolt,
    'home' => Icons.home,
    'tools' => Icons.handyman,
    'cleaning' => Icons.cleaning_services,
    'water' => Icons.water_drop,
    'electric' => Icons.electric_bolt,
    'check' => Icons.check_circle,
    _ => null,
  };

  Widget _entryAnimation(BannerSlide slide, String key, Widget child) {
    final raw = slide.config?.animationConfig['entry'];
    if (raw is! Map) return child;
    final specific = raw[key];
    final settings = specific is Map ? specific : raw;
    final type = settings['type'];
    if (type == null || type == 'none') return child;
    final duration = _boundedNumber(
      settings['durationMs'],
      350,
      50,
      5000,
    ).round();
    final delay = _boundedNumber(settings['delayMs'], 0, 0, 5000).round();
    final total = duration + delay;
    final delayFraction = delay / total;
    final curve = _curve(settings['curve']);
    return TweenAnimationBuilder<double>(
      key: ValueKey('${_page}_${slide.config?.version}_$key'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, value, animatedChild) {
        final progress = value <= delayFraction
            ? 0.0
            : curve.transform(
                ((value - delayFraction) / (1 - delayFraction)).clamp(0, 1),
              );
        final offset = switch (type) {
          'slideUp' => Offset(0, (1 - progress) * 0.25),
          'slideDown' => Offset(0, (progress - 1) * 0.25),
          'slideLeft' => Offset((1 - progress) * 0.25, 0),
          'slideRight' => Offset((progress - 1) * 0.25, 0),
          _ => Offset.zero,
        };
        final scale = type == 'zoom' || type == 'bounce'
            ? 0.7 +
                  0.3 *
                      (type == 'bounce'
                          ? Curves.bounceOut.transform(progress)
                          : progress)
            : 1.0;
        return Opacity(
          opacity: type == 'fade' ? progress : 1,
          child: Transform.translate(
            offset: offset,
            child: Transform.scale(scale: scale, child: animatedChild),
          ),
        );
      },
      child: child,
    );
  }

  double _boundedNumber(
    Object? value,
    double fallback,
    double min,
    double max,
  ) {
    if (value is! num || !value.toDouble().isFinite) return fallback;
    return value.toDouble().clamp(min, max);
  }

  Curve _curve(Object? value) => switch (value) {
    'linear' => Curves.linear,
    'easeIn' => Curves.easeIn,
    'easeInOut' => Curves.easeInOut,
    'bounce' => Curves.bounceOut,
    'elastic' => Curves.elasticOut,
    _ => Curves.easeOut,
  };

  TextAlign? _textAlignment(BannerSlide slide, String key) {
    final text = slide.config?.styleConfig['text'];
    final value = text is Map ? text[key] : null;
    if (value is! Map) return null;
    return switch (value['align']) {
      'left' => TextAlign.left,
      'center' => TextAlign.center,
      'right' => TextAlign.right,
      _ => null,
    };
  }

  Color _indicatorColor(
    Map<String, dynamic> animation,
    String key,
    Color fallback,
  ) => _parseColor(animation[key]) ?? fallback;

  Color? _backgroundColor(BannerSlide slide) {
    if (slide.config?.styleConfig['backgroundType'] == 'solid') {
      return _parseColor(slide.config?.styleConfig['backgroundColor']);
    }
    return null;
  }

  LinearGradient? _backgroundGradient(BannerSlide slide) {
    final style = slide.config?.styleConfig;
    if (style == null || style['backgroundType'] == 'solid') {
      return style == null ? AppColors.bannerGradient : null;
    }
    final rawColors = style['gradientColors'];
    final colors = rawColors is List
        ? rawColors.take(3).map(_parseColor).whereType<Color>().toList()
        : <Color>[];
    if (colors.length < 2) return AppColors.bannerGradient;
    final angle = style['gradientAngle'];
    final radians = (angle is num ? angle.toDouble() : 90) * math.pi / 180;
    return LinearGradient(
      begin: Alignment(-math.cos(radians), -math.sin(radians)),
      end: Alignment(math.cos(radians), math.sin(radians)),
      colors: colors,
    );
  }

  BoxFit _imageFit(BannerSlide slide) {
    return switch (slide.config?.styleConfig['imageFit']) {
      'contain' => BoxFit.contain,
      'fill' => BoxFit.fill,
      'fitWidth' => BoxFit.fitWidth,
      'fitHeight' => BoxFit.fitHeight,
      _ => BoxFit.cover,
    };
  }

  Color _overlayColor(BannerSlide slide) {
    final config = slide.config?.styleConfig ?? const {};
    final color = _parseColor(config['overlayColor']) ?? Colors.transparent;
    final opacity = config['overlayOpacity'];
    return color.withValues(
      alpha: opacity is num ? opacity.toDouble().clamp(0, 1) : 0,
    );
  }

  TextStyle _textStyle(BannerSlide slide, String key, TextStyle fallback) {
    final text = slide.config?.styleConfig['text'];
    final value = text is Map ? text[key] : null;
    if (value is! Map) return fallback;
    final fontSize = value['fontSize'];
    final weight = value['fontWeight'];
    final style = fallback.copyWith(
      fontSize: fontSize is num ? fontSize.toDouble().clamp(8, 48) : null,
      fontWeight: weight is num
          ? FontWeight.values[((weight.toInt() ~/ 100).clamp(1, 9) - 1)]
          : null,
      fontStyle: value['italic'] == true ? FontStyle.italic : null,
      color: _parseColor(value['color']),
      letterSpacing: value['letterSpacing'] is num
          ? (value['letterSpacing'] as num).toDouble().clamp(-2, 8)
          : null,
    );
    final fontFamily = value['fontFamily'];
    if (fontFamily is String && _curatedBannerFonts.contains(fontFamily)) {
      return GoogleFonts.getFont(fontFamily, textStyle: style);
    }
    return style;
  }

  Color? _parseColor(Object? value) {
    if (value is! String) return null;
    final raw = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$').hasMatch(raw)) {
      return null;
    }
    return Color(int.parse(raw.length == 6 ? 'FF$raw' : raw, radix: 16));
  }

  String _resolveImageUrl(String value) {
    if (value.trim().isEmpty) return '';
    final uri = Uri.tryParse(value);
    if (uri == null || uri.hasAuthority && !uri.hasScheme) return '';
    final resolved = uri.hasScheme
        ? uri
        : Uri.tryParse(AppConfig.apiBaseUrl)?.resolve(value);
    if (resolved == null ||
        resolved.host.isEmpty ||
        resolved.userInfo.isNotEmpty ||
        (resolved.scheme != 'https' &&
            !(resolved.scheme == 'http' &&
                const {
                  'localhost',
                  '127.0.0.1',
                  '10.0.2.2',
                }.contains(resolved.host)))) {
      return '';
    }
    return resolved.toString();
  }

  Future<void> _openBanner(
    BuildContext context,
    HomeBannerConfig banner,
  ) async {
    final target = banner.targetUrl;
    switch (banner.tapAction) {
      case 'CATEGORY':
        if (target != null &&
            RegExp(r'^[A-Za-z0-9._:-]{1,128}$').hasMatch(target)) {
          context.push('/search/category/${Uri.encodeComponent(target)}');
        }
        break;
      case 'SAHAYAK':
        if (target != null &&
            RegExp(r'^[A-Za-z0-9._:-]{1,128}$').hasMatch(target)) {
          context.push('/sahayak/${Uri.encodeComponent(target)}');
        }
        break;
      case 'LIVE_WORK':
        context.push('/live-jobs');
        break;
      case 'SCREEN_ROUTE':
        if (target != null &&
            target.startsWith('/') &&
            !target.startsWith('//') &&
            !target.contains('..') &&
            !target.contains(r'\')) {
          context.push(target);
        }
        break;
      case 'EXTERNAL_URL':
        final uri = target == null ? null : Uri.tryParse(target);
        if (uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty) {
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (error) {
            debugPrint('Could not open Home Banner link: $error');
          }
        }
        break;
      default:
        break;
    }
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
            name: sahayak.name,
            size: 44,
            photoPath: sahayak.photoPath,
          ),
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
                name: sahayak.name,
                size: 46,
                photoPath: sahayak.photoPath,
              ),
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
                          color: isFavourite
                              ? AppColors.error
                              : AppColors.muted,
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
