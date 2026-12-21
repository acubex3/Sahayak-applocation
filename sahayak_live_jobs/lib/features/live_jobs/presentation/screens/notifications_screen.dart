import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class LiveJobsNotificationsScreen extends ConsumerWidget {
  const LiveJobsNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsState = ref.watch(liveJobNotificationsProvider);

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  LiveJobsCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      textStyle: const TextStyle(fontSize: 10.5),
                    ),
                    icon: const Icon(Icons.done_all, size: 14),
                    onPressed: notificationsState.isLoading ||
                            !(notificationsState.valueOrNull?.any(
                                  (item) => item.isUnread,
                                ) ??
                                false)
                        ? null
                        : () async {
                            try {
                              await ref
                                  .read(liveJobsActionsProvider)
                                  .markNotificationsRead();
                            } on Exception catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not update notifications: $error',
                                  ),
                                ),
                              );
                            }
                          },
                    label: const Text(
                      'Mark all',
                      style: TextStyle(
                        color: LiveJobsColors.primaryDarkGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: notificationsState.when(
                loading: () => const LiveJobsLoadingState(),
                error: (error, _) => LiveJobsErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(liveJobNotificationsProvider),
                ),
                data: (notifications) => notifications.isEmpty
                    ? const Center(
                        child: Text(
                          'No Live Work notifications yet.',
                          style: TextStyle(
                            color: LiveJobsColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: notifications.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = notifications[index];
                          return LiveJobsCard(
                            borderColor: item.isUnread
                                ? LiveJobsColors.softGreenBorder
                                : LiveJobsColors.borderLight,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: LiveJobsColors.softGreenSurface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.work_outline_rounded,
                                    size: 18,
                                    color: LiveJobsColors.primaryDarkGreen,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    LiveJobsColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            item.timeAgo,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: LiveJobsColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.body,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: LiveJobsColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
