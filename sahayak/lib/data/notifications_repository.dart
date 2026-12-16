import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import 'models.dart';

/// Loads the signed-in user's notifications from notifications-service.
/// Admin broadcasts arrive as ordinary per-user rows, so one list call covers both.
class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;

  static const int pageLimit = 50;

  Future<List<AppNotification>> list({bool includeLiveJobs = false}) async {
    final res = await _api.get(
      ApiEndpoints.notifications,
      queryParams: {'limit': '$pageLimit'},
    );
    final data = res['data'] as Map<String, dynamic>;
    final items = (data['items'] as List).cast<Map<String, dynamic>>();
    final notifications = [for (final n in items) _fromJson(n)];
    if (includeLiveJobs) {
      final liveJobs = await _api.get('/live-jobs/notifications');
      for (final item in liveJobs['data'] as List) {
        final n = item as Map<String, dynamic>;
        final createdAt = DateTime.parse(n['createdAt'] as String).toLocal();
        notifications.add(
          AppNotification(
            id: n['id'] as String,
            title: n['title'] as String,
            body: n['body'] as String? ?? '',
            timeLabel: _relativeTime(createdAt.toIso8601String()),
            icon: Icons.work_outline_rounded,
            kind: NotificationKind.jobAlert,
            unread: n['unread'] as bool? ?? false,
            jobId: n['jobId'] as String?,
            source: NotificationSource.liveJobs,
            createdAt: createdAt,
          ),
        );
      }
    }
    notifications.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate == null) return bDate == null ? 0 : 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    final deduplicated = <String, AppNotification>{};
    for (final notification in notifications) {
      final key = notification.kind == NotificationKind.jobAlert
          ? 'job:${notification.jobId ?? ''}:${notification.title}:${notification.body}'
          : '${notification.source.name}:${notification.id}';
      if (!deduplicated.containsKey(key)) {
        deduplicated[key] = notification;
      }
    }
    return deduplicated.values.toList();
  }

  Future<void> markAllRead() => _api.post(ApiEndpoints.notificationsReadAll);

  Future<void> clearAll() async {
    await _api.delete(ApiEndpoints.notifications);
  }

  Future<void> markRead(AppNotification notification) async {
    final path = notification.source == NotificationSource.liveJobs
        ? '/live-jobs/notifications/${notification.id}/read'
        : ApiEndpoints.notificationRead(notification.id);
    await _api.put(path);
  }

  Future<void> delete(AppNotification notification) async {
    final path = notification.source == NotificationSource.liveJobs
        ? '/live-jobs/notifications/${notification.id}'
        : ApiEndpoints.notification(notification.id);
    await _api.delete(path);
  }

  static AppNotification _fromJson(Map<String, dynamic> n) {
    final kind = _kindFromWire(n['kind'] as String?);
    return AppNotification(
      id: n['id'] as String,
      title: n['title'] as String,
      body: n['body'] as String? ?? '',
      timeLabel: _relativeTime(n['createdAt'] as String?),
      icon: _iconFor(kind),
      kind: kind,
      unread: !(n['read'] as bool? ?? false),
      bookingId: n['bookingId'] as String?,
      createdAt: DateTime.parse(n['createdAt'] as String).toLocal(),
    );
  }

  static NotificationKind _kindFromWire(String? wire) => switch (wire) {
        'BOOKING' => NotificationKind.booking,
        'JOB_ALERT' => NotificationKind.jobAlert,
        'COMMISSION' => NotificationKind.commission,
        _ => NotificationKind.update,
      };

  static IconData _iconFor(NotificationKind kind) => switch (kind) {
        NotificationKind.booking => Icons.calendar_month_outlined,
        NotificationKind.jobAlert => Icons.assignment_outlined,
        NotificationKind.commission => Icons.payments_outlined,
        NotificationKind.update => Icons.campaign_outlined,
      };

  static String _relativeTime(String? iso) {
    if (iso == null) return '';
    final at = DateTime.parse(iso).toLocal();
    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${at.day} ${months[at.month - 1]} ${at.year}';
  }
}
