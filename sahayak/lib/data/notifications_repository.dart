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

  Future<List<AppNotification>> list() async {
    final res = await _api.get(
      ApiEndpoints.notifications,
      queryParams: {'limit': '$pageLimit'},
    );
    final data = res['data'] as Map<String, dynamic>;
    final items = (data['items'] as List).cast<Map<String, dynamic>>();
    return [for (final n in items) _fromJson(n)];
  }

  Future<void> markRead(String id) =>
      _api.put(ApiEndpoints.notificationRead(id));

  Future<void> markAllRead() => _api.post(ApiEndpoints.notificationsReadAll);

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
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${at.day} ${months[at.month - 1]} ${at.year}';
  }
}
