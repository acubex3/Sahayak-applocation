import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/language_picker.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/faq_content.dart';

class GuestProfileScreen extends StatelessWidget {
  const GuestProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScrollPage(
      children: [
        const HomeTopBar(),
        const SizedBox(height: 14),
        const MenuCard(children: [LanguageMenuRow(showDivider: false)]),
        const SizedBox(height: 14),
        SoftCard(
          color: AppColors.panel,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppColors.chip,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Guest', style: AppText.h1),
                        SizedBox(height: 2),
                        Text(
                          'Sign in to save addresses & track your bookings.',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                ],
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
        const SectionHeader('Frequently Asked Questions'),
        for (var i = 0; i < FaqContent.guestFaqs.length; i++)
          FaqTile(
            question: FaqContent.guestFaqs[i].question,
            answer: FaqContent.guestFaqs[i].answer,
            initiallyExpanded: i == 0,
          ),

      ],
    );
  }
}
