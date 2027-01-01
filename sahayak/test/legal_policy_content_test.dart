import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/profile/legal_policies_screen.dart';

void main() {
  test('loads published policies from the public content endpoint', () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      tokenManager: AuthTokenManager(),
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'privacy-policy',
                'title': 'Privacy Policy',
                'content': 'Published privacy update.',
                'version': 2,
                'publishedAt': '2026-12-22T17:30:00Z',
              },
            ],
          }),
          200,
        );
      }),
    );
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);
    addTearDown(client.close);

    final policies = await container.read(
      publishedPolicyContentProvider.future,
    );

    expect(requests, hasLength(1));
    expect(requests.single.url.path, '/api/v1/content-policies');
    expect(requests.single.headers.containsKey('Authorization'), isFalse);
    expect(policies.single.id, 'privacy-policy');
    expect(policies.single.content, 'Published privacy update.');
  });

  testWidgets('renders published policy updates and custom policy sections', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publishedPolicyContentProvider.overrideWith(
            (ref) async => const [
              PublishedPolicyContent(
                id: 'privacy-policy',
                title: 'Privacy Policy',
                content: 'Published privacy update.',
              ),
              PublishedPolicyContent(
                id: 'safety-guidance',
                title: 'Safety Guidance',
                content: 'Follow these safety steps.',
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: LegalPoliciesScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Safety Guidance'), 200);
    await tester.tap(find.text('Safety Guidance'));
    await tester.pumpAndSettle();

    expect(find.text('Published privacy update.'), findsOneWidget);
    expect(find.text('Follow these safety steps.'), findsOneWidget);
    expect(find.textContaining('Account details:'), findsNothing);
  });
}
