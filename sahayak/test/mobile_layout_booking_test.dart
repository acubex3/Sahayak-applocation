import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/core/widgets/common.dart';
import 'package:sahayak/core/widgets/marketplace_widgets.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/booking_store.dart';
import 'package:sahayak/data/models.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/booking/booking_screen.dart';
import 'package:sahayak/features/home/user_home_screen.dart';
import 'package:sahayak/features/sahayak/sahayak_details_screen.dart';

class _Profile extends UserProfileNotifier {
  @override
  Future<UserProfileData> build() async => const UserProfileData(
        id: '1',
        fullName: 'Test',
        mobile: '',
        email: '',
        address: '',
        locationLabel:
            'A very long address that should not squeeze the heading',
      );
}

class _EmptyHomeBanners extends HomeBannersNotifier {
  @override
  Future<List<HomeBannerConfig>> build(HomeBannerTargeting targeting) async =>
      const [];
}

class _Customer extends SessionNotifier {
  @override
  Session build() =>
      const Session(role: UserRole.customer, id: 'customer', name: 'Customer');
}

class _BookingApi extends ApiClient {
  _BookingApi() : super(tokenManager: AuthTokenManager());
  Map<String, dynamic>? requestBody;

  @override
  Future<Map<String, dynamic>> get(String path,
          {Map<String, String>? queryParams}) async =>
      {
        'data': {'items': [], 'hasMore': false}
      };

  @override
  Future<Map<String, dynamic>> post(String path,
      {Map<String, dynamic>? body, String? idempotencyKey}) async {
    requestBody = body;
    throw const BookingException('The service price has changed');
  }
}

Sahayak _partner(List<RateItem> rates, {int visitFee = 199}) => Sahayak(
      id: 'partner',
      name: 'Test Partner',
      title: 'Electrician',
      shortTitle: 'Electrician',
      categoryId: 'electrician',
      experienceYears: 1,
      rating: 0,
      reviewCount: 0,
      distanceKm: 1,
      visitFee: visitFee,
      availability: Availability.available,
      jobsDone: 0,
      etaMinutes: 30,
      about: '',
      skills: const [],
      rates: rates,
      reviews: const [],
    );

void main() {
  test('booking submits the service price reviewed by the customer', () async {
    final api = _BookingApi();
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWith((ref) => api),
      sessionProvider.overrideWith(_Customer.new),
    ]);
    addTearDown(container.dispose);
    addTearDown(api.close);
    final rate = const RateItem('Repair', 'Work', 450);
    await expectLater(
      container.read(bookingStoreProvider.notifier).create(
            sahayak: _partner([rate]),
            rate: rate,
            requirements: 'Repair the switch',
            address: 'A valid address',
            scheduledAt: DateTime.now().add(const Duration(days: 1)),
          ),
      throwsA(isA<BookingException>()),
    );
    expect(api.requestBody?['expectedServiceAmount'], 450);
  });

  testWidgets('long address does not squeeze the home heading', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        userProfileProvider.overrideWith(_Profile.new),
        categoriesProvider.overrideWith((ref) async => []),
        sahayaksProvider(null).overrideWith((ref) async => []),
        unreadNotificationsCountProvider.overrideWith((ref) => 0),
      ],
      child: const MaterialApp(home: Scaffold(body: UserHomeScreen())),
    ));
    await tester.pump();

    final heading = find.text('Find a Sahayak');
    expect(tester.getSize(heading).width, greaterThan(130));
    final address = tester.widget<Text>(find.text(
      'A very long address that should not squeeze the heading',
    ));
    expect(address.overflow, TextOverflow.ellipsis);
    expect(
        tester
            .getTopLeft(find.text(
              'A very long address that should not squeeze the heading',
            ))
            .dy,
        greaterThan(tester.getBottomLeft(heading).dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('home removes the ad slot when no customer ads are published', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userProfileProvider.overrideWith(_Profile.new),
          categoriesProvider.overrideWith(
            (ref) async => const <ServiceCategory>[],
          ),
          sahayaksProvider(null).overrideWith((ref) async => const <Sahayak>[]),
          unreadNotificationsCountProvider.overrideWith((ref) => 0),
          homeBannersProvider.overrideWith(_EmptyHomeBanners.new),
          advertisementsProvider.overrideWith(
            (ref, position) async => const <AdvertisementConfig>[],
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: UserHomeScreen())),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Nearby Sahayaks'), findsOneWidget);
    expect(find.byType(AspectRatio), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('smaller carousel fits its text at larger font sizes',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        homeBannersProvider.overrideWith(_EmptyHomeBanners.new),
      ],
      child: const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(body: PromoBanner()),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('booking explains when a partner has no services',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sahayakProvider('partner').overrideWith((ref) async => _partner([])),
        userProfileProvider.overrideWith(_Profile.new),
      ],
      child: const MaterialApp(home: BookingScreen(sahayakId: 'partner')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Booking unavailable'), findsOneWidget);
    expect(
        find.text(
            'This Sahayak has no approved service price yet. Please try again after their service price is approved.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking still shows configured services', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sahayakProvider('partner').overrideWith(
          (ref) async => _partner([const RateItem('Repair', 'Work', 450)]),
        ),
        sahayakAvailabilityProvider('partner').overrideWith(
          (ref) async => const SahayakAvailability(weeklyHours: [], blocks: []),
        ),
        userProfileProvider.overrideWith(_Profile.new),
      ],
      child: const MaterialApp(home: BookingScreen(sahayakId: 'partner')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Repair'), findsOneWidget);
    expect(find.text('₹450'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking shows an error when availability cannot be loaded',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sahayakProvider('partner').overrideWith(
          (ref) async => _partner([const RateItem('Repair', 'Work', 450)]),
        ),
        sahayakAvailabilityProvider('partner').overrideWith(
          (ref) async => throw const ServerException(),
        ),
        userProfileProvider.overrideWith(_Profile.new),
      ],
      child: const MaterialApp(home: BookingScreen(sahayakId: 'partner')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Repair'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('details handles missing services and disables booking',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sahayakProvider('partner').overrideWith((ref) async => _partner([])),
      ],
      child:
          const MaterialApp(home: SahayakDetailsScreen(sahayakId: 'partner')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No services available'), findsOneWidget);
    final button = tester.widget<AppButton>(find.byType(AppButton));
    expect(button.onPressed, isNotNull);
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.textContaining('no approved service price'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('details preserves configured service booking', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sahayakProvider('partner').overrideWith(
          (ref) async => _partner([const RateItem('Repair', 'Work', 450)]),
        ),
      ],
      child:
          const MaterialApp(home: SahayakDetailsScreen(sahayakId: 'partner')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('₹450'), findsWidgets);
    expect(
        tester
            .widget<AppButton>(find.byType(AppButton))
            .onPressed,
        isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a zero visit fee is not shown as a service price',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SahayakCard(
          sahayak: _partner([], visitFee: 0),
          onOpen: () {},
          onAction: () {},
        ),
      ),
    ));

    expect(find.text('No visit fee'), findsOneWidget);
    expect(find.text('₹0 / visit'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
