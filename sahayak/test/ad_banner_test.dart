import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:sahayak/core/widgets/ad_banner.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';

void main() {
  test('advertisement model tolerates optional fields and missing positions',
      () {
    final ad = AdvertisementConfig.fromJson({
      'id': 'ad-1',
      'title': 'Seasonal offer',
    });

    expect(ad.positions, isEmpty);
    expect(ad.targetType, 'NONE');
    expect(ad.imageUrl, isNull);
  });

  test('cached ads are hidden when their configured schedule has expired', () {
    final ad = AdvertisementConfig.fromJson({
      'id': 'ad-1',
      'title': 'Expired offer',
      'startsAt': '2026-12-01T10:00:00Z',
      'endsAt': '2026-12-02T10:00:00Z',
    });

    expect(ad.isScheduledAt(DateTime.parse('2026-12-02T10:00:00Z')), isFalse);
    expect(ad.isScheduledAt(DateTime.parse('2026-12-01T10:00:00Z')), isTrue);
  });

  testWidgets('no active advertisements take no layout space', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          advertisementsProvider.overrideWith((ref, position) async => []),
        ],
        child: const MaterialApp(
          home: Scaffold(body: AdBanner(position: 'CUSTOMER_HOME')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Advertisement'), findsNothing);
    expect(find.byType(PageView), findsNothing);
  });

  testWidgets('advertisement text stays visible when its image is missing',
      (tester) async {
    final ad = AdvertisementConfig.fromJson({
      'id': 'ad-missing-image',
      'title': 'Local service offer',
      'positions': ['CUSTOMER_HOME'],
      'targetType': 'NONE',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          advertisementsProvider.overrideWith((ref, position) async => [ad]),
        ],
        child: const MaterialApp(
          home: Scaffold(body: AdBanner(position: 'CUSTOMER_HOME')),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Local service offer'), findsOneWidget);
    expect(find.byIcon(Icons.local_offer_outlined), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('advertisement image is shown without cropping', (tester) async {
    final ad = AdvertisementConfig.fromJson({
      'id': 'ad-full-image',
      'title': 'Full image offer',
      'imageUrl': 'https://example.com/banner.png',
      'positions': ['CUSTOMER_HOME'],
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          advertisementsProvider.overrideWith((ref, position) async => [ad]),
        ],
        child: const MaterialApp(
          home: Scaffold(body: AdBanner(position: 'CUSTOMER_HOME')),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(image.fit, BoxFit.contain);
    await tester.pumpWidget(const SizedBox());
  });
}
