import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/features/raju/raju_assistant.dart';
import 'package:sahayak/features/raju/raju_robot_button.dart';

void main() {
  testWidgets('full-body Raju opens the AI chat without the old bot icon', (
    tester,
  ) async {
    var opened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RajuRobotButton(onTap: () => opened = true)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(RajuAssistant), findsOneWidget);
    expect(find.byTooltip('Chat with Raju AI'), findsOneWidget);
    expect(find.text('AI'), findsNothing);
    expect(find.byIcon(Icons.smart_toy_rounded), findsNothing);

    await tester.tap(find.byType(RajuRobotButton));
    expect(opened, isTrue);
  });
}
