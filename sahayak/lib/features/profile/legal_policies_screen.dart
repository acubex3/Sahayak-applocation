import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';

class LegalPoliciesScreen extends ConsumerWidget {
  const LegalPoliciesScreen({super.key, this.initialSection});
  final String? initialSection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final publishedState = ref.watch(publishedPolicyContentProvider);
    final published = publishedState.valueOrNull ?? const [];
    final usedPublishedIds = <String>{};

    PublishedPolicyContent? publishedSection(String key) {
      for (final section in published) {
        if (!usedPublishedIds.contains(section.id) &&
            _policySectionKey(section) == key) {
          usedPublishedIds.add(section.id);
          return section;
        }
      }
      return null;
    }

    final privacy = publishedSection('privacy');
    final terms = publishedSection('terms');
    final location = publishedSection('location');
    final payment = publishedSection('payment');
    final refund = publishedSection('refund');
    final subscription = publishedSection('subscription');

    return Scaffold(
      body: ScrollPage(
        onRefresh: () async {
          await runUserAction(context, () async {
            ref.invalidate(publishedPolicyContentProvider);
            await ref.read(publishedPolicyContentProvider.future);
          });
        },
        children: [
          const PageHeader(
            title: 'Policies & Transparency',
            subtitle: 'How SAHAYAK handles data, payments & bookings',
          ),
          const SizedBox(height: 12),
          if (publishedState.isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (publishedState.hasError)
            _PublishedPolicyLoadNotice(
              error: publishedState.error!,
              onRetry: () async {
                await runUserAction(context, () async {
                  ref.invalidate(publishedPolicyContentProvider);
                  await ref.read(publishedPolicyContentProvider.future);
                });
              },
            ),
          _PolicySection(
            icon: Icons.policy_outlined,
            title: privacy?.title ?? 'Privacy Policy',
            initiallyExpanded:
                initialSection == null || initialSection == 'privacy',
            body:
                privacy?.content ??
                '''
1. Information We Collect
- Account details: Full name, date of birth, Indian mobile number, and email address for authentication, OTP verification, age check and booking communication. Only users aged 18 and above may use SAHAYAK.
- Profile & verification media: Profile photos (cropped and compressed) and Sahayak identity documents stored securely in private storage.
- Service & booking records: Service addresses, booking history, completion bills, and support requests.
- Device & notification tokens: Used solely to deliver booking status alerts and OTP notifications.
- Raju AI: When you use Raju AI, your submitted messages, included conversation context, and attached images are sent to Google Gemini to generate a response. Avoid sharing sensitive or confidential information in AI chats.
- We collect only what we need for these purposes. Consent and the policy version you accepted are recorded with your account.

2. How We Share Data
- Customer name, service address, and masked/stage-gated phone number are shared with the assigned Sahayak only after booking acceptance.
- Sahayak name, verified badge, business profile, ratings, and stage-gated contact details are shown to customers.
- Raju AI requests are processed by Google Gemini to generate responses.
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
            title: terms?.title ?? 'Terms & Conditions',
            initiallyExpanded: initialSection == 'terms',
            body:
                terms?.content ??
                '''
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
            title: location?.title ?? 'Location Permission & Usage',
            initiallyExpanded: initialSection == 'location',
            body:
                location?.content ??
                '''
- Location permission is requested only when you use location-dependent features (such as detecting your service address, finding nearby Sahayaks, or live travel tracking).
- We explain why location access is needed before showing the system permission prompt.
- Live Sahayak location sharing is active strictly while a booking is in the "On the way" stage and stops automatically upon arrival or cancellation.
- You can always enter your service address manually without granting GPS permission.''',
          ),
          _PolicySection(
            icon: Icons.payments_outlined,
            title: payment?.title ?? 'Payment Policy',
            initiallyExpanded: initialSection == 'payment',
            body:
                payment?.content ??
                '''
- Customers pay Sahayaks directly for regular bookings after service completion. Sahayak subscriptions and paid Live Work access are digital plans.
- Digital access plans bought in the Android app are billed by Google Play and do not auto-renew. Razorpay is used only for eligible service and booking payments.
- Each Sahayak gets three free regular booking acceptances and three free Live Work acceptances. A subscription is required for further acceptances in that service.''',
          ),
          _PolicySection(
            icon: Icons.assignment_return_outlined,
            title: refund?.title ?? 'Cancellation & Refund Policy',
            initiallyExpanded: initialSection == 'refund',
            body:
                refund?.content ??
                '''
- Customers may cancel a booking before the service starts (Pending, Accepted, On the way, or Arrived stages).
- Cancelled time slots are immediately released back into the Sahayak's availability calendar.
- If an online booking payment was collected prior to cancellation, eligible refunds are processed back to the original payment method per Razorpay settlement timelines (typically 5-7 business days).''',
          ),
          _PolicySection(
            icon: Icons.percent_outlined,
            title: subscription?.title ?? 'Subscription Policy',
            initiallyExpanded: initialSection == 'commission',
            body:
                subscription?.content ??
                '''
- Sahayak subscription plans are billed separately from direct customer booking payments.
- The first three regular booking acceptances and the first three Live Work acceptances are free separately per account. Their quotas are not shared; paid access is required after each free quota is used.''',
          ),
          for (final section in published)
            if (!usedPublishedIds.contains(section.id))
              _PolicySection(
                icon: Icons.policy_outlined,
                title: section.title,
                initiallyExpanded: initialSection == section.id,
                body: section.content,
              ),
        ],
      ),
    );
  }
}

String? _policySectionKey(PublishedPolicyContent section) {
  final key = '${section.id} ${section.title}'.toLowerCase();
  if (key.contains('privacy')) return 'privacy';
  if (key.contains('term') || key.contains('condition')) return 'terms';
  if (key.contains('location')) return 'location';
  if (key.contains('payment')) return 'payment';
  if (key.contains('refund') || key.contains('cancel')) return 'refund';
  if (key.contains('subscription') || key.contains('commission')) {
    return 'subscription';
  }
  return null;
}

class _PublishedPolicyLoadNotice extends StatelessWidget {
  const _PublishedPolicyLoadNotice({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final exception = error;
    final message = exception is AppException
        ? exception.message
        : 'Please try again later.';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: AppColors.error, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Could not load published policy updates. $message Showing the built-in policy copy.',
                style: AppText.caption,
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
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
        child: Material(
          color: Colors.white,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: initiallyExpanded,
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 2,
              ),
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
                Text(body.trim(), style: AppText.body.copyWith(height: 1.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
