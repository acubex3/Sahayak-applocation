import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/bookings/bookings_screen.dart';

class _Customer extends SessionNotifier {
  @override
  Session build() =>
      const Session(role: UserRole.customer, id: 'user', name: 'Test');
}

class _BookingApi extends ApiClient {
  _BookingApi() : super(tokenManager: AuthTokenManager());
  bool fail = true;

  @override
  Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? queryParams}) async {
    if (fail) throw const ServerException();
    return {
      'data': {'items': [], 'hasMore': false}
    };
  }
}

void main() {
  testWidgets(
      'booking load failure is not shown as an empty booking list and can be retried',
      (tester) async {
    final api = _BookingApi();
    addTearDown(api.close);
    await tester.pumpWidget(ProviderScope(overrides: [
      sessionProvider.overrideWith(_Customer.new),
      apiClientProvider.overrideWith((ref) => api),
    ], child: const MaterialApp(home: Scaffold(body: BookingsScreen()))));
    await tester.pumpAndSettle();
    expect(find.text('No bookings here yet'), findsNothing);
    expect(find.text('Something went wrong'), findsOneWidget);
    api.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No bookings here yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
