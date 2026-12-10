import 'package:flutter/material.dart';

/// Standard scrolling page body with safe-area handling and bottom clearance
/// for the floating navigation bar.
class ScrollPage extends StatelessWidget {
  const ScrollPage({
    super.key,
    required this.children,
    this.padding,
    this.onRefresh,
  });

  /// Space the floating nav bar occupies above the system inset.
  static const double navClearance = 100;

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    // The page ignores the bottom safe area, so add the system inset (gesture
    // or 3-button bar) to the nav clearance or the last button hides behind it.
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final list = ListView(
      padding: padding ?? EdgeInsets.fromLTRB(16, 12, 16, navClearance + inset),
      physics: const AlwaysScrollableScrollPhysics(),
      children: children,
    );
    return SafeArea(
      bottom: false,
      child: onRefresh == null
          ? list
          : RefreshIndicator(onRefresh: onRefresh!, child: list),
    );
  }
}
