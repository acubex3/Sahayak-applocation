import 'models.dart';

/// Static product FAQ copy. No API endpoint exists for these.
class FaqContent {
  FaqContent._();

  static const List<FaqItem> guestFaqs = [
    FaqItem(
      'Do I need an account to browse helpers?',
      'No. You can explore all categories and check nearby Sahayaks as a guest. You only sign in when confirming a booking.',
    ),
    FaqItem(
      'How are Sahayaks verified?',
      'Every Sahayak goes through identity and background checks before they can accept bookings.',
    ),
    FaqItem(
      'How does pricing work?',
      'Each Sahayak lists transparent visit rates up front. You pay the Sahayak directly after the visit.',
    ),
    FaqItem(
      'How fast can a Sahayak arrive?',
      'Nearby available Sahayaks can often reach you within 10 to 20 minutes.',
    ),
    FaqItem(
      'Can I register as a Sahayak?',
      'Yes. Create an account, choose "Sign Up as Partner" and add your professional details.',
    ),
  ];

  static const List<FaqItem> customerFaqs = [
    FaqItem(
      'How do I share my arrival OTP?',
      'When your Sahayak arrives, open the booking and read out the 4-digit Start OTP to begin the visit.',
    ),
    FaqItem(
      'Are visit fees refundable if canceled?',
      'Visit fees are not charged until the visit starts. Cancel any time before the Sahayak arrives.',
    ),
  ];

  static const List<FaqItem> partnerFaqs = [
    FaqItem(
      'How does app commission work?',
      'Sahayak charges a 10% app fee on direct customer payments. You can settle the total any time via UPI.',
    ),
    FaqItem(
      'How do I pause urgent requests?',
      'Turn off "Available for urgent requests" in Services & Rates, or go Offline from the dashboard.',
    ),
  ];

  static const List<FaqItem> homeFaqs = [
    FaqItem(
      'Is SAHAYAK free to use?',
      'Browsing and booking are free. You pay the Sahayak directly for the service after the work is done.',
    ),
    FaqItem(
      'What if my Sahayak declines?',
      'You are notified straight away and can pick another available Sahayak in a few taps.',
    ),
    FaqItem(
      'Is my OTP safe to share?',
      'Share your start and completion OTPs only with the verified Sahayak at your door.',
    ),
  ];
}
