import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/theme/app_colors.dart';

class LiveJobsBanner extends StatelessWidget {
  const LiveJobsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.work_outline_rounded,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.all(Radius.circular(99)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          'Available within your selected radius',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 10,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Live Work',
                      maxLines: 1,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 23,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Need temporary help today? Connect instantly with nearby verified Sahayaks.',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _LiveJobsAction(
                  label: 'Post Work',
                  icon: Icons.add_rounded,
                  filled: true,
                  onTap: () => context.push('/live-jobs/post'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LiveJobsAction(
                  label: 'Find Work',
                  icon: Icons.search_rounded,
                  filled: false,
                  onTap: () => context.push('/live-jobs'),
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
              icon: const Icon(Icons.workspace_premium_outlined, size: 18),
              label: const Text('Live Work plans'),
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
      color: filled ? AppColors.primary : AppColors.successBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 54,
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
                    fontSize: 13,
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
