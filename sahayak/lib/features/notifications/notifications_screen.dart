
import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key, this.partner = false});

  final bool partner;

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends ConsumerState<NotificationsScreen> {
  bool _showSwipeHint = true;

  bool _isCancelNotification(AppNotification n) {
    final text = '${n.title} ${n.body}'.toLowerCase();
    return text.contains('cancel') || text.contains('declin');
  }

  bool _isJobAlertSuccess(AppNotification n) {
    if (n.kind != NotificationKind.jobAlert) return false;

    final text = '${n.title} ${n.body}'.toLowerCase();

    return RegExp(
      r'\b(accepted|agreed|completed|success(?:fully)?)\b',
    ).hasMatch(text);
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('Clear all notifications?'),
        content: const Text(
          'Only notifications will be deleted. Your bookings and account data will remain unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await runUserAction(
      context,
      () => ref
          .read(notificationsProvider.notifier)
          .clearAll(),
    );
  }

  Future<void> _markAllRead() async {
    await runUserAction(
      context,
      () => ref
          .read(notificationsProvider.notifier)
          .markAllRead(),
    );
  }

  Future<void> _open(AppNotification n) async {
    if (n.unread) {
      await runUserAction(
        context,
        () => ref
            .read(notificationsProvider.notifier)
            .markRead(n),
      );
    }

    if (n.source == NotificationSource.liveJobs &&
        n.jobId != null &&
        mounted) {
      context.push('/live-jobs/details/${n.jobId}');
      return;
    }

    final id = n.bookingId;

    if (id == null || !mounted) return;

    context.push(
      widget.partner
          ? '/p/booking/$id'
          : '/booking/$id',
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);

    final all = async.value ?? const <AppNotification>[];
    final list = all;

    final hasUnread =
        list.any((notification) => notification.unread);

    return Scaffold(
      body: ScrollPage(
        children: [
          PageHeader(
            title: 'Notifications',
            fallback: widget.partner ? '/p/home' : '/home',

            // Updated notification options menu
            trailing: PopupMenuButton<String>(
              tooltip: 'Notification options',
              icon: const Icon(
                Icons.more_vert,
                color: AppColors.primary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 4,
              onSelected: (value) {
                if (value == 'read') {
                  _markAllRead();
                } else if (value == 'clear') {
                  _clearAll();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  value: 'read',
                  enabled: hasUnread,
                  child: Row(
                    children: [
                      Icon(
                        Icons.done_all,
                        size: 19,
                        color: hasUnread
                            ? AppColors.primary
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 10),
                      const Text('Mark all as read'),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'clear',
                  enabled: list.isNotEmpty,
                  child: const Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 19,
                        color: AppColors.error,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Clear all',
                        style: TextStyle(
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (_showSwipeHint)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: -12, end: 12),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeInOut,
              onEnd: () {
                if (mounted) {
                  setState(() => _showSwipeHint = false);
                }
              },
              builder: (context, offset, child) => SoftCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Transform.translate(
                      offset: Offset(offset, 0),
                      child: const Icon(
                        Icons.swipe_right,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Swipe right to delete',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (_showSwipeHint)
            const SizedBox(height: 8),

          if (async.isLoading && !async.hasValue)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),

          if (async.hasError && !async.hasValue)
            ErrorState(
              error: async.error!,
              onRetry: () =>
                  ref.invalidate(notificationsProvider),
            ),

          if (async.hasValue && list.isEmpty)
            const EmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'No notifications',
              message: 'You are all caught up.',
            ),

          for (final n in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey('${n.source.name}:${n.id}'),

                direction: DismissDirection.startToEnd,

                background: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(
                      AppRadius.lg,
                    ),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                ),

                confirmDismiss: (_) async {
                  try {
                    await ref
                        .read(notificationsProvider.notifier)
                        .delete(n);

                    ref
                        .read(notificationsProvider.notifier)
                        .removeLocal(n);

                    ref.invalidate(notificationsProvider);

                    return true;
                  } catch (error) {
                    if (context.mounted) {
                      showToast(
                        context,
                        'Could not delete notification: $error',
                      );
                    }
                    return false;
                  }
                },

                onDismissed: (_) {
                  ref
                      .read(notificationsProvider.notifier)
                      .removeLocal(n);
                },

                child: SoftCard(
                  onTap: () => _open(n),
                  padding: const EdgeInsets.all(12),

                  color: _isCancelNotification(n)
                      ? AppColors.errorBg
                      : Colors.white,

                  borderColor: _isCancelNotification(n)
                      ? AppColors.error
                      : AppColors.border,

                  child: Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: n.highlight
                              ? AppColors.accent
                              : AppColors.chip,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          n.icon,
                          size: 18,
                          color: n.highlight
                              ? AppColors.primaryDark
                              : AppColors.primary,
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.title,
                              style: AppText.title,
                            ),

                            const SizedBox(height: 2),

                            Text(
                              n.body,
                              style: AppText.body.copyWith(
                                fontSize: 11,
                                color: _isJobAlertSuccess(n)
                                    ? AppColors.success
                                    : null,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Text(
                              n.timeLabel,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.info,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (n.unread)
                        Container(
                          margin: const EdgeInsets.only(
                            top: 4,
                            left: 6,
                          ),
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
