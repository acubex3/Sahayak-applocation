import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/widgets/marketplace_widgets.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/models.dart';

class _TestHomeBannersNotifier extends HomeBannersNotifier {
  @override
  Future<List<HomeBannerConfig>> build(HomeBannerTargeting targeting) async =>
      const [
        HomeBannerConfig(
          id: 'banner-1',
          headlineLine1: 'Admin headline',
          headlineLine2: 'Second line',
          subtitle: 'Admin subtitle',
          version: 1,
        ),
      ];
}

void main() {
  test('home banner model uses safe defaults for missing content', () {
    final banner = HomeBannerConfig.fromJson({'id': 'banner-1', 'version': 2});

    expect(banner.headlineLine1, 'Find helpers');
    expect(banner.styleConfig, isEmpty);
    expect(banner.tapAction, 'NONE');
  });

  test('home banner cache respects configured start and end times', () {
    final banner = HomeBannerConfig.fromJson({
      'id': 'banner-1',
      'version': 1,
      'startsAt': '2026-12-01T10:00:00Z',
      'endsAt': '2026-12-02T10:00:00Z',
    });

    expect(
        banner.isScheduledAt(DateTime.parse('2026-12-01T10:00:00Z')), isTrue);
    expect(
        banner.isScheduledAt(DateTime.parse('2026-12-02T10:00:00Z')), isFalse);
  });

  testWidgets('PromoBanner renders active admin banner content',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith(_TestHomeBannersNotifier.new),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PromoBanner()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin headline'), findsOneWidget);
    expect(find.text('Second line'), findsOneWidget);
    expect(find.text('Admin subtitle'), findsOneWidget);
  });
}
