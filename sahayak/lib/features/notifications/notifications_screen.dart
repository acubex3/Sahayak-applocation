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

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _tab = 0;

  List<String> get _labels => widget.partner
      ? const ['All', 'Job Alerts', 'Commission']
      : const ['All', 'Bookings', 'Updates'];

  NotificationKind? get _tabKind {
    if (_tab == 0) return null;
    if (widget.partner) {
      return _tab == 1
          ? NotificationKind.jobAlert
          : NotificationKind.commission;
    }
    return _tab == 1 ? NotificationKind.booking : NotificationKind.update;
  }

  Future<void> _open(AppNotification n) async {
    if (n.unread) {
      await runUserAction(context,
          () => ref.read(notificationsProvider.notifier).markRead(n.id));
    }
    final id = n.bookingId;
    if (id == null || !mounted) return;
    context.push(widget.partner ? '/p/booking/$id' : '/booking/$id');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final all = async.value ?? const <AppNotification>[];
    final kind = _tabKind;
    final list = kind == null ? all : all.where((n) => n.kind == kind).toList();

    return Scaffold(
      body: ScrollPage(
        children: [
          PageHeader(
            title: 'Notifications',
            fallback: widget.partner ? '/p/home' : '/home',
            trailing: GestureDetector(
              onTap: () => runUserAction(context,
                  () => ref.read(notificationsProvider.notifier).markAllRead()),
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SegmentTabs(
            labels: _labels,
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 12),
          if (async.isLoading && !async.hasValue)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (async.hasError && !async.hasValue)
            ErrorState(
                error: async.error!,
                onRetry: () => ref.invalidate(notificationsProvider)),
          if (async.hasValue && list.isEmpty)
            const EmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'No notifications',
              message: 'You are all caught up.',
            ),
          for (final n in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SoftCard(
                onTap: () => _open(n),
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: n.highlight ? AppColors.accent : AppColors.chip,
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(
                            n.body,
                            style: AppText.body.copyWith(fontSize: 11),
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
                        margin: const EdgeInsets.only(top: 4, left: 6),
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
        ],
      ),
    );
  }
}
