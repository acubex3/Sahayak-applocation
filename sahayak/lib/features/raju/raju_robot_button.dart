import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'raju_assistant.dart';

class RajuRobotButton extends StatefulWidget {
  const RajuRobotButton({
    required this.onTap,
    this.mascotOnRight = true,
    super.key,
  });

  final Future<void> Function() onTap;
  final bool mascotOnRight;

  @override
  State<RajuRobotButton> createState() => _RajuRobotButtonState();
}

class _RajuRobotButtonState extends State<RajuRobotButton> {
  static const _mascotSize = Size(88, 112);
  static const _buttonSize = Size(220, 194);
  static const _bubbleKey = ValueKey('raju-greeting-bubble');
  static const _generalGreetings = <String>[
    "👋 Hello! I'm Raju AI.",
    '😊 Hi there! Need any help?',
    "🤖 I'm here if you need me.",
    '💬 Ask me anything about Sahayak.',
    '🔍 Looking for a service?',
    '⚡ Need help finding a nearby Sahayak?',
    '🏠 Want to book a service?',
    '📍 Need a plumber or electrician?',
    '💡 I can help you book faster.',
    '🎉 Welcome back!',
    '🌟 Happy to see you again!',
    '🚀 Ready whenever you are.',
    '🛠️ Need help with home services?',
    '📅 Want to check your bookings?',
    '💳 Need help with subscriptions?',
    '🔔 I can answer your Sahayak questions.',
    "✨ Let's get things done!",
    '😄 How can I help you today?',
    '👋 Tap me to start chatting.',
    '🤝 Your Sahayak assistant is ready.',
  ];

  static const _morningGreetings = <String>[
    "🌞 Good morning! I'm Raju AI.",
    '☀️ Wishing you a great day!',
    '😊 Good morning! How can I help?',
  ];

  static const _afternoonGreetings = <String>[
    '🌤️ Good afternoon!',
    '😊 Hope your day is going well.',
    '💬 Need any assistance?',
  ];

  static const _eveningGreetings = <String>[
    '🌆 Good evening!',
    '🌟 Welcome back!',
    "🤖 I'm here whenever you need me.",
  ];

  static const _nightGreetings = <String>[
    '🌙 Good evening! Still awake?',
    '😴 Need quick help before you rest?',
    "💬 I'm available 24×7.",
  ];

  final _random = math.Random();
  Timer? _cycleTimer;
  Timer? _hideTimer;
  String? _lastGreeting;
  String _greeting = _generalGreetings.first;
  bool _bubbleVisible = false;
  bool _chatOpen = false;

  @override
  void initState() {
    super.initState();
    _scheduleNextGreeting();
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  Duration _randomInterval() => Duration(seconds: 6 + _random.nextInt(5));

  String _nextGreeting() {
    final hour = DateTime.now().hour;
    final timeGreetings = switch (hour) {
      >= 5 && < 12 => _morningGreetings,
      >= 12 && < 17 => _afternoonGreetings,
      >= 17 && < 21 => _eveningGreetings,
      _ => _nightGreetings,
    };
    final greetings = [..._generalGreetings, ...timeGreetings];
    final available = greetings
        .where((greeting) => greeting != _lastGreeting)
        .toList(growable: false);
    return available[_random.nextInt(available.length)];
  }

  void _scheduleNextGreeting() {
    _cycleTimer?.cancel();
    if (_chatOpen) return;
    _cycleTimer = Timer(_randomInterval(), _showGreeting);
  }

  void _showGreeting() {
    if (!mounted || _chatOpen) return;
    setState(() {
      _greeting = _nextGreeting();
      _lastGreeting = _greeting;
      _bubbleVisible = true;
    });
    _hideTimer = Timer(
      Duration(milliseconds: 4000 + _random.nextInt(1001)),
      _hideGreeting,
    );
  }

  void _hideGreeting() {
    if (!mounted) return;
    setState(() => _bubbleVisible = false);
    _scheduleNextGreeting();
  }

  Future<void> _openChat() async {
    if (_chatOpen) return;
    _chatOpen = true;
    _cycleTimer?.cancel();
    _hideTimer?.cancel();
    if (_bubbleVisible) {
      setState(() => _bubbleVisible = false);
    }

    try {
      await widget.onTap();
    } finally {
      if (mounted) {
        _chatOpen = false;
        _scheduleNextGreeting();
      }
    }
  }

  void _handleTap() {
    unawaited(_openChat());
  }

  @override
  Widget build(BuildContext context) {
    final rightAligned = widget.mascotOnRight;
    return SizedBox(
      width: _buttonSize.width,
      height: _buttonSize.height,
      child: Stack(
        children: [
          Positioned(
            bottom: _mascotSize.height - 20,
            left: rightAligned ? null : 0,
            right: rightAligned ? 0 : null,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedOpacity(
                  key: _bubbleKey,
                  opacity: _bubbleVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeInOutCubic,
                  child: _SpeechBubble(
                    message: _greeting,
                    tailOnRight: rightAligned,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: rightAligned ? null : 0,
            right: rightAligned ? 0 : null,
            bottom: 0,
            child: SizedBox(
              width: _mascotSize.width,
              height: _mascotSize.height,
              child: Semantics(
                button: true,
                label: 'Open Raju AI',
                child: Tooltip(
                  message: 'Chat with Raju AI',
                  child: RajuAssistant(
                    size: 64,
                    greet: false,
                    loop: true,
                    onTap: _handleTap,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.message, required this.tailOnRight});

  final String message;
  final bool tailOnRight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: tailOnRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 12,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          CustomPaint(
            size: const Size(14, 8),
            painter: _SpeechBubbleTailPainter(
              color: Colors.white,
              pointsRight: tailOnRight,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechBubbleTailPainter extends CustomPainter {
  const _SpeechBubbleTailPainter({
    required this.color,
    required this.pointsRight,
  });

  final Color color;
  final bool pointsRight;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(pointsRight ? size.width - 3 : 3, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.1), 2, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SpeechBubbleTailPainter oldDelegate) =>
      color != oldDelegate.color || pointsRight != oldDelegate.pointsRight;
}
