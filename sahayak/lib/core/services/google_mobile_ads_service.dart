import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../app/config/app_config.dart';

const _testNativeAdUnitId = 'ca-app-pub-3940256099942544/2247696110';
Future<InitializationStatus>? _mobileAdsInitialization;

Widget? buildGoogleNativeAd(
  BuildContext context,
  String placementId,
  Widget fallback,
) {
  if (kIsWeb || !Platform.isAndroid) return fallback;
  final unitId = AppConfig.adUnitId('native');
  if (unitId.isEmpty) return fallback;
  return _GoogleNativeAdSlot(
    adUnitId: unitId,
    testMode: AppConfig.adTestMode,
    fallback: fallback,
  );
}

class _GoogleNativeAdSlot extends StatefulWidget {
  const _GoogleNativeAdSlot({
    required this.adUnitId,
    required this.testMode,
    required this.fallback,
  });

  final String adUnitId;
  final bool testMode;
  final Widget fallback;

  @override
  State<_GoogleNativeAdSlot> createState() => _GoogleNativeAdSlotState();
}

class _GoogleNativeAdSlotState extends State<_GoogleNativeAdSlot> {
  NativeAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAd());
  }

  @override
  void didUpdateWidget(covariant _GoogleNativeAdSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adUnitId != widget.adUnitId ||
        oldWidget.testMode != widget.testMode) {
      _disposeAd();
      unawaited(_loadAd());
    }
  }

  Future<void> _loadAd() async {
    try {
      final initialized = await _initializeMobileAdsIfEnabled();
      if (!mounted || !initialized) return;
      final ad = NativeAd(
        adUnitId: widget.testMode ? _testNativeAdUnitId : widget.adUnitId,
        listener: NativeAdListener(
          onAdLoaded: (ad) {
            if (!mounted || !identical(ad, _ad)) {
              ad.dispose();
              return;
            }
            setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('AdMob native ad failed to load: $error');
            ad.dispose();
            if (mounted && identical(ad, _ad)) {
              setState(() {
                _ad = null;
                _loaded = false;
              });
            }
          },
        ),
        request: const AdRequest(),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: TemplateType.small,
          mainBackgroundColor: Colors.white,
          primaryTextStyle: NativeTemplateTextStyle(
            textColor: const Color(0xFF1B2A20),
            style: NativeTemplateFontStyle.bold,
            size: 14,
          ),
          secondaryTextStyle: NativeTemplateTextStyle(
            textColor: const Color(0xFF66736A),
            style: NativeTemplateFontStyle.normal,
            size: 12,
          ),
          callToActionTextStyle: NativeTemplateTextStyle(
            textColor: Colors.white,
            backgroundColor: const Color(0xFF004D32),
            style: NativeTemplateFontStyle.bold,
            size: 12,
          ),
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (error, stackTrace) {
      debugPrint('AdMob native ad initialization failed: $error\n$stackTrace');
      _disposeAd();
    }
  }

  Future<bool> _initializeMobileAdsIfEnabled() async {
    if (kIsWeb ||
        !Platform.isAndroid ||
        AppConfig.adProvider != 'ADMOB' ||
        !AppConfig.isAdPlacementEnabled('native')) {
      return false;
    }
    try {
      _mobileAdsInitialization ??= MobileAds.instance.initialize();
      await _mobileAdsInitialization;
      return AppConfig.adProvider == 'ADMOB' &&
          AppConfig.isAdPlacementEnabled('native');
    } catch (error, stackTrace) {
      debugPrint('AdMob SDK initialization failed: $error\n$stackTrace');
      _mobileAdsInitialization = null;
      return false;
    }
  }

  void _disposeAd() {
    final ad = _ad;
    _ad = null;
    _loaded = false;
    if (ad != null) unawaited(ad.dispose());
  }

  @override
  void dispose() {
    _disposeAd();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return widget.fallback;
    return SizedBox(
      width: double.infinity,
      height: 110,
      child: AdWidget(ad: ad),
    );
  }
}
