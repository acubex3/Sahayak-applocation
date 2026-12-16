import 'package:flutter/foundation.dart';

enum AppEnvironment { dev, staging, prod }

/// Centralized runtime & environment configuration.
/// Override via `--dart-define=APP_ENV=prod --dart-define=API_BASE_URL=https://54-253-204-153.sslip.io/api/v1`.
class AppConfig {
  AppConfig._();

  static final ValueNotifier<int> runtimeConfigRevision = ValueNotifier(0);

  static const String _envName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static AppEnvironment get environment => switch (_envName.toLowerCase()) {
        'prod' || 'production' => AppEnvironment.prod,
        'staging' => AppEnvironment.staging,
        _ => AppEnvironment.dev,
      };

  static bool get isProduction => environment == AppEnvironment.prod;

  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get apiBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    return switch (environment) {
      AppEnvironment.prod => 'https://54-253-204-153.sslip.io/api/v1',
      AppEnvironment.staging => 'https://staging-api.sahayak.app/api/v1',
      AppEnvironment.dev => 'http://localhost:8090/api/v1',
    };
  }

  /// Public Razorpay Key ID (NEVER store Razorpay Secret Key in the app).
  static const String razorpayKeyId = String.fromEnvironment(
    'RAZORPAY_KEY_ID',
    defaultValue: '',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const String defaultTimezone = 'Asia/Kolkata';

  static String runtimeRazorpayKeyId = razorpayKeyId;
  static String paymentMode = 'PAY_AFTER_SERVICE';
  static String paymentGateway = 'RAZORPAY';
  static bool paymentTestMode = true;
  static bool paymentsEnabled = true;
  static bool paymentRuntimeConfigLoaded = false;
  static bool adsEnabled = false;
  static String adProvider = 'NONE';
  static bool adTestMode = true;
  static Map<String, dynamic> advertisement = const {};

  static void applyRuntimeConfig(Map<String, dynamic>? config) {
    if (config == null) return;
    paymentRuntimeConfigLoaded = true;
    final payment = config['payment'] as Map<String, dynamic>? ?? const {};
    final ads = config['ads'] as Map<String, dynamic>? ?? const {};
    paymentsEnabled = payment['enabled'] as bool? ?? true;
    paymentMode =
        (payment['mode'] as String? ?? 'PAY_AFTER_SERVICE').toUpperCase();
    paymentGateway =
        (payment['gateway'] as String? ?? 'RAZORPAY').toUpperCase();
    paymentTestMode = payment['testMode'] as bool? ?? true;
    runtimeRazorpayKeyId = (payment['keyId'] as String? ?? '').trim();
    adsEnabled = ads['enabled'] as bool? ?? false;
    adProvider = (ads['provider'] as String? ?? 'NONE').toUpperCase();
    adTestMode = ads['testMode'] as bool? ?? true;
    advertisement = Map<String, dynamic>.from(ads);
    runtimeConfigRevision.value++;
  }

  static bool isAdPlacementEnabled(String placement) =>
      adsEnabled &&
      advertisement['${placement}Enabled'] == true &&
      (advertisement['${placement}AdUnitId'] as String? ?? '').isNotEmpty;

  static String adUnitId(String placement) =>
      advertisement['${placement}AdUnitId'] as String? ?? '';
}
