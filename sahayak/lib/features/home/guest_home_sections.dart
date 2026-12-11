import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/category_style.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../data/faq_content.dart';
import '../../data/providers.dart';

class _Step {
  const _Step(this.title, this.body, this.icon);
  final String title;
  final String body;
  final IconData icon;
}

// ------------------------------------------------------- How SAHAYAK works

class HowItWorksSection extends StatelessWidget {
  const HowItWorksSection({super.key});

  static const _steps = [
    _Step(
      'Choose a service',
      'Browse categories like electrician, plumber or cleaner.',
      Icons.search,
    ),
    _Step(
      'Pick a Sahayak',
      'Compare ratings, distance and transparent rates.',
      Icons.person_search_outlined,
    ),
    _Step(
      'Book a time',
      'Share what you need, where and when.',
      Icons.event_available,
    ),
    _Step(
      'Get it done',
      'Share your OTP on arrival, review the bill, and pay directly.',
      Icons.task_alt,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('How SAHAYAK Works'),
        SoftCard(
          child: Column(
            children: [
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i == _steps.length - 1 ? 0 : 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.chip,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _steps[i].icon,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${i + 1}. ${_steps[i].title}',
                              style: AppText.title,
                            ),
                            const SizedBox(height: 2),
                            Text(_steps[i].body, style: AppText.body),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------- Popular services

class PopularServicesSection extends ConsumerWidget {
  const PopularServicesSection({super.key, required this.onTap});
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final cats = (categories.valueOrNull ?? const []).take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Popular Services',
          action: 'See all',
          onAction: () => context.go('/g/search'),
        ),
        if (categories.hasError && !categories.hasValue)
          ErrorState(
              error: categories.error!,
              onRetry: () => ref.invalidate(categoriesProvider))
        else if (!categories.isLoading && cats.isEmpty)
          const Text('No services available right now.', style: AppText.body)
        else
          SizedBox(
            height:
                96 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4),
            child: cats.isEmpty
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      final st = CategoryStyle.of(c.id);
                      return SizedBox(
                        width: 92,
                        child: SoftCard(
                          radius: AppRadius.md,
                          borderColor: st.tint,
                          padding: const EdgeInsets.all(8),
                          onTap: () => onTap(c.id),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: st.tint,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(c.icon, size: 19, color: st.color),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                c.name,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------- Why choose SAHAYAK

class WhyChooseSection extends StatelessWidget {
  const WhyChooseSection({super.key});

  static const _items = [
    _Step(
      'Verified Sahayaks',
      'Identity-checked professionals',
      Icons.verified_user_outlined,
    ),
    _Step(
      'Transparent rates',
      'Know the visit price up front',
      Icons.receipt_long_outlined,
    ),
    _Step('Fast arrival', 'Helpers often within minutes', Icons.bolt),
    _Step(
      'Safe with OTP',
      'Start and finish with secure OTPs',
      Icons.lock_outline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Why Choose SAHAYAK?'),
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final it in _items)
                  SizedBox(
                    width: w,
                    child: SoftCard(
                      radius: AppRadius.md,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(it.icon, size: 22, color: AppColors.primary),
                          const SizedBox(height: 8),
                          Text(it.title, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(it.body, style: AppText.caption),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- Benefits

class BenefitsSection extends StatelessWidget {
  const BenefitsSection({super.key});

  static const _customers = [
    'Book trusted help in minutes',
    'Track acceptance and arrival',
    'Review the bill before you confirm',
  ];
  static const _sahayaks = [
    'Get bookings from nearby customers',
    'Set your own rates and area',
    'Keep what you earn, pay a small app fee',
  ];

  Widget _col(String title, List<String> items) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.title),
            const SizedBox(height: 8),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 14,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(i, style: AppText.caption)),
                  ],
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Benefits of Using SAHAYAK'),
        SoftCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _col('For customers', _customers),
              const SizedBox(width: 12),
              _col('For Sahayaks', _sahayaks),
            ],
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------- Become a Sahayak

class BecomeSahayakSection extends StatelessWidget {
  const BecomeSahayakSection({super.key});

  @override
  Widget build(BuildContext context) {
    const steps = [
      'Add your details',
      'Upload ID & business info',
      'Create your password',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('How to Become a Sahayak'),
        SoftCard(
          gradient: AppColors.bannerGradient,
          borderColor: null,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Work and earn with SAHAYAK',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          steps[i],
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Register as a Sahayak',
                variant: AppButtonVariant.amber,
                height: 44,
                onPressed: () => context.push('/partner-signup/personal'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------------- FAQ

class HomeFaqSection extends StatelessWidget {
  const HomeFaqSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Frequently Asked Questions'),
        for (final f in FaqContent.homeFaqs)
          FaqTile(question: f.question, answer: f.answer),
      ],
    );
  }
}
