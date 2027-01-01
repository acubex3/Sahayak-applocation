import 'dart:async';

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
        home: Scaffold(
          body: RajuRobotButton(
            onTap: () async {
              opened = true;
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byTooltip('Chat with Raju AI'), findsOneWidget);
    expect(find.text('AI'), findsNothing);
    expect(find.byIcon(Icons.smart_toy_rounded), findsNothing);

    await tester.tap(find.byType(RajuAssistant));
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('greeting fades in and automatically fades out', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RajuRobotButton(onTap: () async {})),
      ),
    );

    await _pumpUntilGreetingVisible(tester);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('raju-greeting-bubble')),
          )
          .opacity,
      1,
    );

    await tester.pump(const Duration(seconds: 5));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('raju-greeting-bubble')),
          )
          .opacity,
      0,
    );
  });

  testWidgets('greeting bubble stays close to the top of Raju', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RajuRobotButton(onTap: () async {})),
      ),
    );

    final bubble = tester.getRect(
      find.byKey(const ValueKey('raju-greeting-bubble')),
    );
    final mascot = tester.getRect(find.byType(RajuAssistant));

    expect(bubble.bottom - mascot.top, closeTo(20, 1));
  });

  testWidgets('chat tap hides greeting until the existing chat closes', (
    tester,
  ) async {
    final chatClosed = Completer<void>();
    var opened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RajuRobotButton(
            onTap: () {
              opened = true;
              return chatClosed.future;
            },
          ),
        ),
      ),
    );
    await _pumpUntilGreetingVisible(tester);

    await tester.tap(find.byType(RajuAssistant));
    await tester.pump();
    expect(opened, isTrue);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('raju-greeting-bubble')),
          )
          .opacity,
      0,
    );

    await tester.pump(const Duration(seconds: 20));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('raju-greeting-bubble')),
          )
          .opacity,
      0,
    );

    chatClosed.complete();
    await tester.pump(const Duration(seconds: 1));
    await _pumpUntilGreetingVisible(tester);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('raju-greeting-bubble')),
          )
          .opacity,
      1,
    );
  });
}

Future<void> _pumpUntilGreetingVisible(WidgetTester tester) async {
  for (var second = 0; second < 10; second++) {
    await tester.pump(const Duration(seconds: 1));
    if (tester
            .widget<AnimatedOpacity>(
              find.byKey(const ValueKey('raju-greeting-bubble')),
            )
            .opacity ==
        1) {
      await tester.pump(const Duration(milliseconds: 350));
      return;
    }
  }
  fail('Raju greeting did not appear within 10 seconds.');
}
