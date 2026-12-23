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
      'There is no visit fee. Service prices are shown before booking.',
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
      'Is there a visit fee?',
      'No, there is no visit fee.',
    ),
  ];

  static const List<FaqItem> partnerFaqs = [
    FaqItem(
      'Who collects payment for a regular booking?',
      'The customer pays you directly after the service. SAHAYAK does not collect a booking fee or commission; subscription plans are billed separately.',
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
