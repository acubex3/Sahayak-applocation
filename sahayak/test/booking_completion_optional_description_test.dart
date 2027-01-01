import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/features/booking/booking_widgets.dart';

void main() {
  testWidgets('bill summary omits an empty optional work description', (
    tester,
  ) async {
    final details = CompletionDetails(
      workDescription: '',
      serviceAmount: 500,
      submittedAt: DateTime(2027),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BillSummary(details: details)),
      ),
    );

    expect(find.text('Work performed'), findsNothing);
    expect(find.text('Service charge'), findsOneWidget);
  });
}
