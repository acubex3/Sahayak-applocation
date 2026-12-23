import 'dart:math' as math;

import 'package:flutter/material.dart';

class RajuRobotButton extends StatefulWidget {
  const RajuRobotButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  State<RajuRobotButton> createState() => _RajuRobotButtonState();
}

class _RajuRobotButtonState extends State<RajuRobotButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open Raju AI',
      child: Tooltip(
        message: 'Chat with Raju AI',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            customBorder: const StadiumBorder(),
            child: SizedBox(
              width: 84,
              height: 112,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final phase = _controller.value;
                  return Transform.translate(
                    offset: Offset(
                      0,
                      -math.max(0, math.sin(phase * math.pi * 4)) * 4,
                    ),
                    child: Transform.rotate(
                      angle: math.sin(phase * math.pi * 2) * 0.035,
                      child: CustomPaint(
                        painter: _RajuRobotPainter(phase: phase),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RajuRobotPainter extends CustomPainter {
  const _RajuRobotPainter({required this.phase});

  final double phase;

  static const _outline = Color(0xFF17324D);
  static const _blue = Color(0xFF1D6FB5);
  static const _lightBlue = Color(0xFF8DD8F4);
  static const _white = Color(0xFFF5FBFF);
  static const _dark = Color(0xFF102944);
  static const _gold = Color(0xFFFFC84A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 80, size.height / 112);

    final wave = math.sin(phase * math.pi * 2);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(40, 106), width: 34, height: 5),
      Paint()..color = _outline.withValues(alpha: 0.16),
    );

    _drawLimb(canvas, const Offset(30, 69), const Offset(27, 84), _outline, 9);
    _drawLimb(canvas, const Offset(30, 69), const Offset(27, 84), _blue, 5);
    _drawLimb(canvas, const Offset(50, 69), const Offset(53, 84), _outline, 9);
    _drawLimb(canvas, const Offset(50, 69), const Offset(53, 84), _blue, 5);
    _drawFoot(canvas, const Rect.fromLTRB(18, 82, 35, 94));
    _drawFoot(canvas, const Rect.fromLTRB(45, 82, 62, 94));

    _drawLimb(canvas, const Offset(27, 51), const Offset(18, 62), _outline, 9);
    _drawLimb(canvas, const Offset(27, 51), const Offset(18, 62), _blue, 5);
    canvas.drawCircle(const Offset(18, 62), 4.5, Paint()..color = _lightBlue);
    _drawLimb(
      canvas,
      const Offset(53, 51),
      Offset(63, 43 + wave * 1.2),
      _outline,
      9,
    );
    _drawLimb(
      canvas,
      Offset(63, 43 + wave * 1.2),
      Offset(67, 32 + wave * 1.2),
      _outline,
      8,
    );
    _drawLimb(
      canvas,
      const Offset(53, 51),
      Offset(63, 43 + wave * 1.2),
      _blue,
      5,
    );
    _drawLimb(
      canvas,
      Offset(63, 43 + wave * 1.2),
      Offset(67, 32 + wave * 1.2),
      _lightBlue,
      4.5,
    );
    canvas.drawCircle(
      Offset(67, 30 + wave * 1.2),
      6,
      Paint()
        ..color = _white
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(67, 30 + wave * 1.2),
      6,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    for (var finger = 0; finger < 3; finger++) {
      final x = 63 + finger * 3.5;
      canvas.drawLine(
        Offset(x, 27 + wave),
        Offset(x - 1, 23 + wave),
        Paint()
          ..color = _outline
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }

    _drawRRect(
      canvas,
      const Rect.fromLTRB(24, 45, 56, 76),
      9,
      _white,
      _outline,
      2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(32, 53, 48, 68),
        const Radius.circular(4),
      ),
      Paint()..color = _dark,
    );
    canvas.drawCircle(const Offset(36, 58), 1.5, Paint()..color = _lightBlue);
    canvas.drawCircle(const Offset(43, 58), 1.5, Paint()..color = _lightBlue);
    _drawLabel(canvas, 'AI', const Offset(40, 65));

    canvas.drawLine(
      const Offset(40, 19),
      const Offset(40, 11),
      Paint()
        ..color = _outline
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(40, 9), 4, Paint()..color = _lightBlue);
    canvas.drawCircle(
      const Offset(40, 9),
      4,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawRRect(
      canvas,
      const Rect.fromLTRB(21, 16, 59, 47),
      12,
      _white,
      _outline,
      2,
    );
    canvas.drawCircle(const Offset(21, 32), 5, Paint()..color = _blue);
    canvas.drawCircle(const Offset(59, 32), 5, Paint()..color = _blue);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(26, 21, 54, 41),
        const Radius.circular(8),
      ),
      Paint()..color = _dark,
    );
    canvas.drawCircle(const Offset(34, 30), 3, Paint()..color = _lightBlue);
    canvas.drawCircle(const Offset(46, 30), 3, Paint()..color = _lightBlue);
    canvas.drawArc(
      const Rect.fromLTRB(35, 32, 45, 38),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = _lightBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(29, 43), 1.5, Paint()..color = _gold);
    canvas.drawCircle(const Offset(51, 43), 1.5, Paint()..color = _gold);
    canvas.restore();
  }

  void _drawLimb(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    double width,
  ) {
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFoot(Canvas canvas, Rect rect) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()..color = _blue,
    );
    canvas.drawLine(
      Offset(rect.left + 2, rect.bottom - 1),
      Offset(rect.right - 2, rect.bottom - 1),
      Paint()
        ..color = _gold
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawRRect(
    Canvas canvas,
    Rect rect,
    double radius,
    Color fill,
    Color stroke,
    double strokeWidth,
  ) {
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(shape, Paint()..color = fill);
    canvas.drawRRect(
      shape,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  void _drawLabel(Canvas canvas, String text, Offset center) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: _white,
          fontSize: 7,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _RajuRobotPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
