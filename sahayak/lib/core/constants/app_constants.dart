/// Centralized application constants and business defaults.
class AppConstants {
  AppConstants._();

  static const String appName = 'SAHAYAK';
  static const String appTagline = 'Need Help! Find SAHAYAK';

  // ACubeX contact channels
  static const String companyName = 'ACubeX';
  static const String supportEmail = 'help.sahayakservice@gmail.com';
  static const String infoEmail = 'info.sahayakservice@gmail.com';
  static const String privacyEmail = 'info.sahayakservice@gmail.com';
  static const String companyEmail = 'acubexapplication@gmail.com';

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
