import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/features/raju/raju_assistant.dart';
import 'package:sahayak/features/raju/raju_mascot.dart';

void main() {
  testWidgets('Raju mascot paints and can be tapped to dance', (tester) async {
    var danced = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RajuMascot(
            phase: 0.25,
            blink: 0,
            waving: true,
            listening: false,
            speaking: false,
            smiling: false,
            sleeping: false,
            dancing: false,
            dancePhase: 0,
            onTap: () => danced = true,
          ),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.byTooltip('Tap Raju to dance'), findsOneWidget);
    expect(find.byType(RajuAssistant), findsOneWidget);
    await tester.tap(find.byType(RajuMascot));
    expect(danced, isTrue);
  });
}
