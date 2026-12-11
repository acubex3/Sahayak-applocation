import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/app_prefs.dart';
import '../../core/services/permission_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';

class _Page {
  const _Page(this.title, this.body, this.icon, this.floats);
  final String title;
  final String body;
  final IconData icon;
  final List<IconData> floats;
}

const _pages = [
  _Page(
    'Find Trusted Services',
    'Discover service providers for your everyday needs, all in one place.',
    Icons.search,
    [Icons.plumbing, Icons.electrical_services, Icons.cleaning_services],
  ),
  _Page(
    'Book Services Easily',
    'Choose a suitable Sahayak, pick a time and submit your booking in a few taps.',
    Icons.event_available,
    [Icons.calendar_month, Icons.payments_outlined, Icons.star_border],
  ),
  _Page(
    'Track Your Service',
    'Stay informed about acceptance, arrival and service progress.',
    Icons.route,
    [
      Icons.notifications_active_outlined,
      Icons.verified_user_outlined,
      Icons.schedule,
    ],
  ),
  _Page(
    'Work and Earn with SAHAYAK',
    'Register as a Sahayak and connect with customers around you.',
    Icons.handyman,
    [
      Icons.groups_outlined,
      Icons.trending_up,
      Icons.workspace_premium_outlined,
    ],
  ),
];

/// First-launch intro. Also reachable later from Profile > App Tour (`replay`).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await AppPrefs.setOnboardingSeen();
    if (!mounted) return;
    if (widget.replay) {
      context.canPop() ? context.pop() : context.go('/g/home');
      return;
    }
    // Ask for notifications at a natural moment, with an explanation first.
    await PermissionService.ensure(context, AppPermission.notifications);
    if (mounted) context.go('/g/home');
  }

  void _next() {
    if (_index == _pages.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: Row(
                children: [
                  const SahayakLogo(height: 34),
                  const Spacer(),
                  if (!last)
                    TextButton(
                      onPressed: _finish,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _OnboardingPage(page: _pages[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: AppButton(
                label: last ? 'Get Started' : 'Next',
                height: 50,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.page});
  final _Page page;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = (c.maxHeight * 0.5).clamp(160.0, 260.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Illustration(page: page, size: size),
                const SizedBox(height: 28),
                Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: AppText.h1,
                ),
                const SizedBox(height: 10),
                Text(
                  page.body,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(fontSize: 13.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.page, required this.size});
  final _Page page;
  final double size;

  Widget _float(IconData icon, Alignment a, Color bg, Color fg) => Align(
    alignment: a,
    child: Container(
      width: size * 0.2,
      height: size * 0.2,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.1, color: fg),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Center(
            child: Container(
              width: size * 0.9,
              height: size * 0.9,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE4EDDC), Color(0xFFB9E6A5)],
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: size * 0.55,
              height: size * 0.55,
              decoration: BoxDecoration(
                gradient: AppColors.bannerGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(page.icon, size: size * 0.28, color: Colors.white),
            ),
          ),
          _float(
            page.floats[0],
            const Alignment(-0.95, -0.55),
            Colors.white,
            AppColors.primary,
          ),
          _float(
            page.floats[1],
            const Alignment(0.95, -0.2),
            AppColors.accent,
            AppColors.primaryDark,
          ),
          _float(
            page.floats[2],
            const Alignment(-0.6, 0.95),
            Colors.white,
            AppColors.primary,
          ),
        ],
      ),
    );
  }
}
