import 'package:flutter/material.dart';

import 'raju_assistant.dart';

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
          child: const SizedBox(
            width: 88,
            height: 112,
            child: Center(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: RajuAssistant(size: 64, greet: false, loop: true),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
