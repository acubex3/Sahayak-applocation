/// Centralized application constants and business defaults.
class AppConstants {
  AppConstants._();

  static const String appName = 'SAHAYAK';
  static const String appTagline = 'Need Help! Find SAHAYAK';
  static const String defaultCity = 'Bengaluru';
  static const String defaultArea = 'Indiranagar, Bengaluru';

  // Support channels (override with verified production values when ready)
  static const String supportEmail = 'support@sahayak.app';
  static const String supportPhone = '+91 80 4100 0000';
  static const String privacyEmail = 'privacy@sahayak.app';

  // Business & booking defaults
  static const double defaultCommissionRate = 0.10;
  static const int maxBillAmountInr = 50000;
  static const int maxOtpAttempts = 5;
  static const Duration otpTtl = Duration(minutes: 15);
  static const int defaultSlotDurationMins = 60;
  static const int defaultSlotBufferMins = 15;
  static const int maxDocumentBytes = 5 * 1024 * 1024;
  static const int categoryPageSize = 8;
}
