import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/sahayak/sahayak_details_screen.dart';

Sahayak _sahayak(List<Review> reviews, {int? reviewCount}) => Sahayak(
      id: 'worker',
      name: 'Test Sahayak',
      title: 'Electrician',
      shortTitle: 'Electrician',
      categoryId: 'electrician',
      experienceYears: 2,
      rating: reviews.isEmpty ? 0 : 4.5,
      reviewCount: reviewCount ?? reviews.length,
      distanceKm: 1,
      visitFee: 0,
      availability: Availability.available,
      jobsDone: 10,
      etaMinutes: 20,
      about: 'Experienced electrician',
      skills: const [],
      rates: const [],
      reviews: reviews,
    );

Widget _screen(List<Review> reviews, {int? reviewCount}) => ProviderScope(
      overrides: [
        sahayakProvider('worker').overrideWith(
          (ref) async => _sahayak(reviews, reviewCount: reviewCount),
        ),
      ],
      child: const MaterialApp(
        home: SahayakDetailsScreen(sahayakId: 'worker'),
      ),
    );

void main() {
  testWidgets('review without a comment has no empty comment text',
      (tester) async {
    await tester.pumpWidget(_screen([
      const Review('Reviewer', 'Today', 5, ''),
    ]));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Recent Reviews'));
    await tester.pumpAndSettle();

    expect(find.text('Reviewer'), findsOneWidget);
    expect(find.text(''), findsNothing);
    expect(find.text('See all reviews'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long review expands and collapses', (tester) async {
    final longComment =
        List.filled(35, 'A detailed review of the repair.').join(' ');
    await tester.pumpWidget(_screen([
      Review('Reviewer', 'Today', 5, longComment),
    ]));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Recent Reviews'));
    await tester.pumpAndSettle();

    expect(find.text('Read more'), findsOneWidget);
    await tester.ensureVisible(find.text('Read more'));
    await tester.tap(find.text('Read more'));
    await tester.pumpAndSettle();
    expect(find.text('Read less'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('See all reviews opens the lazy review list', (tester) async {
    final reviews = [
      for (var index = 0; index < 4; index++)
        Review(
          'Reviewer ${index + 1}',
          '$index days ago',
          (5 - index).toDouble(),
          'Clear and helpful service.',
        ),
    ];
    await tester.pumpWidget(_screen(reviews));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Recent Reviews'));
    await tester.pumpAndSettle();

    expect(find.text('See all reviews'), findsOneWidget);
    await tester.ensureVisible(find.text('See all reviews'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all reviews'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reviewer 4'));
    await tester.pumpAndSettle();
    expect(find.text('Reviewer 4'), findsOneWidget);
    expect(find.text('4.5'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero reviews shows the friendly empty state', (tester) async {
    await tester.pumpWidget(_screen(const []));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Recent Reviews'));
    await tester.pumpAndSettle();

    expect(find.text('No reviews yet'), findsOneWidget);
    expect(find.text('See all reviews'), findsNothing);
  });
}
