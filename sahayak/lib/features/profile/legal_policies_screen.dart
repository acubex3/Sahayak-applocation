import 'package:flutter/material.dart';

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
- Access & copy: Copy a full JSON copy of your personal data from Security & Privacy > Your Data Rights.
- Correction: Update your profile details in the app, or raise a Correction request.
- Nominee: Name a nominee who can exercise your rights if you cannot.
- Grievance: Raise a complaint or privacy request from Security & Privacy. We reply within 7 days.
- Erasure: Request account deletion from Security & Privacy > Account Settings. Your account and personal data are erased after a 7-day grace period from the request date.

4. Data Retention & Account Deletion
- Personal details are erased when your account is deleted. Booking and payment records are kept for 8 years for tax and audit obligations, without your personal contact details.
- Unused one-time codes are removed after one day.
- Privacy queries and grievances: privacy@sahayak.app''',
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
- Online payments are processed securely via Razorpay. SAHAYAK never stores your card numbers, CVV, UPI PIN, or net-banking credentials directly.
- Every payment order is created and cryptographically verified on our backend servers using Razorpay signature verification and webhook confirmation.
- Duplicate transaction protection (idempotency keys) prevents double charges.''',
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
- Standard Platform Commission: 10% on completed service amounts (or reduced rates of 8% on Sahayak Pro and 5% on Sahayak Elite plans).
- Sahayak Net Earnings: Service amount minus applicable platform commission.
- Sahayak Subscriptions: Optional plans starting at ₹199/month offering verified visibility, higher booking limits, and lower commission rates.
- Subscriptions are activated only after backend payment verification.''',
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
