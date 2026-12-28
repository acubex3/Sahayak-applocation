import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/theme/app_colors.dart';

class LiveJobsBanner extends StatelessWidget {
  const LiveJobsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Green Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primary,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.work_outline_rounded,
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    '1–2 Day Quick Hire',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Free · 100 km radius',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Card Content
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 21, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Need help for 1–2 days?',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Post your temporary work and connect with nearby Sahayaks.',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: _LiveJobsAction(
                        label: 'Post a Job',
                        icon: Icons.add_rounded,
                        filled: true,
                        onTap: () =>
                            context.push('/live-jobs/post'),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: _LiveJobsAction(
                        label: 'Find Jobs',
                        icon: Icons.search_rounded,
                        filled: false,
                        onTap: () =>
                            context.push('/live-jobs'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: _LiveJobsAction(
                    label: 'My Work',
                    icon: Icons.assignment_outlined,
                    filled: false,
                    onTap: () => context.push('/live-jobs/my-work'),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => context.push('/live-jobs/subscriptions'),
                    icon: const Icon(
                      Icons.workspace_premium_outlined,
                      size: 18,
                    ),
                    label: const Text('Live Work plans'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveJobsAction extends StatelessWidget {
  const _LiveJobsAction({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
        side: filled
            ? BorderSide.none
            : const BorderSide(
                color: AppColors.primary,
                width: 2,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: filled ? Colors.white : AppColors.primary,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: filled ? Colors.white : AppColors.primary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
