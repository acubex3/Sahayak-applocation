import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/route_names.dart';
import '../../core/services/app_prefs.dart';
import '../../core/services/push_service.dart';
import '../../core/services/permission_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Minimal, production-grade splash screen:
/// - Clean white background
/// - Original SAHAYAK logo centered without distortion
/// - Seamless 60 FPS right-to-left service category icon marquee below
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _marqueeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Keep push setup ahead of session restoration while showing the splash.
    final results = await Future.wait<dynamic>([
      AppPrefs.onboardingSeen(),
      Future<void>.delayed(const Duration(milliseconds: 1100)),
      PushService.initialize().catchError((_) {}),
    ]);
    final seen = results[0] as bool;
    if (!mounted || _navigated) return;
    // Wait for the saved session so a returning user lands on their home screen.
    final session = await ref.read(sessionProvider.notifier).restore();
    if (!mounted || _navigated) return;
    if (!kIsWeb && !await AppPrefs.startupPermissionsAsked()) {
      await AppPrefs.setStartupPermissionsAsked();
      if (!mounted) return;
      await PermissionService.ensure(context, AppPermission.notifications);
      if (!mounted) return;
      await PermissionService.ensure(context, AppPermission.location);
      if (!mounted) return;
      await PermissionService.ensure(context, AppPermission.notificationPolicy);
      if (!mounted) return;
    }
    if (!mounted) return;
    _navigated = true;

    final target = switch (session.role) {
      UserRole.customer => RouteNames.customerHome,
      UserRole.partner => RouteNames.partnerHome,
      UserRole.guest => seen ? RouteNames.guestHome : RouteNames.onboarding,
    };

    context.go(target);
  }

  @override
  void dispose() {
    _marqueeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final logoSize = (width * 0.40).clamp(120.0, 190.0);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: 'SAHAYAK logo',
                    child: Image.asset(
                      'assets/images/logo_icon.png',
                      width: logoSize,
                      height: logoSize,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _ServiceIconMarquee(
                    controller: _marqueeController,
                    width: (width * 0.68).clamp(200.0, 280.0),
                  ),
                ],
              ),
            ),
            const Positioned(
              bottom: 28,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Powered by',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'AcubeX',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceIconMarquee extends StatelessWidget {
  const _ServiceIconMarquee({required this.controller, required this.width});

  final AnimationController controller;
  final double width;

  static const List<IconData> _icons = [
    Icons.electrical_services, // Electrician
    Icons.plumbing, // Plumbing
    Icons.ac_unit, // AC repair
    Icons.cleaning_services, // Cleaning
    Icons.handyman, // Carpenter
    Icons.directions_car, // Vehicle services
  ];

  static const double _slotWidth = 44.0;

  @override
  Widget build(BuildContext context) {
    final cycleWidth = _icons.length * _slotWidth;

    return SizedBox(
      width: width,
      height: 36,
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: [0.0, 0.14, 0.86, 1.0],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              // Moves continuously right-to-left across one full icon cycle.
              final dx = -controller.value * cycleWidth;
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              maxWidth: double.infinity,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var copy = 0; copy < 2; copy++)
                    for (final icon in _icons)
                      SizedBox(
                        width: _slotWidth,
                        child: Center(
                          child: Icon(icon, size: 20, color: AppColors.primary),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
