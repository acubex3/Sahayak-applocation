import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/services/incoming_booking_alert_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_nav_bar.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../raju/raju_robot_button.dart';

class IncomingBookingRequestDialog extends StatefulWidget {
  const IncomingBookingRequestDialog({
    super.key,
    required this.booking,
    required this.currentIndex,
    required this.total,
    required this.onAccept,
    required this.onDecline,
  });

  final Booking booking;
  final int currentIndex;
  final int total;
  final Future<void> Function() onAccept;
  final Future<void> Function() onDecline;

  @override
  State<IncomingBookingRequestDialog> createState() =>
      _IncomingBookingRequestDialogState();
}

class _IncomingBookingRequestDialogState
    extends State<IncomingBookingRequestDialog> {
  bool _working = false;
  String? _error;

  String get _area {
    final parts = widget.booking.address
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'Area not shared';
    return parts.first.length > 32
        ? '${parts.first.substring(0, 32)}…'
        : parts.first;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'We could not update the request. Check your connection and try again.';
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final date = MaterialLocalizations.of(
      context,
    ).formatMediumDate(booking.scheduledAt.toLocal());
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(booking.scheduledAt.toLocal()));
    return PopScope(
      canPop: false,
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.currentIndex} of ${widget.total}',
              style: AppText.caption.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 4),
            const Text(
              'New booking request',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(booking.service, style: AppText.title.copyWith(fontSize: 18)),
            const SizedBox(height: 12),
            Text('$date · $time'),
            const SizedBox(height: 6),
            Text(_area),
            if (booking.requirements.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                booking.requirements.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            Text(
              rupees(booking.baseAmount),
              style: AppText.mono(
                size: 22,
                color: AppColors.primary,
                weight: FontWeight.w800,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          AppButton(
            label: _working ? 'Accepting...' : 'Accept',
            onPressed: _working ? null : () => _run(widget.onAccept),
          ),
          const SizedBox(height: 8),
          AppButton(
            label: _working ? 'Please wait...' : 'Decline',
            variant: AppButtonVariant.outline,
            onPressed: _working ? null : () => _run(widget.onDecline),
          ),
        ],
      ),
    );
  }
}

/// Hosts the floating bottom navigation for the guest, customer and partner
/// tab sets, hiding smoothly on downward scroll and reappearing on upward scroll.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.shell,
    required this.items,
    this.showRaju = false,
  });
  final StatefulNavigationShell shell;
  final List<NavItem> items;
  final bool showRaju;

  static const guestItems = [
    NavItem('Home', Icons.home_outlined, Icons.home),
    NavItem('Search', Icons.search, Icons.search),
    NavItem('Profile', Icons.person_outline, Icons.person),
  ];

  static const customerItems = [
    NavItem('Home', Icons.home_outlined, Icons.home),
    NavItem('Search', Icons.search, Icons.search),
    NavItem('Bookings', Icons.calendar_month_outlined, Icons.calendar_month),
    NavItem('Profile', Icons.person_outline, Icons.person),
  ];

  static const partnerItems = [
    NavItem('Home', Icons.home_outlined, Icons.home),
    NavItem('Bookings', Icons.assignment_outlined, Icons.assignment),
    NavItem('Earnings', Icons.payments_outlined, Icons.payments),
    NavItem('Profile', Icons.person_outline, Icons.person),
  ];

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _navVisible = true;
  bool _rajuOnRight = true;
  Timer? _bookingPoll;
  final Set<String> _dismissedBookingIds = {};
  String? _activeAlertBookingId;
  bool _alertDialogOpen = false;
  bool _alertDialogVisible = false;
  bool _initialAlertCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    _bookingPoll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (ref.read(sessionProvider).role == UserRole.partner) {
        unawaited(ref.read(bookingStoreProvider.notifier).silentRefresh());
      }
    });
  }

  @override
  void dispose() {
    _bookingPoll?.cancel();
    unawaited(IncomingBookingAlertService.stop());
    super.dispose();
  }

  void _syncIncomingRequests(List<Booking> bookings) {
    final session = ref.read(sessionProvider);
    if (session.role != UserRole.partner) {
      _closeIncomingAlert();
      return;
    }
    final pending =
        bookings
            .where(
              (booking) =>
                  booking.sahayakId == session.id &&
                  booking.status == BookingStatus.pending,
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final pendingIds = pending.map((booking) => booking.id).toSet();
    _dismissedBookingIds.removeWhere((id) => !pendingIds.contains(id));

    final activeId = _activeAlertBookingId;
    if (activeId != null && pending.any((booking) => booking.id == activeId)) {
      return;
    }
    if (activeId != null) _closeIncomingAlert();

    Booking? next;
    for (final booking in pending) {
      if (!_dismissedBookingIds.contains(booking.id)) {
        next = booking;
        break;
      }
    }
    if (next != null) _showIncomingAlert(next);
  }

  void _showIncomingAlert(Booking booking) {
    if (!mounted || _alertDialogOpen) return;
    final partnerBookings = ref.read(bookingStoreProvider);
    final session = ref.read(sessionProvider);
    final pending =
        partnerBookings
            .where(
              (item) =>
                  item.sahayakId == session.id &&
                  item.status == BookingStatus.pending &&
                  !_dismissedBookingIds.contains(item.id),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final index = pending.indexWhere((item) => item.id == booking.id);
    _activeAlertBookingId = booking.id;
    _alertDialogOpen = true;
    unawaited(IncomingBookingAlertService.start());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_alertDialogOpen) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => IncomingBookingRequestDialog(
          booking: booking,
          currentIndex: index < 0 ? 1 : index + 1,
          total: pending.length,
          onAccept: () async {
            await ref.read(bookingStoreProvider.notifier).accept(booking.id);
          },
          onDecline: () async {
            await ref.read(bookingStoreProvider.notifier).decline(booking.id);
          },
        ),
      ).whenComplete(() {
        if (_activeAlertBookingId == booking.id) {
          _activeAlertBookingId = null;
        }
        _alertDialogOpen = false;
        _alertDialogVisible = false;
        unawaited(IncomingBookingAlertService.stop());
        if (mounted) _syncIncomingRequests(ref.read(bookingStoreProvider));
      });
    });
  }

  void _closeIncomingAlert() {
    final activeId = _activeAlertBookingId;
    if (activeId != null) _dismissedBookingIds.add(activeId);
    _activeAlertBookingId = null;
    _alertDialogOpen = false;
    unawaited(IncomingBookingAlertService.stop());
    if (_alertDialogVisible) {
      _alertDialogVisible = false;
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  void _setNavVisible(bool visible) {
    if (_navVisible == visible) return;
    setState(() => _navVisible = visible);
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    // Short pages only scroll through their bottom padding; keep the bar so it
    // never hides while the content is already fully visible.
    if (notification.metrics.pixels <= 8 ||
        notification.metrics.maxScrollExtent <= ScrollPage.navClearance + 40) {
      _setNavVisible(true);
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (delta > 0.5) {
        _setNavVisible(false);
      } else if (delta < -0.5) {
        _setNavVisible(true);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<Booking>>(bookingStoreProvider, (_, bookings) {
      _syncIncomingRequests(bookings);
    });
    ref.listen<Session>(sessionProvider, (_, session) {
      if (session.role != UserRole.partner) _closeIncomingAlert();
    });
    if (!_initialAlertCheckScheduled) {
      _initialAlertCheckScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncIncomingRequests(ref.read(bookingStoreProvider));
      });
    }
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: widget.shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _setNavVisible(true);
          widget.shell.goBranch(0);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                const OfflineBanner(),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScrollNotification,
                    child: widget.shell,
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                ignoring: !_navVisible,
                child: AnimatedSlide(
                  offset: _navVisible ? Offset.zero : const Offset(0, 1.35),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _navVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: PillNavBar(
                      items: widget.items,
                      index: widget.shell.currentIndex,
                      onTap: (i) {
                        _setNavVisible(true);
                        widget.shell.goBranch(
                          i,
                          initialLocation: i == widget.shell.currentIndex,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            if (widget.showRaju && !keyboardOpen)
              Positioned(
                right: _rajuOnRight ? 12 : null,
                left: _rajuOnRight ? null : 12,
                bottom: 86 + safeBottom,
                child: GestureDetector(
                  onHorizontalDragEnd: (details) {
                    setState(
                      () => _rajuOnRight = (details.primaryVelocity ?? 0) >= 0
                          ? true
                          : false,
                    );
                  },
                  child: AnimatedSlide(
                    offset: _navVisible ? Offset.zero : const Offset(0, 1.5),
                    duration: const Duration(milliseconds: 240),
                    child: RajuRobotButton(
                      mascotOnRight: _rajuOnRight,
                      onTap: () async {
                        await context.push<void>('/raju');
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
