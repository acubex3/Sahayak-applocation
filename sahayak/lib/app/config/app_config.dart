enum AppEnvironment { dev, staging, prod }

/// Centralized runtime & environment configuration.
/// Override via `--dart-define=APP_ENV=prod --dart-define=API_BASE_URL=https://api.sahayak.app/api/v1`.
class AppConfig {
  AppConfig._();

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
      AppEnvironment.prod => 'https://api.sahayak.app/api/v1',
      AppEnvironment.staging => 'https://staging-api.sahayak.app/api/v1',
      AppEnvironment.dev => 'http://localhost:8090/api/v1',
    };
  }

  /// Public Razorpay Key ID (NEVER store Razorpay Secret Key in the app).
  static const String razorpayKeyId = String.fromEnvironment(
    'RAZORPAY_KEY_ID',
    defaultValue: '',
  );

  /// Toggle between local mock data and live Spring Boot API repository.
  static const bool useMockBackend = bool.fromEnvironment(
    'USE_MOCK_BACKEND',
    defaultValue: true,
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const String defaultTimezone = 'Asia/Kolkata';
}
