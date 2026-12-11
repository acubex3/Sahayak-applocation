import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';

class LegalPoliciesScreen extends StatelessWidget {
  const LegalPoliciesScreen({super.key, this.initialSection});
  final String? initialSection;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Policies & Transparency',
            subtitle: 'How SAHAYAK handles data, payments & bookings',
          ),
          const SizedBox(height: 12),
          _PolicySection(
            icon: Icons.policy_outlined,
            title: 'Privacy Policy',
            initiallyExpanded:
                initialSection == null || initialSection == 'privacy',
            body: '''
1. Information We Collect
- Account details: Full name, date of birth, Indian mobile number, and email address for authentication, OTP verification, age check and booking communication. Only users aged 18 and above may use SAHAYAK.
- Profile & verification media: Profile photos (cropped and compressed) and Sahayak identity documents stored securely in private storage.
- Service & booking records: Service addresses, booking history, completion bills, and support requests.
- Device & notification tokens: Used solely to deliver booking status alerts and OTP notifications.
- We collect only what we need for these purposes. Consent and the policy version you accepted are recorded with your account.

2. How We Share Data
- Customer name, service address, and masked/stage-gated phone number are shared with the assigned Sahayak only after booking acceptance.
- Sahayak name, verified badge, business profile, ratings, and stage-gated contact details are shown to customers.
- We do not sell your personal information to third parties. Service providers (hosting, SMS, email, payments) process data only on our instructions.

3. Your Rights
- Access: Request a copy of your personal data with a Privacy Request in Security & Privacy > Your Data Rights.
- Correction: Update your profile details in the app, or raise a Correction request.
- Nominee: Name a nominee who can exercise your rights if you cannot.
- Grievance: Raise a complaint or privacy request from Security & Privacy. We reply within 7 days.
- Erasure: Request account deletion from Security & Privacy > Account Settings. Your account and personal data are erased after a 7-day grace period from the request date.

4. Data Retention & Account Deletion
- Personal details are erased when your account is deleted. Booking and payment records are kept for 8 years for tax and audit obligations, without your personal contact details.
- Unused one-time codes are removed after one day.
- Privacy queries and grievances: info.sahayakservice@gmail.com (ACubeX)''',
          ),
          _PolicySection(
            icon: Icons.gavel_outlined,
            title: 'Terms & Conditions',
            initiallyExpanded: initialSection == 'terms',
            body: '''
1. Marketplace Role
- SAHAYAK connects customers with independent service professionals ("Sahayaks").
- Bookings follow a verified lifecycle with Start OTP and Completion OTP confirmation at the doorstep.

2. User & Sahayak Responsibilities
- Provide accurate contact and service address details.
- Share Start and Completion OTPs only in person with the verified Sahayak.
- Misuse, fraudulent bookings, or off-platform abuse may result in account suspension.''',
          ),
          _PolicySection(
            icon: Icons.my_location_outlined,
            title: 'Location Permission & Usage',
            initiallyExpanded: initialSection == 'location',
            body: '''
- Location permission is requested only when you use location-dependent features (such as detecting your service address, finding nearby Sahayaks, or live travel tracking).
- We explain why location access is needed before showing the system permission prompt.
- Live Sahayak location sharing is active strictly while a booking is in the "On the way" stage and stops automatically upon arrival or cancellation.
- You can always enter your service address manually without granting GPS permission.''',
          ),
          _PolicySection(
            icon: Icons.payments_outlined,
            title: 'Payment Policy',
            initiallyExpanded: initialSection == 'payment',
            body: '''
- Online payments are currently unavailable. Secure payment verification must be configured before payments can be enabled.''',
          ),
          _PolicySection(
            icon: Icons.assignment_return_outlined,
            title: 'Cancellation & Refund Policy',
            initiallyExpanded: initialSection == 'refund',
            body: '''
- Customers may cancel a booking before the service starts (Pending, Accepted, On the way, or Arrived stages).
- Cancelled time slots are immediately released back into the Sahayak's availability calendar.
- If an online booking payment was collected prior to cancellation, eligible refunds are processed back to the original payment method per Razorpay settlement timelines (typically 5-7 business days).''',
          ),
          _PolicySection(
            icon: Icons.percent_outlined,
            title: 'Commission & Subscription Policy',
            initiallyExpanded: initialSection == 'commission',
            body: '''
- Subscription plans are currently unavailable. Pricing and access will be shown when the subscription service is available.''',
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({
    required this.icon,
    required this.title,
    required this.body,
    this.initiallyExpanded = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            leading: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColors.chip,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: AppColors.primary),
            ),
            title: Text(title, style: AppText.title),
            children: [
              Text(
                body.trim(),
                style: AppText.body.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
