import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/app_info_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/language_picker.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import '../profile/profile_header_card.dart';
import 'subscription_plans_screen.dart';

class PartnerProfileScreen extends ConsumerWidget {
  const PartnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(sahayakProfileProvider);
    final profile = profileAsync.valueOrNull;
    final sub = ref.watch(activeSubscriptionProvider);
    final versionAsync = ref.watch(appVersionProvider);
    final plansAsync = ref.watch(publishedSubscriptionPlansProvider);
    final hasPublishedPlans = (plansAsync.valueOrNull ?? const []).isNotEmpty;

    if (profile == null) {
      return Center(
        child: profileAsync.hasError
            ? TextButton(
                onPressed: () => ref.invalidate(sahayakProfileProvider),
                child: const Text('Could not load your profile. Retry'),
              )
            : const CircularProgressIndicator(),
      );
    }

    return ScrollPage(
      children: [
        ProfileHeaderCard(
          name: profile.fullName,
          line2: '${profile.shopName} · ${profile.mobile}',
          line3: profile.locationLabel,
          verifiedBadge: true,
          photoPath: profile.photoPath,
          onEdit: () => context.push('/p/edit-profile'),
          displayId: profile.displayId,
          displayIdLabel: 'Sahayak ID',
          stats: const [],
        ),
        if (hasPublishedPlans) const SectionHeader('Active Subscription'),
        if (hasPublishedPlans) SoftCard(
          onTap: () => context.push('/subscriptions'),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.chip,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub != null ? sub.plan.name : 'No Active Plan',
                      style: AppText.title,
                    ),
                    Text(
                      sub != null && sub.expiresAt != null
                          ? '${sub.isActive ? 'Active' : 'Expired'} · Renews ${formatWhen(sub.expiresAt!)}'
                          : 'Plans are currently unavailable',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              const Text(
                'Manage',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('Partner Settings'),
        MenuCard(
          children: [
            MenuRow(
              icon: Icons.edit_outlined,
              title: 'Edit Partner Profile',
              subtitle: 'Shop name, contact details & photo',
              onTap: () => context.push('/p/edit-profile'),
            ),
            MenuRow(
              icon: Icons.photo_library_outlined,
              title: 'About, Skills & Previous Work',
              subtitle: 'Describe your work and add up to 10 photos & videos',
              onTap: () => context.push('/p/work-profile'),
            ),
            MenuRow(
              icon: Icons.schedule_outlined,
              title: 'Working Hours & Availability',
              subtitle: 'Weekly hours, breaks, holidays & blocked slots',
              onTap: () => context.push('/p/working-hours'),
            ),
            MenuRow(
              icon: Icons.family_restroom_outlined,
              title: 'Nominee Details',
              subtitle: 'Manage your trusted nominee contact',
              onTap: () => context.push('/p/nominee'),
            ),
            MenuRow(
              icon: Icons.price_change_outlined,
              title: 'Services & Prices',
              subtitle: 'Review and approve proposed service prices',
              onTap: () => context.push('/p/services-rates'),
            ),
            MenuRow(
              icon: Icons.receipt_long_outlined,
              title: 'Payment History',
              subtitle: 'View transactions',
              onTap: () => context.push('/payments'),
            ),
            MenuRow(
              icon: Icons.shield_outlined,
              title: 'Security & Account Settings',
              subtitle: 'Password, 2FA & delete account',
              showDivider: false,
              onTap: () => context.push('/security'),
            ),
          ],
        ),
        const SectionHeader('Support & Legal'),
        MenuCard(
          children: [
            const LanguageMenuRow(),
            MenuRow(
              icon: Icons.support_agent_outlined,
              title: 'Help & Support',
              subtitle: 'FAQs, contact support & report an issue',
              onTap: () => context.push('/support'),
            ),
            MenuRow(
              icon: Icons.policy_outlined,
              title: 'Privacy, Terms & Policies',
              subtitle: 'Transparent rules & policies',
              showDivider: false,
              onTap: () => context.push('/legal'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        AppButton(
          label: 'Switch to Customer Mode',
          icon: Icons.swap_horiz,
          height: 46,
          onPressed: () {
            ref
                .read(sessionProvider.notifier)
                .signInCustomer(id: profile.id, name: profile.fullName);
            context.go('/home');
          },
        ),
        const SizedBox(height: 12),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Powered by AcubeX',
                style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                versionAsync.valueOrNull?.formatted ??
                    'Version 1.0.0 (Build 1)',
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
