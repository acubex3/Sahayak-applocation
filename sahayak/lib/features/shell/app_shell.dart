import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/services/incoming_booking_alert_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pill_nav_bar.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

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
  Timer? _bookingPoll;
  final Set<String> _dismissedBookingIds = {};
  String? _activeAlertBookingId;
  bool _alertDialogOpen = false;
  bool _alertDialogVisible = false;
  bool _initialAlertCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    _bookingPoll = Timer.periodic(
      const Duration(seconds: 20),
      (_) {
        if (ref.read(sessionProvider).role == UserRole.partner) {
          unawaited(ref.read(bookingStoreProvider.notifier).silentRefresh());
        }
      },
    );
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
    final pending = bookings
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
    _activeAlertBookingId = booking.id;
    _alertDialogOpen = true;
    unawaited(IncomingBookingAlertService.start());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_alertDialogOpen) return;
      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          _alertDialogVisible = true;
          return AlertDialog(
            title: const Text('New booking request'),
            content: Text(
              '${booking.reference} for ${booking.service} is waiting for your response.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Dismiss'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  if (mounted) context.push('/p/booking/${booking.id}');
                },
                child: const Text('View request'),
              ),
            ],
          );
        },
      ).whenComplete(() {
        if (_activeAlertBookingId == booking.id) {
          _dismissedBookingIds.add(booking.id);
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
    final width = MediaQuery.sizeOf(context).width;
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
                right: width < 360 ? 12 : 18,
                bottom: 86 + safeBottom,
                child: AnimatedSlide(
                  offset: _navVisible ? Offset.zero : const Offset(0, 1.5),
                  duration: const Duration(milliseconds: 240),
                  child: Semantics(
                    button: true,
                    label: 'Open Raju AI',
                    child: InkWell(
                      onTap: () => context.push('/raju'),
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        width: width < 360 ? 48 : 56,
                        height: width < 360 ? 48 : 56,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, Color(0xFF63B88A)],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x24004D32),
                              blurRadius: 16,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.smart_toy_rounded,
                          color: Colors.white,
                          size: width < 360 ? 24 : 28,
                        ),
                      ),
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
