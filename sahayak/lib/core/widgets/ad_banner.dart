import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config/app_config.dart';
import '../../app/routes/route_names.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart' show apiClientProvider, sessionProvider;
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key, required this.position});

  final String position;

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner>
    with WidgetsBindingObserver {
  final PageController _controller = PageController();
  final Map<String, String> _failedImages = {};
  final Set<String> _trackedImpressions = {};
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!_controller.hasClients) return;
      final ads =
          ref.read(advertisementsProvider(widget.position)).valueOrNull ??
              const <AdvertisementConfig>[];
      if (ads.length < 2) return;
      final next = (_index + 1) % ads.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(advertisementsProvider(widget.position));
    }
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
    final loaded =
        ref.watch(advertisementsProvider(widget.position)).valueOrNull ??
            const <AdvertisementConfig>[];
    final ads = loaded;
    if (ads.isEmpty) return const SizedBox.shrink();
    if (_index >= ads.length) {
      _index = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) _controller.jumpToPage(0);
      });
    }
    _trackImpression(ads[_index]);
    return SizedBox(
      height: 148,
      child: PageView.builder(
        controller: _controller,
        itemCount: ads.length,
        onPageChanged: (index) {
          setState(() => _index = index);
          _trackImpression(ads[index]);
        },
        itemBuilder: (context, index) {
          final ad = ads[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openAd(context, ad),
                child: _promotionalCard(ad),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _promotionalCard(AdvertisementConfig ad) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: const Color(0xFFD8DED5)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A173B32),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Row(
          children: [
            Expanded(child: _adText(ad)),
            const SizedBox(width: 10),
            _adImage(ad),
          ],
        ),
      );

  Widget _adText(AdvertisementConfig ad) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F5EF),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Text(
              'ADVERTISEMENT',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 0.4,
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ad.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              height: 1.15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (ad.subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              ad.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.25,
              ),
            ),
          ],
          if (ad.buttonText != null || ad.targetType != 'NONE') ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF064B20),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                ad.buttonText ?? 'Explore Now',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      );

  Widget _adImage(AdvertisementConfig ad) {
    final url = _resolveImageUrl(ad.imageUrl ?? '');
    if (url.isEmpty || _failedImages[ad.id] == url) {
      return _imagePlaceholder();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 104,
        height: 112,
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          placeholder: (_, __) => _imagePlaceholder(),
          errorWidget: (_, _, error) {
            debugPrint('Could not load advertisement image: $error');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_failedImages[ad.id] != url) {
                setState(() => _failedImages[ad.id] = url);
              }
            });
            return _imagePlaceholder();
          },
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        width: 104,
        height: 112,
        decoration: BoxDecoration(
          color: const Color(0xFFE9EFE7),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: const Icon(
          Icons.local_offer_outlined,
          color: AppColors.primary,
          size: 34,
        ),
      );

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
                const {'localhost', '127.0.0.1', '10.0.2.2'}
                    .contains(resolved.host)))) {
      return '';
    }
    return resolved.toString();
  }

  void _trackImpression(AdvertisementConfig ad) {
    if (!_trackedImpressions.add(ad.id)) return;
    unawaited(_track('/advertisements/${ad.id}/impression'));
  }

  Future<void> _openAd(BuildContext context, AdvertisementConfig ad) async {
    unawaited(_track('/advertisements/${ad.id}/click'));
    final target = ad.targetUrl;
    switch (ad.targetType) {
      case 'EXTERNAL_URL':
        final uri = target == null ? null : Uri.tryParse(target);
        if (uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty) {
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (error) {
            debugPrint('Could not open advertisement link: $error');
          }
        }
        break;
      case 'SUBSCRIPTION':
        context.push(RouteNames.subscriptions);
        break;
      case 'OFFER':
      case 'CUSTOM_LINK':
        if (_safeRoute(target)) context.push(target!);
        break;
      case 'LIVE_WORK':
        context.push('/live-jobs');
        break;
      case 'BOOKING':
        if (target != null && _safeIdentifier(target)) {
          final partner = ref.read(sessionProvider).role == UserRole.partner;
          context.push(
              '${partner ? '/p/booking' : '/booking'}/${Uri.encodeComponent(target)}');
        }
        break;
      case 'PROFILE':
        final session = ref.read(sessionProvider);
        context.push(session.role == UserRole.partner
            ? RouteNames.partnerProfile
            : session.isGuest
                ? RouteNames.guestProfile
                : RouteNames.customerProfile);
        break;
      default:
        break;
    }
  }

  Future<void> _track(String path) async {
    try {
      await ref.read(apiClientProvider).post(path);
    } catch (error) {
      debugPrint('Could not record advertisement event: $error');
    }
  }

  bool _safeRoute(String? value) =>
      value != null &&
      value.startsWith('/') &&
      !value.startsWith('//') &&
      !value.contains('..') &&
      !value.contains(r'\');

  bool _safeIdentifier(String value) =>
      RegExp(r'^[A-Za-z0-9._:-]{1,128}$').hasMatch(value);
}
