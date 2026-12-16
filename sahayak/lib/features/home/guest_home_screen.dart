import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/marketplace_widgets.dart';
import '../../core/widgets/scroll_page.dart';
import 'guest_home_sections.dart';
import 'top_rated_section.dart';

class GuestHomeScreen extends StatelessWidget {
  const GuestHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScrollPage(
      children: [
        HomeTopBar(
          trailing: AppButton(
            label: 'Sign In',
            expand: false,
            height: 36,
            onPressed: () => context.push('/login'),
          ),
        ),
        const SizedBox(height: 14),
        const PromoBanner(),
        const SizedBox(height: 14),
        const MetaAdSlot(
          placementId: 'guest-home-inline',
          fallback: AdCard(
            title: 'Home Inverter & Battery Care',
            body:
                'Book an annual power-backup checkup with 20% off first visit.',
            domain: 'powercare.example',
            icon: Icons.battery_charging_full,
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          color: AppColors.panel,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Save addresses & track helpers', style: AppText.h2),
              const SizedBox(height: 4),
              const Text(
                'Sign in to manage bookings, or register to join as a Sahayak.',
                style: AppText.body,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Sign In',
                      onPressed: () => context.push('/login'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Register',
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.push('/register'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const HowItWorksSection(),
        PopularServicesSection(
          onTap: (id) => context.go('/g/search/category/$id'),
        ),
        const WhyChooseSection(),
        const TopRatedSection(),
        const BenefitsSection(),
        const BecomeSahayakSection(),
        const HomeFaqSection(),
      ],
    );
  }
}
