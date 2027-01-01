import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/services/app_prefs.dart';
import '../core/services/media_service.dart';
import 'models.dart';
import 'providers.dart';

typedef HomeBannerTargeting = ({bool newUser, String? city, String? area});

class HomeBannersNotifier
    extends FamilyAsyncNotifier<List<HomeBannerConfig>, HomeBannerTargeting> {
  late HomeBannerTargeting _targeting;

  @override
  Future<List<HomeBannerConfig>> build(HomeBannerTargeting targeting) async {
    _targeting = targeting;
    final prefs = await SharedPreferences.getInstance();
    final key = _homeBannerCacheKey(targeting);
    final cached = _decodeCached(prefs.getString(key));
    if (cached.isNotEmpty) {
      unawaited(refresh());
      return cached;
    }
    try {
      return await _fetchAndCache(prefs, key);
    } catch (error, stackTrace) {
      debugPrint('Could not load Home Banners: $error\n$stackTrace');
      return const [];
    }
  }

  Future<void> refresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = AsyncData(
        await _fetchAndCache(prefs, _homeBannerCacheKey(_targeting)),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'Could not refresh Home Banners; keeping cached banners: $error\n$stackTrace',
      );
    }
  }

  Future<List<HomeBannerConfig>> _fetchAndCache(
    SharedPreferences prefs,
    String cacheKey,
  ) async {
    final query = <String, String>{
      if (_targeting.newUser) 'newUser': 'true',
      if (_targeting.city != null && _targeting.city!.isNotEmpty)
        'city': _targeting.city!,
      if (_targeting.area != null && _targeting.area!.isNotEmpty)
        'area': _targeting.area!,
    };
    final response = await ref
        .read(apiClientProvider)
        .get(ApiEndpoints.homeBanners, queryParams: query);
    final rows = (response['data'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => HomeBannerConfig.fromJson(
            row.map((key, value) => MapEntry('$key', value)),
          ),
        )
        .where(
          (banner) =>
              banner.id.isNotEmpty && banner.isScheduledAt(DateTime.now()),
        )
        .toList(growable: false);
    await prefs.setString(
      cacheKey,
      jsonEncode(rows.map((banner) => banner.toJson()).toList()),
    );
    return rows;
  }

  String _homeBannerCacheKey(HomeBannerTargeting targeting) =>
      'home_banners_cache_v1_${targeting.newUser}_${targeting.city ?? ''}_${targeting.area ?? ''}';

  List<HomeBannerConfig> _decodeCached(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (row) => HomeBannerConfig.fromJson(
              row.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .where(
            (banner) =>
                banner.id.isNotEmpty && banner.isScheduledAt(DateTime.now()),
          )
          .toList(growable: false);
    } on FormatException catch (error) {
      debugPrint('Cached Home Banners are invalid: $error');
      return const [];
    } on TypeError catch (error) {
      debugPrint('Cached Home Banners have an unexpected shape: $error');
      return const [];
    }
  }
}

final homeBannersProvider =
    AsyncNotifierProvider.family<
      HomeBannersNotifier,
      List<HomeBannerConfig>,
      HomeBannerTargeting
    >(HomeBannersNotifier.new);

class PublishedPolicyContent {
  const PublishedPolicyContent({
    required this.id,
    required this.title,
    required this.content,
  });

  final String id;
  final String title;
  final String content;

  factory PublishedPolicyContent.fromJson(Map<String, dynamic> json) {
    String requiredText(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Published policy is missing $key.');
      }
      return value.trim();
    }

    return PublishedPolicyContent(
      id: requiredText('id'),
      title: requiredText('title'),
      content: requiredText('content'),
    );
  }
}

final publishedPolicyContentProvider =
    FutureProvider.autoDispose<List<PublishedPolicyContent>>((ref) async {
      final response = await ref
          .watch(apiClientProvider)
          .get(ApiEndpoints.contentPolicies);
      final rows = response['data'];
      if (rows is! List) {
        throw const FormatException(
          'Published policy response must contain a data list.',
        );
      }
      return rows
          .map((row) {
            if (row is! Map) {
              throw const FormatException(
                'Published policy entries must be objects.',
              );
            }
            return PublishedPolicyContent.fromJson(
              row.map((key, value) => MapEntry('$key', value)),
            );
          })
          .toList(growable: false);
    });

final advertisementsProvider =
    FutureProvider.family<List<AdvertisementConfig>, String>((
      ref,
      position,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'advertisements_${position}_cache_v1';
      final cached = _decodeAdvertisements(prefs.getString(cacheKey));
      try {
        final response = await ref
            .read(apiClientProvider)
            .get(
              ApiEndpoints.advertisements,
              queryParams: {'position': position},
            );
        final rows = (response['data'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (row) => AdvertisementConfig.fromJson(
                row.map((key, value) => MapEntry('$key', value)),
              ),
            )
            .where(
              (ad) =>
                  ad.id.isNotEmpty &&
                  ad.title.isNotEmpty &&
                  ad.isScheduledAt(DateTime.now()),
            )
            .toList(growable: false);
        await prefs.setString(
          cacheKey,
          jsonEncode(rows.map((ad) => ad.toJson()).toList()),
        );
        return rows;
      } catch (error, stackTrace) {
        debugPrint(
          'Could not load advertisements for $position: $error\n$stackTrace',
        );
        return cached;
      }
    });

List<AdvertisementConfig> _decodeAdvertisements(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (row) => AdvertisementConfig.fromJson(
            row.map((key, value) => MapEntry('$key', value)),
          ),
        )
        .where(
          (ad) =>
              ad.id.isNotEmpty &&
              ad.title.isNotEmpty &&
              ad.isScheduledAt(DateTime.now()),
        )
        .toList(growable: false);
  } on FormatException catch (error) {
    debugPrint('Cached advertisements are invalid: $error');
    return const [];
  } on TypeError catch (error) {
    debugPrint('Cached advertisements have an unexpected shape: $error');
    return const [];
  }
}

// ------------------------------------------------ Subscription Plans (Req 1)

class SubscriptionPlansNotifier extends Notifier<List<SubscriptionPlan>> {
  @override
  List<SubscriptionPlan> build() => const [
    SubscriptionPlan(
      id: 'plan_starter',
      code: 'STARTER_199',
      name: 'Starter Plan',
      tagline: 'Essential visibility for new Sahayaks',
      priceInr: 199,
      durationDays: 30,
      durationLabel: '1 Month',
      benefits: [
        'Verified Sahayak badge on profile',
        'Up to 15 booking requests per month',
        'Customer payments go directly to you',
        'In-app booking & OTP support',
      ],
      limitations: ['Standard search ranking', 'Limited to 1 service category'],
    ),
    SubscriptionPlan(
      id: 'plan_pro',
      code: 'PRO_499',
      name: 'Sahayak Pro',
      tagline: 'Best value for growing professionals',
      priceInr: 499,
      durationDays: 90,
      durationLabel: '3 Months',
      isPopular: true,
      benefits: [
        'Priority listing in nearby & category search',
        'Unlimited booking requests',
        'Customer payments go directly to you',
        'Up to 3 service categories',
        'Priority customer support',
      ],
      limitations: ['Quarterly renewal cycle'],
    ),
    SubscriptionPlan(
      id: 'plan_elite',
      code: 'ELITE_1499',
      name: 'Sahayak Elite',
      tagline: 'Maximum reach and priority support',
      priceInr: 1499,
      durationDays: 365,
      durationLabel: '1 Year',
      benefits: [
        'Top-featured placement in your service area',
        'Unlimited booking requests & urgent alerts',
        'Customer payments go directly to you',
        'Up to 5 service categories',
        'Dedicated partner support line',
      ],
      limitations: ['Annual commitment'],
    ),
  ];
}

final subscriptionPlansProvider =
    NotifierProvider<SubscriptionPlansNotifier, List<SubscriptionPlan>>(
      SubscriptionPlansNotifier.new,
    );

class ActiveSubscriptionNotifier extends Notifier<SahayakSubscription?> {
  @override
  SahayakSubscription? build() => null;

  /// Called ONLY after backend signature verification succeeds.
  /// Never activate solely from a client-side payment callback.
  void activateVerified({
    required SubscriptionPlan plan,
    required String verifiedPaymentId,
    bool autoRenew = true,
  }) {
    final now = DateTime.now();
    state = SahayakSubscription(
      id: 'sub_${now.millisecondsSinceEpoch}',
      plan: plan,
      status: SubscriptionStatus.active,
      startsAt: now,
      expiresAt: now.add(Duration(days: plan.durationDays)),
      autoRenew: autoRenew,
      lastTransactionId: verifiedPaymentId,
    );
  }

  void toggleAutoRenew() {
    final cur = state;
    if (cur == null) return;
    state = SahayakSubscription(
      id: cur.id,
      plan: cur.plan,
      status: cur.status,
      startsAt: cur.startsAt,
      expiresAt: cur.expiresAt,
      autoRenew: !cur.autoRenew,
      lastTransactionId: cur.lastTransactionId,
    );
  }
}

final activeSubscriptionProvider =
    NotifierProvider<ActiveSubscriptionNotifier, SahayakSubscription?>(
      ActiveSubscriptionNotifier.new,
    );

// ----------------------------------------- Razorpay & Payment History (Req 3)

class PaymentHistoryNotifier extends Notifier<List<PaymentRecord>> {
  @override
  List<PaymentRecord> build() {
    ref.watch(sessionProvider.select((session) => session.role));
    return const [];
  }

  Future<void> refresh() async {
    final response = await ref
        .read(apiClientProvider)
        .get(ApiEndpoints.paymentHistory);
    final rows = (response['data'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    state = rows.map(PaymentRecord.fromJson).toList();
  }

  void recordVerified(PaymentRecord record) {
    if (record.status != PaymentStatus.paid ||
        record.paymentId == null ||
        record.paymentId!.isEmpty ||
        state.any((item) => item.id == record.id)) {
      return;
    }
    state = [record, ...state];
  }
}

final paymentHistoryProvider =
    NotifierProvider<PaymentHistoryNotifier, List<PaymentRecord>>(
      PaymentHistoryNotifier.new,
    );

// ------------------------------------------------- Favourite Sahayaks (Req 4)

class FavouritesNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    if (ref.read(sessionProvider).isGuest) return const {};
    final res = await ref.read(apiClientProvider).get(ApiEndpoints.favourites);
    return {
      for (final f in res['data'] as List)
        (f as Map<String, dynamic>)['id'] as String,
    };
  }

  /// Optimistically toggles a favourite and reverts if the backend call fails.
  Future<void> toggle(String sahayakId) async {
    final current = state.valueOrNull ?? await future;
    final client = ref.read(apiClientProvider);
    final wasFavourite = current.contains(sahayakId);
    state = AsyncData(
      wasFavourite
          ? ({...current}..remove(sahayakId))
          : {...current, sahayakId},
    );
    try {
      if (wasFavourite) {
        await client.delete(ApiEndpoints.favouriteById(sahayakId));
      } else {
        await client.put(ApiEndpoints.favouriteById(sahayakId));
      }
    } catch (_) {
      state = AsyncData(current);
      rethrow;
    }
  }
}

final favouritesProvider =
    AsyncNotifierProvider<FavouritesNotifier, Set<String>>(
      FavouritesNotifier.new,
    );

// ------------------------------------------- User & Sahayak Profiles (Req 6)

UserProfileData _userProfileFromJson(Map<String, dynamic> j) {
  final address = (j['address'] as String?) ?? '';
  return UserProfileData(
    id: j['id'] as String,
    fullName: (j['name'] as String?) ?? '',
    mobile: (j['mobile'] as String?) ?? '',
    email: (j['email'] as String?) ?? '',
    address: address,
    locationLabel: address,
    displayId: j['displayId'] as String?,
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
    mobileVerified: (j['mobileVerified'] as bool?) ?? false,
    nomineeName: j['nomineeName'] as String?,
    nomineeRelation: j['nomineeRelation'] as String?,
    nomineeMobile: j['nomineeMobile'] as String?,
  );
}

SahayakProfileData _sahayakProfileFromJson(
  Map<String, dynamic> j,
  String baseUrl,
) {
  final user = _userProfileFromJson(j);
  final photo = j['photoUrl'] as String?;
  final latitude = user.latitude;
  final longitude = user.longitude;
  final locationLabel = latitude != null && longitude != null
      ? 'Current location (${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)})'
      : user.locationLabel;
  return SahayakProfileData(
    id: user.id,
    displayId: user.displayId,
    fullName: user.fullName,
    mobile: user.mobile,
    email: user.email,
    shopName: (j['shopName'] as String?) ?? '',
    serviceAddress: user.address,
    locationLabel: locationLabel,
    about: '',
    categoryIds: const [],
    upiId: '',
    serviceRadiusKm: 0,
    latitude: user.latitude,
    longitude: user.longitude,
    mobileVerified: user.mobileVerified,
    photoPath: photo == null
        ? null
        : '$baseUrl/auth/partners/${Uri.encodeComponent(user.id)}/photo?v=${Uri.encodeQueryComponent(photo)}',
  );
}

Future<SahayakProfileData> _withDetectedLocation(
  SahayakProfileData profile,
) async {
  final latitude = profile.latitude;
  final longitude = profile.longitude;
  if (latitude == null || longitude == null) return profile;
  final address = await MediaService.addressFromCoordinates(
    latitude,
    longitude,
  );
  return address == null ? profile : profile.copyWith(locationLabel: address);
}

Map<String, dynamic> _profileUpdateBody({
  required String fullName,
  required String email,
  required String address,
  String? shopName,
  double? latitude,
  double? longitude,
}) => {
  'name': fullName,
  'email': email,
  'address': address,
  'shopName': shopName,
  'latitude': latitude,
  'longitude': longitude,
};

/// Customer photos are private, so they are downloaded with the user's token and cached as a local file.
Future<String?> _downloadOwnPhoto(
  ApiClient api,
  Map<String, dynamic> profile,
) async {
  final photo = profile['photoUrl'] as String?;
  if (photo == null) return null;
  try {
    final bytes = await api.getBytes(ApiEndpoints.profilePhoto);
    final file = File(
      '${Directory.systemTemp.path}/sahayak-profile-${photo.hashCode}.img',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}

class UserProfileNotifier extends AsyncNotifier<UserProfileData> {
  @override
  Future<UserProfileData> build() async {
    ref.watch(sessionProvider.select((s) => s.isGuest));
    final api = ref.read(apiClientProvider);
    final res = await api.get(ApiEndpoints.profile);
    final data = res['data'] as Map<String, dynamic>;
    return _userProfileFromJson(
      data,
    ).copyWith(photoPath: await _downloadOwnPhoto(api, data));
  }

  Future<void> save(UserProfileData updated) async {
    final api = ref.read(apiClientProvider);
    final previousPhoto = state.valueOrNull?.photoPath;
    final res = await api.put(
      ApiEndpoints.profile,
      body: _profileUpdateBody(
        fullName: updated.fullName,
        email: updated.email,
        address: updated.address,
        latitude: updated.latitude,
        longitude: updated.longitude,
      ),
    );
    var data = res['data'] as Map<String, dynamic>;
    if (updated.photoPath != previousPhoto) {
      if (updated.photoPath == null) {
        await api.delete(ApiEndpoints.profilePhoto);
      } else {
        await api.postFile(
          ApiEndpoints.profilePhoto,
          filePath: updated.photoPath!,
        );
      }
      data =
          (await api.get(ApiEndpoints.profile))['data'] as Map<String, dynamic>;
    }
    final saved = _userProfileFromJson(data);
    state = AsyncData(
      saved.copyWith(
        photoPath: updated.photoPath == previousPhoto
            ? previousPhoto
            : await _downloadOwnPhoto(api, data),
        clearPhoto: updated.photoPath == null,
      ),
    );
    ref.read(sessionProvider.notifier).updateName(saved.fullName);
  }

  Future<void> requestMobileChangeOtp(String mobile) async {
    await ref
        .read(apiClientProvider)
        .post(ApiEndpoints.mobileChangeOtp, body: {'mobile': mobile});
  }

  Future<void> verifyMobileChange(String mobile, String code) async {
    final photo = state.valueOrNull?.photoPath;
    final res = await ref
        .read(apiClientProvider)
        .post(
          ApiEndpoints.mobileChangeVerify,
          body: {'mobile': mobile, 'code': code},
        );
    state = AsyncData(
      _userProfileFromJson(
        res['data'] as Map<String, dynamic>,
      ).copyWith(photoPath: photo),
    );
  }
}

final userProfileProvider =
    AsyncNotifierProvider<UserProfileNotifier, UserProfileData>(
      UserProfileNotifier.new,
    );

class SahayakProfileNotifier extends AsyncNotifier<SahayakProfileData> {
  @override
  Future<SahayakProfileData> build() async {
    ref.watch(sessionProvider.select((s) => s.isGuest));
    final res = await ref.read(apiClientProvider).get(ApiEndpoints.profile);
    return _withDetectedLocation(
      _sahayakProfileFromJson(
        res['data'] as Map<String, dynamic>,
        ref.read(apiClientProvider).baseUrl,
      ),
    );
  }

  Future<void> save(SahayakProfileData updated) async {
    final api = ref.read(apiClientProvider);
    final previousPhoto = state.valueOrNull?.photoPath;
    final res = await api.put(
      ApiEndpoints.profile,
      body: _profileUpdateBody(
        fullName: updated.fullName,
        email: updated.email,
        address: updated.serviceAddress,
        shopName: updated.shopName,
        latitude: updated.latitude,
        longitude: updated.longitude,
      ),
    );
    if (updated.photoPath != previousPhoto) {
      if (updated.photoPath == null) {
        await api.delete(ApiEndpoints.profilePhoto);
      } else {
        await api.postFile(
          ApiEndpoints.profilePhoto,
          filePath: updated.photoPath!,
        );
      }
    }
    final profile = updated.photoPath == previousPhoto
        ? res
        : await api.get(ApiEndpoints.profile);
    final saved = await _withDetectedLocation(
      _sahayakProfileFromJson(
        profile['data'] as Map<String, dynamic>,
        api.baseUrl,
      ),
    );
    state = AsyncData(saved);
    ref.read(sessionProvider.notifier).updateName(saved.fullName);
  }
}

final sahayakProfileProvider =
    AsyncNotifierProvider<SahayakProfileNotifier, SahayakProfileData>(
      SahayakProfileNotifier.new,
    );

/// Returns PENDING_ACCEPTANCE, ACTIVE, or NONE for the signed-in partner's listing.
final partnerListingStatusProvider = FutureProvider.autoDispose<String>((
  ref,
) async {
  ref.watch(sessionProvider.select((s) => s.isGuest));
  final res = await ref.read(apiClientProvider).get(ApiEndpoints.myListing);
  final data = res['data'] as Map<String, dynamic>?;
  return data?['status'] as String? ?? 'NONE';
});

// ------------------------------ Working Hours, Holidays & Slots (Req 7, IST)

class WorkingHoursNotifier extends Notifier<List<WorkingHoursDay>> {
  @override
  List<WorkingHoursDay> build() => [
    for (var day = 1; day <= 7; day++)
      WorkingHoursDay(
        weekday: day,
        isWorking: day != 7, // Sunday off by default
        startHour: 9,
        startMinute: 0,
        endHour: 19,
        endMinute: 0,
        breakStartHour: 13,
        breakStartMinute: 0,
        breakEndHour: 14,
        breakEndMinute: 0,
        slotDurationMinutes: 60,
        bufferMinutes: 15,
      ),
  ];

  void updateDay(WorkingHoursDay updated) {
    state = [
      for (final d in state)
        if (d.weekday == updated.weekday) updated else d,
    ];
  }

  void replaceDays(List<WorkingHoursDay> days) {
    state = [...days];
  }
}

final workingHoursProvider =
    NotifierProvider<WorkingHoursNotifier, List<WorkingHoursDay>>(
      WorkingHoursNotifier.new,
    );

class BlockedSlotsNotifier extends Notifier<List<BlockedSlot>> {
  @override
  List<BlockedSlot> build() => const [];

  void replaceBlocks(List<BlockedSlot> blocks) {
    state = [...blocks];
  }

  void addBlock(BlockedSlot block) {
    state = [...state, block];
  }

  void removeBlock(String id) {
    state = state.where((b) => b.id != id).toList();
  }
}

final blockedSlotsProvider =
    NotifierProvider<BlockedSlotsNotifier, List<BlockedSlot>>(
      BlockedSlotsNotifier.new,
    );

/// A Sahayak's published hours and blocked time, as served by booking-service.
class SahayakAvailability {
  const SahayakAvailability({required this.weeklyHours, required this.blocks});

  final List<WorkingHoursDay> weeklyHours;
  final List<BlockedSlot> blocks;
}

final sahayakAvailabilityProvider = FutureProvider.autoDispose
    .family<SahayakAvailability, String>((ref, sahayakId) async {
      final res = await ref
          .watch(apiClientProvider)
          .get(ApiEndpoints.sahayakAvailability(sahayakId));
      final data = res['data'] as Map<String, dynamic>;

      return partnerAvailabilityFromJson(data);
    });

final partnerAvailabilityProvider =
    FutureProvider.autoDispose<SahayakAvailability>((ref) async {
      final res = await ref
          .watch(apiClientProvider)
          .get(ApiEndpoints.partnerAvailability);
      return partnerAvailabilityFromJson(res['data'] as Map<String, dynamic>);
    });

SahayakAvailability partnerAvailabilityFromJson(Map<String, dynamic> data) {
  final hours = [
    for (final h in data['workingHours'] as List)
      _workingHoursFromJson(h as Map<String, dynamic>),
  ];
  final blocks = [
    for (final b in data['blocks'] as List)
      blockedSlotFromJson(b as Map<String, dynamic>),
  ];
  return SahayakAvailability(weeklyHours: hours, blocks: blocks);
}

WorkingHoursDay _workingHoursFromJson(Map<String, dynamic> j) {
  final start = j['startMinute'] as int;
  final end = j['endMinute'] as int;
  final breakStart = j['breakStartMinute'] as int?;
  final breakEnd = j['breakEndMinute'] as int?;
  return WorkingHoursDay(
    weekday: j['weekday'] as int,
    isWorking: j['isWorking'] as bool,
    startHour: start ~/ 60,
    startMinute: start % 60,
    endHour: end ~/ 60,
    endMinute: end % 60,
    breakStartHour: breakStart == null ? null : breakStart ~/ 60,
    breakStartMinute: breakStart == null ? null : breakStart % 60,
    breakEndHour: breakEnd == null ? null : breakEnd ~/ 60,
    breakEndMinute: breakEnd == null ? null : breakEnd % 60,
    slotDurationMinutes: j['slotDurationMinutes'] as int,
    bufferMinutes: j['bufferMinutes'] as int,
  );
}

BlockedSlot blockedSlotFromJson(Map<String, dynamic> j) {
  final start = j['startMinute'] as int?;
  final end = j['endMinute'] as int?;
  return BlockedSlot(
    id: j['id'] as String,
    date: DateTime.parse(j['date'] as String),
    startHour: start == null ? null : start ~/ 60,
    startMinute: start == null ? null : start % 60,
    endHour: end == null ? null : end ~/ 60,
    endMinute: end == null ? null : end % 60,
    reason: (j['reason'] as String?) ?? '',
  );
}

/// Computes IST (`Asia/Kolkata`, UTC+05:30) slot availability for a Sahayak on a date.
List<TimeSlotOption> computeAvailableSlots({
  required DateTime date,
  required String sahayakId,
  required List<WorkingHoursDay> weeklyHours,
  required List<BlockedSlot> blockedSlots,
  required List<Booking> bookings,
}) {
  final dayConfig = weeklyHours.firstWhere(
    (d) => d.weekday == date.weekday,
    orElse: () => WorkingHoursDay(
      weekday: date.weekday,
      isWorking: false,
      startHour: 9,
      startMinute: 0,
      endHour: 18,
      endMinute: 0,
    ),
  );

  if (!dayConfig.isWorking) return const [];

  // Full-day holiday check
  final dayBlocks = blockedSlots.where(
    (b) =>
        b.date.year == date.year &&
        b.date.month == date.month &&
        b.date.day == date.day,
  );
  if (dayBlocks.any((b) => b.isFullDay)) return const [];

  final now = DateTime.now();
  final stepMins = dayConfig.slotDurationMinutes + dayConfig.bufferMinutes;
  final startTotal = dayConfig.startHour * 60 + dayConfig.startMinute;
  final endTotal = dayConfig.endHour * 60 + dayConfig.endMinute;

  final activeBookings = bookings.where(
    (b) =>
        b.sahayakId == sahayakId &&
        b.status != BookingStatus.cancelled &&
        b.status != BookingStatus.declined &&
        b.scheduledAt.year == date.year &&
        b.scheduledAt.month == date.month &&
        b.scheduledAt.day == date.day,
  );

  final slots = <TimeSlotOption>[];
  for (
    var mins = startTotal;
    mins + dayConfig.slotDurationMinutes <= endTotal;
    mins += stepMins
  ) {
    final h = mins ~/ 60;
    final m = mins % 60;
    final slotDt = DateTime(date.year, date.month, date.day, h, m);

    if (slotDt.isBefore(now.add(const Duration(minutes: 15)))) {
      slots.add(
        TimeSlotOption(dateTime: slotDt, available: false, reason: 'Past'),
      );
      continue;
    }

    // Break overlap check
    if (dayConfig.hasBreak) {
      final bStart =
          dayConfig.breakStartHour! * 60 + dayConfig.breakStartMinute!;
      final bEnd = dayConfig.breakEndHour! * 60 + dayConfig.breakEndMinute!;
      final slotEnd = mins + dayConfig.slotDurationMinutes;
      if (mins < bEnd && slotEnd > bStart) {
        slots.add(
          TimeSlotOption(dateTime: slotDt, available: false, reason: 'Break'),
        );
        continue;
      }
    }

    // Blocked slot overlap check
    final blocked = dayBlocks.any((b) {
      if (b.isFullDay) return true;
      final bStart = b.startHour! * 60 + (b.startMinute ?? 0);
      final bEnd = b.endHour! * 60 + (b.endMinute ?? 0);
      final slotEnd = mins + dayConfig.slotDurationMinutes;
      return mins < bEnd && slotEnd > bStart;
    });
    if (blocked) {
      slots.add(
        TimeSlotOption(dateTime: slotDt, available: false, reason: 'Blocked'),
      );
      continue;
    }

    // Existing booking overlap + buffer check
    final conflict = activeBookings.any((b) {
      final bMins = b.scheduledAt.hour * 60 + b.scheduledAt.minute;
      return (mins - bMins).abs() < stepMins;
    });
    if (conflict) {
      slots.add(
        TimeSlotOption(dateTime: slotDt, available: false, reason: 'Booked'),
      );
      continue;
    }

    slots.add(TimeSlotOption(dateTime: slotDt, available: true));
  }

  return slots;
}

// --------------------------------------------------- Recent Searches (Req 8)

class RecentSearchesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    final saved = await AppPrefs.recentSearches();
    if (saved.isNotEmpty) state = saved;
  }

  Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final next = [
      q,
      ...state.where((e) => e.toLowerCase() != q.toLowerCase()),
    ].take(8).toList();
    state = next;
    await AppPrefs.saveRecentSearches(next);
  }

  Future<void> clear() async {
    state = const [];
    await AppPrefs.saveRecentSearches(const []);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );

// -------------------------------------------------- Support Tickets (Req 12)

class SupportTicketsNotifier extends Notifier<List<SupportTicket>> {
  @override
  List<SupportTicket> build() {
    return const [];
  }

  static SupportTicketStatus _status(String? s) => switch (s?.toUpperCase()) {
    'CLOSED' => SupportTicketStatus.closed,
    'RESOLVED' => SupportTicketStatus.resolved,
    'IN_PROGRESS' ||
    'WAITING_FOR_CUSTOMER' ||
    'ESCALATED' => SupportTicketStatus.inProgress,
    _ => SupportTicketStatus.open,
  };

  static SupportTicket _fromJson(Map<String, dynamic> j) => SupportTicket(
    id: j['id'] as String,
    reference: (j['reference'] as String?) ?? '',
    category: (j['category'] as String?) ?? '',
    subject: (j['subject'] as String?) ?? '',
    description: (j['description'] as String?) ?? '',
    status: _status(j['status'] as String?),
    createdAt:
        DateTime.tryParse((j['createdAt'] as String?) ?? '')?.toLocal() ??
        DateTime.now(),
  );

  Future<List<SupportTicket>> loadFromBackend() async {
    final res = await ref
        .read(apiClientProvider)
        .get(ApiEndpoints.supportTickets);
    final data = (res['data'] as List?) ?? const [];
    return [
      for (final j in data) _fromJson(Map<String, dynamic>.from(j as Map)),
    ];
  }

  Future<void> refresh() async {
    state = await loadFromBackend();
  }

  /// Sends the request to the backend so it appears in the admin Tickets page.
  Future<SupportTicket> submit({
    required String category,
    required String subject,
    required String description,
  }) async {
    final res = await ref
        .read(apiClientProvider)
        .post(
          ApiEndpoints.supportTickets,
          body: {
            'category': category,
            'subject': subject.trim(),
            'description': description.trim(),
            'requesterName': ref.read(sessionProvider).name,
          },
        );
    final ticket = _fromJson(Map<String, dynamic>.from(res['data'] as Map));
    state = [ticket, ...state];
    return ticket;
  }
}

final supportTicketsProvider =
    NotifierProvider<SupportTicketsNotifier, List<SupportTicket>>(
      SupportTicketsNotifier.new,
    );

// ------------------------------------------- Dynamic Categories Pagination (Req 15)

class CategoryPageState {
  const CategoryPageState({
    required this.items,
    required this.hasMore,
    required this.loadingMore,
    required this.page,
  });

  final List<ServiceCategory> items;
  final bool hasMore;
  final bool loadingMore;
  final int page;
}

class PaginatedCategoriesNotifier extends AsyncNotifier<CategoryPageState> {
  static const int _pageSize = 8;

  @override
  Future<CategoryPageState> build() async {
    final all = await ref.read(repositoryProvider).getCategories();
    final active = all.where((c) => c.isActive).toList();
    final first = active.take(_pageSize).toList();
    return CategoryPageState(
      items: first,
      hasMore: active.length > first.length,
      loadingMore: false,
      page: 1,
    );
  }

  Future<void> loadMore() async {
    final cur = state.valueOrNull;
    if (cur == null || !cur.hasMore || cur.loadingMore) return;
    state = AsyncData(
      CategoryPageState(
        items: cur.items,
        hasMore: cur.hasMore,
        loadingMore: true,
        page: cur.page,
      ),
    );
    try {
      final all = await ref.read(repositoryProvider).getCategories();
      final active = all.where((c) => c.isActive).toList();
      final nextPage = cur.page + 1;
      final nextItems = active.take(nextPage * _pageSize).toList();
      state = AsyncData(
        CategoryPageState(
          items: nextItems,
          hasMore: active.length > nextItems.length,
          loadingMore: false,
          page: nextPage,
        ),
      );
    } catch (_) {
      state = AsyncData(cur);
      rethrow;
    }
  }
}

final paginatedCategoriesProvider =
    AsyncNotifierProvider<PaginatedCategoriesNotifier, CategoryPageState>(
      PaginatedCategoriesNotifier.new,
    );

// ----------------------------------------- Live Location Sharing State (Req 11)

class LiveLocationNotifier extends Notifier<Map<String, LiveLocationSnapshot>> {
  @override
  Map<String, LiveLocationSnapshot> build() => const {};

  void updateLocation(
    String bookingId, {
    required double lat,
    required double lng,
    int? etaMinutes,
  }) {
    state = {
      ...state,
      bookingId: LiveLocationSnapshot(
        lat: lat,
        lng: lng,
        updatedAt: DateTime.now(),
        statusLabel: 'Sahayak is travelling to your service location',
        etaMinutes: etaMinutes,
      ),
    };
  }

  void stopSharing(String bookingId) {
    if (!state.containsKey(bookingId)) return;
    state = {...state}..remove(bookingId);
  }
}

final liveLocationProvider =
    NotifierProvider<LiveLocationNotifier, Map<String, LiveLocationSnapshot>>(
      LiveLocationNotifier.new,
    );

/// Generates a deterministic Bengaluru coordinate offset for a booking when
/// real GPS coordinates are not supplied in mock mode.
(double lat, double lng) defaultBengaluruCoords(String seed) {
  final r = Random(seed.hashCode);
  return (
    12.9716 + (r.nextDouble() - 0.5) * 0.02,
    77.6412 + (r.nextDouble() - 0.5) * 0.02,
  );
}
