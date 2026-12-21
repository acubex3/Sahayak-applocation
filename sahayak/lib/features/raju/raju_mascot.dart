import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class RajuMascot extends StatelessWidget {
  const RajuMascot({
    required this.phase,
    required this.blink,
    required this.waving,
    required this.listening,
    required this.speaking,
    required this.smiling,
    required this.sleeping,
    required this.dancing,
    required this.dancePhase,
    required this.onTap,
    super.key,
  });

  final double phase;
  final double blink;
  final bool waving;
  final bool listening;
  final bool speaking;
  final bool smiling;
  final bool sleeping;
  final bool dancing;
  final double dancePhase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Raju cartoon assistant. Tap to watch him dance.',
      child: Tooltip(
        message: 'Tap Raju to dance',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 54,
            height: 66,
            child: CustomPaint(
              painter: _RajuMascotPainter(
                phase: phase,
                blink: blink,
                waving: waving,
                listening: listening,
                speaking: speaking,
                smiling: smiling,
                sleeping: sleeping,
                dancing: dancing,
                dancePhase: dancePhase,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RajuMascotPainter extends CustomPainter {
  const _RajuMascotPainter({
    required this.phase,
    required this.blink,
    required this.waving,
    required this.listening,
    required this.speaking,
    required this.smiling,
    required this.sleeping,
    required this.dancing,
    required this.dancePhase,
  });

  final double phase;
  final double blink;
  final bool waving;
  final bool listening;
  final bool speaking;
  final bool smiling;
  final bool sleeping;
  final bool dancing;
  final double dancePhase;

  static const _outline = Color(0xFF17324D);
  static const _skin = Color(0xFFFFD6B0);
  static const _hair = Color(0xFF30231F);
  static const _canvasSize = Size(72, 92);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / _canvasSize.width,
      size.height / _canvasSize.height,
    );

    final bounce =
        math.sin(phase * math.pi * 2) * 1.6 +
        (dancing ? math.sin(dancePhase * math.pi * 4) * 2.5 : 0);
    canvas.translate(0, -bounce);
    canvas.translate(36, 47);
    canvas.rotate(
      dancing
          ? dancePhase * math.pi * 2
          : math.sin(phase * math.pi * 2) * 0.035,
    );
    canvas.translate(-36, -47);

    final danceSwing = dancing ? math.sin(dancePhase * math.pi * 4) : 0.0;
    final idleSway = math.sin(phase * math.pi * 2);

    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(36, 88),
        width: dancing ? 36 : 29,
        height: 5,
      ),
      Paint()..color = _outline.withValues(alpha: 0.12),
    );

    final leftLegShift = dancing ? danceSwing * 5 : idleSway;
    final rightLegShift = dancing ? -danceSwing * 5 : -idleSway;
    _drawLimb(
      canvas,
      const Offset(30, 67),
      Offset(28 + leftLegShift, 76),
      Offset(25 + leftLegShift, 84),
      _outline,
      AppColors.primary,
    );
    _drawLimb(
      canvas,
      const Offset(42, 67),
      Offset(44 + rightLegShift, 76),
      Offset(47 + rightLegShift, 84),
      _outline,
      AppColors.primary,
    );
    _drawShoe(canvas, Offset(23 + leftLegShift, 84));
    _drawShoe(canvas, Offset(45 + rightLegShift, 84));

    final Offset leftElbow;
    final Offset leftHand;
    final Offset rightElbow;
    final Offset rightHand;
    if (dancing) {
      leftElbow = Offset(14, 38 + danceSwing * 3);
      leftHand = Offset(8, 24 + danceSwing * 2);
      rightElbow = Offset(58, 38 - danceSwing * 3);
      rightHand = Offset(64, 24 - danceSwing * 2);
    } else if (waving) {
      leftElbow = const Offset(16, 48);
      leftHand = const Offset(12, 57);
      rightElbow = const Offset(56, 35);
      rightHand = Offset(61, 22 + math.sin(phase * math.pi * 8) * 2.5);
    } else if (listening) {
      leftElbow = const Offset(16, 43);
      leftHand = const Offset(13, 53);
      rightElbow = const Offset(54, 41);
      rightHand = const Offset(52, 31);
    } else if (sleeping) {
      leftElbow = const Offset(20, 54);
      leftHand = const Offset(27, 58);
      rightElbow = const Offset(52, 54);
      rightHand = const Offset(45, 58);
    } else if (speaking) {
      leftElbow = Offset(15, 44 + idleSway * 2);
      leftHand = Offset(11, 55 + idleSway * 2);
      rightElbow = Offset(57, 43 - idleSway * 2);
      rightHand = Offset(62, 54 - idleSway * 2);
    } else {
      leftElbow = Offset(16, 49 + idleSway);
      leftHand = Offset(12, 60 + idleSway);
      rightElbow = Offset(56, 49 - idleSway);
      rightHand = Offset(60, 60 - idleSway);
    }

    _drawArm(canvas, const Offset(24, 45), leftElbow, leftHand);
    _drawArm(canvas, const Offset(48, 45), rightElbow, rightHand);

    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(21, 41, 30, 31),
      const Radius.circular(11),
    );
    canvas.drawRRect(body, Paint()..color = _outline);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(23, 43, 26, 27),
        const Radius.circular(9),
      ),
      Paint()..color = AppColors.primary,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(31, 47, 10, 14),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.94),
    );
    _drawLetter(canvas, 'S', const Offset(36, 54), _outline, 9);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(32, 36, 8, 9),
        const Radius.circular(3),
      ),
      Paint()..color = _skin,
    );
    canvas.drawCircle(const Offset(19, 27), 4, Paint()..color = _skin);
    canvas.drawCircle(const Offset(53, 27), 4, Paint()..color = _skin);
    canvas.drawOval(
      const Rect.fromLTWH(18, 8, 36, 39),
      Paint()..color = _outline,
    );
    canvas.drawOval(
      const Rect.fromLTWH(20, 10, 32, 35),
      Paint()..color = _skin,
    );

    final hairPath = Path()
      ..moveTo(19, 26)
      ..quadraticBezierTo(17, 12, 29, 9)
      ..quadraticBezierTo(42, 5, 51, 15)
      ..quadraticBezierTo(55, 20, 53, 27)
      ..quadraticBezierTo(48, 22, 43, 20)
      ..quadraticBezierTo(35, 25, 27, 20)
      ..quadraticBezierTo(23, 21, 19, 26)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = _hair);

    if (sleeping) {
      _drawClosedEye(canvas, const Offset(29, 29));
      _drawClosedEye(canvas, const Offset(43, 29));
    } else {
      final eyeHeight = 1.2 + (1 - blink.clamp(0, 1)) * 3.2;
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(29, 29),
          width: 3.2,
          height: eyeHeight,
        ),
        Paint()..color = _outline,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(43, 29),
          width: 3.2,
          height: eyeHeight,
        ),
        Paint()..color = _outline,
      );
    }

    canvas.drawCircle(const Offset(36, 34), 1, Paint()..color = _outline);
    if (speaking && !sleeping) {
      canvas.drawOval(
        const Rect.fromLTWH(32, 37, 8, 5),
        Paint()..color = const Color(0xFF8F3D43),
      );
    } else {
      final smilePath = Path()
        ..moveTo(31, 38)
        ..quadraticBezierTo(36, smiling ? 44 : 42, 41, 38);
      canvas.drawPath(
        smilePath,
        Paint()
          ..color = _outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  void _drawArm(Canvas canvas, Offset shoulder, Offset elbow, Offset hand) {
    final path = Path()
      ..moveTo(shoulder.dx, shoulder.dy)
      ..quadraticBezierTo(elbow.dx, elbow.dy, hand.dx, hand.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(hand, 4, Paint()..color = _skin);
    for (var finger = -1; finger <= 1; finger++) {
      canvas.drawLine(
        Offset(hand.dx + finger * 1.8, hand.dy - 2),
        Offset(hand.dx + finger * 2.4, hand.dy - 4.2),
        Paint()
          ..color = _skin
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawLimb(
    Canvas canvas,
    Offset start,
    Offset knee,
    Offset foot,
    Color outline,
    Color fill,
  ) {
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(knee.dx, knee.dy, foot.dx, foot.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawShoe(Canvas canvas, Offset foot) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(foot.dx - 3, foot.dy - 2, 11, 6),
        const Radius.circular(3),
      ),
      Paint()..color = _outline,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(foot.dx - 2, foot.dy - 1, 8, 3),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white,
    );
  }

  void _drawClosedEye(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(center.dx - 3, center.dy)
      ..quadraticBezierTo(center.dx, center.dy + 2.5, center.dx + 3, center.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawLetter(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double size,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _RajuMascotPainter oldDelegate) =>
      phase != oldDelegate.phase ||
      blink != oldDelegate.blink ||
      waving != oldDelegate.waving ||
      listening != oldDelegate.listening ||
      speaking != oldDelegate.speaking ||
      smiling != oldDelegate.smiling ||
      sleeping != oldDelegate.sleeping ||
      dancing != oldDelegate.dancing ||
      dancePhase != oldDelegate.dancePhase;
}
