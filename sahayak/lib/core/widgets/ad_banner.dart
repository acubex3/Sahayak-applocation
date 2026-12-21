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
  final Set<String> _failedImages = {};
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
      final visible = ads.where(_isRenderable).toList();
      if (visible.length < 2) return;
      final next = (_index + 1) % visible.length;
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
    final ads = loaded.where(_isRenderable).toList();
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
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openAd(context, ad),
                child:
                    ad.imageUrl == null ? _promotionalCard(ad) : _imageCard(ad),
              ),
            ),
          );
        },
      ),
    );
  }

  bool _isRenderable(AdvertisementConfig ad) =>
      ad.imageUrl == null ||
      (_resolveImageUrl(ad.imageUrl!).isNotEmpty &&
          !_failedImages.contains(ad.id));

  Widget _promotionalCard(AdvertisementConfig ad) => Container(
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: const EdgeInsets.all(16),
        child: _adText(ad, dark: true),
      );

  Widget _imageCard(AdvertisementConfig ad) => Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: _resolveImageUrl(ad.imageUrl!),
            fit: BoxFit.cover,
            placeholder: (context, url) {
              return const ColoredBox(
                color: AppColors.panel,
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            },
            errorWidget: (context, url, error) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _failedImages.add(ad.id)) setState(() {});
              });
              return const SizedBox.shrink();
            },
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xB8000000), Color(0x00000000)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _adText(ad, dark: false),
          ),
        ],
      );

  Widget _adText(AdvertisementConfig ad, {required bool dark}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Advertisement',
            style: TextStyle(fontSize: 10, color: AppColors.muted),
          ),
          const SizedBox(height: 4),
          Text(
            ad.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: dark ? AppColors.text : Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (ad.subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              ad.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: dark ? AppColors.muted : Colors.white,
                fontSize: 12,
              ),
            ),
          ],
          if (ad.buttonText != null) ...[
            const SizedBox(height: 8),
            Text(
              ad.buttonText!,
              style: TextStyle(
                color: dark ? AppColors.primary : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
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
