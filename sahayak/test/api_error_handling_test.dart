import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/core/network/api_client.dart';

void main() {
  ApiClient client(Future<http.Response> Function(http.Request) handler) =>
      ApiClient(
        tokenManager: AuthTokenManager(),
        baseUrl: 'https://example.test',
        httpClient: MockClient(handler),
      );

  test('non-JSON server errors do not expose response details', () async {
    final api =
        client((_) async => http.Response('<html>stack trace</html>', 503));
    addTearDown(api.close);
    await expectLater(
        api.get('/test'),
        throwsA(isA<ServerException>().having(
          (e) => e.message,
          'message',
          'Something went wrong on our end. Please try again later.',
        )));
  });

  test('business errors retain useful API messages', () async {
    final api = client((_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Please choose a service.'}),
          400,
        ));
    addTearDown(api.close);
    await expectLater(
        api.post('/test'),
        throwsA(isA<ValidationException>().having(
          (e) => e.message,
          'message',
          'Please choose a service.',
        )));
  });

  test('network and timeout errors are user friendly', () async {
    final api =
        client((_) async => throw http.ClientException('internal details'));
    addTearDown(api.close);
    await expectLater(
        api.get('/test'),
        throwsA(isA<NetworkException>().having(
          (e) => e.message,
          'message',
          contains('check your internet'),
        )));
    final timeout =
        client((_) async => throw TimeoutException('internal details'));
    addTearDown(timeout.close);
    await expectLater(
        timeout.get('/test'),
        throwsA(isA<NetworkException>().having(
          (e) => e.message,
          'message',
          contains('took too long'),
        )));
  });

  test('failed writes warn that the result may be unknown', () async {
    final api = client((_) async => throw http.ClientException('internal'));
    addTearDown(api.close);
    await expectLater(
      api.post('/test'),
      throwsA(isA<NetworkException>().having(
        (e) => e.message,
        'message',
        contains('could not confirm'),
      )),
    );
  });

  test('401 still refreshes and retries only once', () async {
    var calls = 0;
    final api = client((_) async => ++calls == 1
        ? http.Response('not json', 401)
        : http.Response(jsonEncode({'success': true, 'data': 'ok'}), 200));
    addTearDown(api.close);
    api.onUnauthorized = () async => true;
    expect((await api.get('/test'))['data'], 'ok');
    expect(calls, 2);
  });
}
