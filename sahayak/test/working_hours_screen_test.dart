import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/network/api_endpoints.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/partner/working_hours_screen.dart';

Map<String, dynamic> _availabilityJson({
  List<Map<String, dynamic>>? workingHours,
  List<Map<String, dynamic>>? blocks,
}) => {
  'sahayakId': 'partner-1',
  'workingHours':
      workingHours ??
      [
        for (var weekday = 1; weekday <= 7; weekday++)
          {
            'weekday': weekday,
            'isWorking': weekday != 7,
            'startMinute': 540,
            'endMinute': 1140,
            'breakStartMinute': 780,
            'breakEndMinute': 840,
            'slotDurationMinutes': 60,
            'bufferMinutes': 15,
          },
      ],
  'blocks': blocks ?? <Map<String, dynamic>>[],
};

http.Response _response(Object data, {int statusCode = 200}) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  statusCode,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets('loads and saves working hours through the partner API', (
    tester,
  ) async {
    Map<String, dynamic>? savedBody;
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path.endsWith(ApiEndpoints.partnerAvailability)) {
          return _response(_availabilityJson());
        }
        if (request.method == 'PUT' &&
            request.url.path.endsWith(ApiEndpoints.partnerAvailabilityHours)) {
          savedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return _response(
            _availabilityJson(
              workingHours: (savedBody!['days'] as List)
                  .cast<Map<String, dynamic>>(),
            ),
          );
        }
        return _response({'message': 'Unexpected request'}, statusCode: 404);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: WorkingHoursScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weekly Schedule'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save Changes'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(savedBody, isNotNull);
    expect(savedBody!['days'], hasLength(7));
    expect(find.text('Availability updated.'), findsOneWidget);
  });

  testWidgets('saves a full-day holiday block through the partner API', (
    tester,
  ) async {
    Map<String, dynamic>? savedBlock;
    final api = ApiClient(
      tokenManager: AuthTokenManager(),
      httpClient: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path.endsWith(ApiEndpoints.partnerAvailability)) {
          return _response(_availabilityJson());
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith(ApiEndpoints.partnerBlocks)) {
          savedBlock = jsonDecode(request.body) as Map<String, dynamic>;
          return _response({
            'id': '00000000-0000-0000-0000-000000000001',
            ...savedBlock!,
          }, statusCode: 201);
        }
        return _response({'message': 'Unexpected request'}, statusCode: 404);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: WorkingHoursScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('+ Add Leave / Block'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('+ Add Leave / Block'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Block'));
    await tester.pumpAndSettle();

    expect(savedBlock, isNotNull);
    expect(savedBlock!['date'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(savedBlock!['startMinute'], isNull);
    expect(savedBlock!['endMinute'], isNull);
    await tester.scrollUntilVisible(
      find.textContaining('Full Day'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Full Day'), findsOneWidget);
  });
}
