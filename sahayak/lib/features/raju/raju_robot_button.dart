import 'package:flutter/material.dart';

import 'raju_assistant.dart';

class RajuRobotButton extends StatelessWidget {
  const RajuRobotButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Chat with Raju AI',
      child: RajuAssistant(
        size: 50,
        greet: false,
        loop: false,
        onTap: onTap,
      ),
    );
  }
}
