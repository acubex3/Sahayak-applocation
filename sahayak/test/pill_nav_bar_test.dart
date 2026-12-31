import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/widgets/pill_nav_bar.dart';
import 'package:sahayak/features/raju/raju_assistant.dart';

void main() {
  testWidgets('Raju navigation item renders the supplied assistant and opens', (
    tester,
  ) async {
    var selectedIndex = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: PillNavBar(
            items: const [
              NavItem('Raju AI', Icons.smart_toy_rounded, Icons.smart_toy),
            ],
            index: 0,
            onTap: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    expect(find.byType(RajuAssistant), findsOneWidget);
    await tester.tap(find.byType(RajuAssistant));
    await tester.pump();

    expect(selectedIndex, 0);
  });
}
