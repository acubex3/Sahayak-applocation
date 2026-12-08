import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/app_info_service.dart';
import '../../core/services/app_prefs.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/providers.dart';
import 'profile_header_card.dart';

class UserProfileScreen extends ConsumerStatefulWidget {
  const UserProfileScreen({super.key});

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  bool _showPartnerInvite = false;

  @override
  void initState() {
    super.initState();
    _loadInviteFlag();
  }

  Future<void> _loadInviteFlag() async {
    final dismissed = await AppPrefs.partnerInviteDismissed();
    if (mounted) setState(() => _showPartnerInvite = !dismissed);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.valueOrNull;
    if (profile == null) {
      return Center(
        child: profileAsync.hasError
            ? TextButton(
                onPressed: () => ref.invalidate(userProfileProvider),
                child: const Text('Could not load your profile. Retry'),
              )
            : const CircularProgressIndicator(),
      );
    }
    final bookingCount = ref.watch(customerBookingsProvider).length;
    final favCount = ref.watch(favouritesProvider).valueOrNull?.length ?? 0;
    final txCount = ref.watch(paymentHistoryProvider).length;
    final versionAsync = ref.watch(appVersionProvider);

    return ScrollPage(
      children: [
        ProfileHeaderCard(
          name: profile.fullName,
          line2: profile.mobile,
          line3: profile.locationLabel,
          photoPath: profile.photoPath,
          onEdit: () => context.push('/edit-profile'),
          stats: [
            ProfileStat('$bookingCount', 'Bookings'),
            ProfileStat('$favCount', 'Favourites'),
            ProfileStat('$txCount', 'Payments'),
          ],
        ),
        const SectionHeader('Account'),
        MenuCard(
          children: [
            MenuRow(
              icon: Icons.person_outline,
              title: 'Edit Profile',
              subtitle: 'Name, mobile, email, photo & address',
              onTap: () => context.push('/edit-profile'),
            ),
            MenuRow(
              icon: Icons.favorite_border,
              title: 'Favourite Sahayaks',
              subtitle: '$favCount saved professionals',
              onTap: () => context.push('/favourites'),
            ),
            MenuRow(
              icon: Icons.receipt_long_outlined,
              title: 'Payment History',
              subtitle: 'Razorpay transactions & receipts',
              onTap: () => context.push('/payments'),
            ),
            MenuRow(
              icon: Icons.shield_outlined,
              title: 'Security & Account Settings',
              subtitle: 'Password, 2FA, permissions & delete account',
              showDivider: false,
              onTap: () => context.push('/security'),
            ),
          ],
        ),
        const SectionHeader('Support & Legal'),
        MenuCard(
          children: [
            MenuRow(
              icon: Icons.support_agent_outlined,
              title: 'Help & Support',
              subtitle: 'FAQs, contact us & report an issue',
              onTap: () => context.push('/support'),
            ),
            MenuRow(
              icon: Icons.policy_outlined,
              title: 'Privacy, Terms & Policies',
              subtitle: 'Data usage, payment, refund & location policy',
              showDivider: false,
              onTap: () => context.push('/legal'),
            ),
          ],
        ),
        if (_showPartnerInvite) ...[
          const SizedBox(height: 12),
          SoftCard(
            color: AppColors.panel,
            child: Row(
              children: [
                const Icon(Icons.verified_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Offer services on SAHAYAK', style: AppText.title),
                      Text(
                        'Register as a Sahayak partner in your area.',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/partner-signup/personal'),
                  child: const Text('Join'),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () async {
                    await AppPrefs.setPartnerInviteDismissed();
                    if (mounted) setState(() => _showPartnerInvite = false);
                  },
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        LogoutButton(
          onPressed: () {
            unawaited(ref.read(sessionProvider.notifier).signOut());
            context.go('/g/home');
          },
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Switch to Partner Mode',
          icon: Icons.swap_horiz,
          height: 46,
          onPressed: () {
            ref
                .read(sessionProvider.notifier)
                .signInPartner(id: profile.id, name: profile.fullName);
            context.go('/p/home');
          },
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            versionAsync.valueOrNull?.formatted ?? 'Version 1.0.0 (Build 1)',
            style: AppText.caption,
          ),
        ),
      ],
    );
  }
}
