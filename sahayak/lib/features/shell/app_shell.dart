import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/widgets/pill_nav_bar.dart';
import '../../core/widgets/scroll_page.dart';

/// Hosts the floating bottom navigation for the guest, customer and partner
/// tab sets, hiding smoothly on downward scroll and reappearing on upward scroll.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.shell, required this.items});
  final StatefulNavigationShell shell;
  final List<NavItem> items;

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
    NavItem('Jobs', Icons.assignment_outlined, Icons.assignment),
    NavItem('Earnings', Icons.payments_outlined, Icons.payments),
    NavItem('Profile', Icons.person_outline, Icons.person),
  ];

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _navVisible = true;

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
          ],
        ),
      ),
    );
  }
}
