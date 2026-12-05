import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/app/app.dart';

void main() {
  testWidgets('SahayakApp builds without errors', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SahayakApp()));
    expect(find.byType(SahayakApp), findsOneWidget);
  });
}
