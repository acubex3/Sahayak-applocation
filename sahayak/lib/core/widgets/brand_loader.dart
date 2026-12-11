import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Pulsing ring loader with an optional message, used while the app works in the background.
class BrandLoader extends StatefulWidget {
  const BrandLoader({super.key, this.message, this.size = 64});

  final String? message;
  final double size;

  @override
  State<BrandLoader> createState() => _BrandLoaderState();
}

class _BrandLoaderState extends State<BrandLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 1 - t,
                    child: Container(
                      width: widget.size * (0.5 + 0.5 * t),
                      height: widget.size * (0.5 + 0.5 * t),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.18),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: widget.size * 0.62,
                    height: widget.size * 0.62,
                    child: const CircularProgressIndicator(
                      strokeWidth: 3.5,
                      color: AppColors.primary,
                    ),
                  ),
                  Icon(
                    Icons.handyman_outlined,
                    size: widget.size * 0.26,
                    color: AppColors.primary,
                  ),
                ],
              );
            },
          ),
        ),
        if (widget.message != null) ...[
          const SizedBox(height: 14),
          Text(
            widget.message!,
            textAlign: TextAlign.center,
            style: AppText.title,
          ),
        ],
      ],
    );
  }
}

/// Dims the screen and shows a [BrandLoader] while [visible] is true, blocking taps.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({
    super.key,
    required this.visible,
    required this.child,
    this.message = 'Please wait...',
  });

  final bool visible;
  final Widget child;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (visible)
          Positioned.fill(
            child: AbsorbPointer(
              child: Container(
                color: Colors.white.withValues(alpha: 0.86),
                alignment: Alignment.center,
                child: BrandLoader(message: message),
              ),
            ),
          ),
      ],
    );
  }
}
