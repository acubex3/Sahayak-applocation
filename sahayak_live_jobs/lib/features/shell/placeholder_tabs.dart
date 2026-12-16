import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../live_jobs/presentation/theme/live_jobs_theme.dart';
import '../live_jobs/presentation/widgets/live_jobs_widgets.dart';

/// Standalone placeholders for Home, Categories, and Settings tabs.
/// Do NOT overwrite your existing SAHAYAK tabs when merging `features/live_jobs/`.
class HomePlaceholderTab extends StatelessWidget {
  const HomePlaceholderTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('SAHAYAK Home'),
        backgroundColor: LiveJobsColors.cardWhite,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: LiveJobsCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SAHAYAK — Every Skill. Every Service. One Platform.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Standalone launcher tab. Tap below to jump to Live Jobs.',
                style: TextStyle(color: LiveJobsColors.textSecondary),
              ),
              const SizedBox(height: 14),
              LiveJobsPrimaryButton(
                label: 'Open Live Jobs',
                onPressed: () => context.go('/live-jobs'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoriesPlaceholderTab extends StatelessWidget {
  const CategoriesPlaceholderTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Categories'),
        backgroundColor: LiveJobsColors.cardWhite,
      ),
      body: const Center(
        child: Text(
          'Existing SAHAYAK Categories Module',
          style: TextStyle(color: LiveJobsColors.textSecondary),
        ),
      ),
    );
  }
}

class SettingsPlaceholderTab extends StatelessWidget {
  const SettingsPlaceholderTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: LiveJobsColors.cardWhite,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LiveJobsCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.assignment_outlined),
                  title: const Text('My Posted Jobs (Client)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/live-jobs/my-posted'),
                ),
                ListTile(
                  leading: const Icon(Icons.handyman_outlined),
                  title: const Text('My Work (Sahayaka)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/live-jobs/my-work'),
                ),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Live Jobs Earnings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/live-jobs/earnings'),
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: const Text('My SAHAYAK Usage & Billing'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/live-jobs/billing'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
