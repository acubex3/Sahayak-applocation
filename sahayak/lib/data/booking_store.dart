import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/services/analytics_service.dart';
import 'app_data_providers.dart';
import 'models.dart';
import 'providers.dart';

/// Booking lifecycle state lives on booking-service. This notifier caches the
/// signed-in user's bookings and applies each API response to that cache. OTP
/// codes are fetched by the customer and cached so the UI can read them
/// synchronously.
enum OtpKind { start, completion }

final bookingLoadStateProvider = StateProvider<AsyncValue<void>>(
  (ref) => const AsyncLoading(),
);

class OtpInfo {
  const OtpInfo(this.expiresAt, this.attemptsLeft);
  final DateTime expiresAt;
  final int attemptsLeft;
  bool get expired => DateTime.now().isAfter(expiresAt);
  bool get locked => attemptsLeft <= 0;
}

class _Otp {
  _Otp(this.code, this.expiresAt);
  final String code;
  final DateTime expiresAt;
  int attempts = 0;
}

class BookingStore extends Notifier<List<Booking>> {
  static const int maxOtpAttempts = 5;
  static const Duration otpTtl = Duration(minutes: 15);
  static const int maxBillAmount = 50000;

  final Map<String, _Otp> _startOtps = {};
  final Map<String, _Otp> _completionOtps = {};

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  List<Booking> build() {
    ref.listen(sessionProvider, (_, __) => _safeRefresh());
    Future.microtask(_safeRefresh);
    return const [];
  }

  // ------------------------------------------------------------- loading

  Session get _session => ref.read(sessionProvider);

  Booking _find(String id) {
    for (final b in state) {
      if (b.id == id) return b;
    }
    throw const NotFoundException('Booking not found');
  }

  void _safeRefresh() {
    refresh().catchError((Object _) {
      // The error is exposed through bookingLoadStateProvider.
    });
  }

  /// Loads every page of the signed-in user's bookings from the server.
  Future<void> refresh() async {
    ref.read(bookingLoadStateProvider.notifier).state = const AsyncLoading();
    try {
      await _loadBookings();
      ref.read(bookingLoadStateProvider.notifier).state = const AsyncData(null);
    } catch (error, stack) {
      ref.read(bookingLoadStateProvider.notifier).state = AsyncError(
        error,
        stack,
      );
      rethrow;
    }
  }

  /// Background poll: updates bookings without flashing loading or error states.
  Future<void> silentRefresh() async {
    try {
      await _loadBookings();
    } catch (_) {}
  }

  Future<void> _loadBookings() async {
    if (_session.role == UserRole.guest) {
      _startOtps.clear();
      _completionOtps.clear();
      state = const [];
      return;
    }
    if (_session.role == UserRole.partner) {
      final listing = await _api.get(ApiEndpoints.myListing);
      if ((listing['data'] as Map<String, dynamic>)['status'] == 'ACTIVE') {
        await _api.put(
          ApiEndpoints.partnerLink,
          body: {'sahayakId': _session.id},
        );
      }
    }
    final items = <Booking>[];
    var page = 1;
    var hasMore = true;
    while (hasMore) {
      final res = await _api.get(
        ApiEndpoints.bookings,
        queryParams: {'page': '$page', 'limit': '50'},
      );
      final data = res['data'] as Map<String, dynamic>;
      for (final j in data['items'] as List) {
        items.add(Booking.fromJson(j as Map<String, dynamic>));
      }
      hasMore = data['hasMore'] as bool? ?? false;
      page++;
    }
    state = [for (final b in items) _keepLocalFields(b)];
    for (final b in state) {
      await _syncOtp(b);
    }
    state = [...state];
  }

  /// Preserve local receipt fields that are not part of the booking API.
  Booking _keepLocalFields(Booking fresh) {
    for (final old in state) {
      if (old.id == fresh.id) {
        return fresh.copyWith(
          isPaid: old.isPaid,
          paymentTransactionId: old.paymentTransactionId,
        );
      }
    }
    return fresh;
  }

  /// Stores a booking returned by the API and updates the cached list.
  Booking _apply(Object? json) {
    final merged = _keepLocalFields(
      Booking.fromJson(json as Map<String, dynamic>),
    );
    final exists = state.any((b) => b.id == merged.id);
    state = exists
        ? [for (final b in state) b.id == merged.id ? merged : b]
        : [merged, ...state];
    return merged;
  }

  Future<Booking> _action(String path, {Map<String, dynamic>? body}) async {
    final res = await _api.post(path, body: body);
    final b = _apply(res['data']);
    await _syncOtp(b);
    return b;
  }

  // ----------------------------------------------------------------- OTPs

  OtpKind? _otpKindFor(Booking b) {
    if (_session.role != UserRole.customer || _session.id != b.customerId) {
      return null;
    }
    return switch (b.status) {
      BookingStatus.arrived => OtpKind.start,
      BookingStatus.completionSubmitted =>
        b.isRated ? OtpKind.completion : null,
      _ => null,
    };
  }

  /// Keeps the cached OTP in line with the booking state. Only the customer
  /// receives OTP codes; for everyone else the cache stays empty.
  Future<void> _syncOtp(Booking b) async {
    final kind = _otpKindFor(b);
    if (kind != OtpKind.start) _startOtps.remove(b.id);
    if (kind != OtpKind.completion) _completionOtps.remove(b.id);
    if (kind == null) return;
    try {
      final path = kind == OtpKind.start
          ? ApiEndpoints.bookingStartOtp(b.id)
          : ApiEndpoints.bookingCompletionOtp(b.id);
      final res = await _api.get(path);
      _storeOtp(b.id, kind, res['data'] as Map<String, dynamic>);
    } on AppException {
      // The customer can still regenerate the OTP from the booking screen.
    }
  }

  void _storeOtp(String id, OtpKind kind, Map<String, dynamic> json) {
    final otp = _Otp(
      json['code'] as String,
      DateTime.parse(json['expiresAt'] as String).toLocal(),
    );
    (kind == OtpKind.start ? _startOtps : _completionOtps)[id] = otp;
  }

  _Otp? _otpOf(String id, OtpKind kind) =>
      kind == OtpKind.start ? _startOtps[id] : _completionOtps[id];

  /// Customer only. The Sahayak account can never read the OTP.
  String? otpFor(String id, OtpKind kind) {
    final b = _find(id);
    final s = _session;
    if (s.role != UserRole.customer || s.id != b.customerId) return null;
    final otp = _otpOf(id, kind);
    if (otp == null || DateTime.now().isAfter(otp.expiresAt)) return null;
    return otp.code;
  }

  OtpInfo? otpInfo(String id, OtpKind kind) {
    final otp = _otpOf(id, kind);
    if (otp == null) return null;
    return OtpInfo(otp.expiresAt, maxOtpAttempts - otp.attempts);
  }

  /// Customer asks for a fresh OTP (expired or locked). Resets attempts.
  Future<void> regenerateOtp(String id) async {
    final b = _find(id);
    final kind = _otpKindFor(b);
    if (kind == null) {
      throw const BookingException('No OTP is needed right now.');
    }
    final res = await _api.post(ApiEndpoints.bookingRegenerateOtp(id));
    _storeOtp(id, kind, res['data'] as Map<String, dynamic>);
    state = [...state];
  }

  /// Verifies an OTP. Failed attempts are counted locally for the UI hint;
  /// the server enforces the real limit.
  Future<void> _verifyOtp(
    String id,
    OtpKind kind,
    String path,
    String code,
  ) async {
    final otp = _otpOf(id, kind);
    try {
      await _action(path, body: {'code': code.trim()});
    } on AppException {
      if (otp != null) otp.attempts++;
      state = [...state];
      rethrow;
    }
  }

  // ------------------------------------------------------ Stage 1: customer

  Future<Booking> create({
    required Sahayak sahayak,
    required RateItem rate,
    required String requirements,
    required String address,
    required DateTime scheduledAt,
  }) async {
    final s = _session;
    if (s.role != UserRole.customer) {
      throw const BookingException('Please sign in as a customer to book.');
    }
    if (address.trim().length < 5) {
      throw const BookingException('Enter the service address.');
    }
    if (scheduledAt.isBefore(
      DateTime.now().subtract(const Duration(minutes: 5)),
    )) {
      throw const BookingException('Choose a time in the future.');
    }
    final phone = await _ownMobile();
    final res = await _api.post(
      ApiEndpoints.bookings,
      body: {
        'customerName': s.name,
        'sahayakId': sahayak.id,
        'service': rate.name,
        'requirements': requirements.trim(),
        'address': address.trim(),
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        'urgent': false,
        'priceAgreementEnabled': true,
        'expectedServiceAmount': rate.price,
        if (phone != null) 'customerPhone': phone,
      },
    );
    final booking = _apply(res['data']);
    unawaited(AnalyticsService.logBookingCreated(booking.id));
    return booking;
  }

  /// The signed-in user's 10-digit mobile, shared only with the other party of an accepted booking.
  Future<String?> _ownMobile() async {
    try {
      final raw = _session.role == UserRole.partner
          ? (await ref.read(sahayakProfileProvider.future)).mobile
          : (await ref.read(userProfileProvider.future)).mobile;
      final digits = raw.replaceAll(RegExp(r'\D'), '');
      final ten = digits.length > 10
          ? digits.substring(digits.length - 10)
          : digits;
      return RegExp(r'^[6-9]\d{9}$').hasMatch(ten) ? ten : null;
    } catch (_) {
      return null;
    }
  }

  /// Rating is mandatory before the completion OTP is released.
  Future<void> rate(String id, int stars, {String? review}) async {
    if (stars < 1 || stars > 5) {
      throw const BookingException('Please select a star rating.');
    }
    final text = (review ?? '').trim();
    await _action(
      ApiEndpoints.bookingRating(id),
      body: {'rating': stars, if (text.isNotEmpty) 'review': text},
    );
  }

  Future<Booking> cancel(String id, {String? reason}) async {
    final cleanReason = (reason ?? '').trim();
    final booking = await _action(
      ApiEndpoints.bookingCancel(id),
      body: cleanReason.isEmpty ? null : {'reason': cleanReason},
    );
    if (booking.status == BookingStatus.cancelled) {
      _startOtps.remove(id);
      ref.read(liveLocationProvider.notifier).stopSharing(id);
    }
    return booking;
  }

  Future<void> respondToCancellation(
    String id, {
    required bool approved,
    String? note,
  }) async {
    final cleanNote = (note ?? '').trim();
    await _action(
      ApiEndpoints.bookingCancellationDecision(id),
      body: {'approved': approved, if (cleanNote.isNotEmpty) 'note': cleanNote},
    );
    if (approved) {
      _startOtps.remove(id);
      ref.read(liveLocationProvider.notifier).stopSharing(id);
    }
  }

  Future<void> reschedule(String id, DateTime newScheduledAt) async {
    await _action(
      ApiEndpoints.bookingReschedule(id),
      body: {'scheduledAt': newScheduledAt.toUtc().toIso8601String()},
    );
  }

  void markPaid(String id, String transactionId) {
    final b = _find(id);
    final updated = b.copyWith(
      isPaid: true,
      paymentTransactionId: transactionId,
      version: b.version + 1,
    );
    state = [
      for (final x in state)
        if (x.id == b.id) updated else x,
    ];
  }

  // ------------------------------------------------------ Stage 2: Sahayak

  Future<void> accept(String id) async {
    final booking = _find(id);
    final phone = await _ownMobile();
    await _action(
      ApiEndpoints.bookingAccept(id),
      body: booking.priceAgreementEnabled
          ? {
              'version': booking.version,
              if (phone != null) 'sahayakPhone': phone,
            }
          : null,
    );
  }

  Future<void> proposePrice(Booking booking, int amount) async {
    await _action(
      ApiEndpoints.bookingOffers(booking.id),
      body: {'amount': amount, 'version': booking.version},
    );
  }

  Future<void> acceptPriceOffer(Booking booking) async {
    if (booking.offerId == null) {
      throw const BookingException('No price offer is available.');
    }
    await _action(
      ApiEndpoints.bookingAcceptOffer(booking.id),
      body: {'offerId': booking.offerId},
    );
  }

  Future<void> decline(String id, {String? reason}) async {
    final clean = (reason ?? '').trim();
    await _action(
      ApiEndpoints.bookingDecline(id),
      body: {if (clean.isNotEmpty) 'reason': clean},
    );
  }

  // ------------------------------------------------- Stage 3: travel status

  Future<void> startTravel(String id, int etaMinutes) async {
    await _action(
      ApiEndpoints.bookingTravel(id),
      body: {'etaMinutes': etaMinutes},
    );
  }

  // ------------------------------------------------ Stage 4: arrival + OTP

  Future<void> markArrived(String id) async {
    await _action(ApiEndpoints.bookingArrive(id));
  }

  Future<void> verifyStartOtp(String id, String code) async {
    await _verifyOtp(
      id,
      OtpKind.start,
      ApiEndpoints.bookingVerifyStartOtp(id),
      code,
    );
  }

  // --------------------------------------------- Stage 6: complete the work

  Future<void> submitCompletion(String id, CompletionDetails d) async {
    await _action(
      ApiEndpoints.bookingCompletion(id),
      body: {
        'workDescription': d.workDescription.trim(),
        'serviceAmount': d.serviceAmount,
        'materials': [
          for (final m in d.materials) {'name': m.name, 'amount': m.amount},
        ],
        'additionalWork': d.additionalWork.trim(),
        'additionalCharges': d.additionalCharges,
      },
    );
  }

  // ---------------------------------------- Stage 7: completion OTP

  Future<void> verifyCompletionOtp(String id, String code) async {
    await _verifyOtp(
      id,
      OtpKind.completion,
      ApiEndpoints.bookingVerifyCompletionOtp(id),
      code,
    );
  }
}

final bookingStoreProvider = NotifierProvider<BookingStore, List<Booking>>(
  BookingStore.new,
);

/// Bookings of the signed-in customer, newest first.
final customerBookingsProvider = Provider<List<Booking>>((ref) {
  final s = ref.watch(sessionProvider);
  final list =
      ref
          .watch(bookingStoreProvider)
          .where((b) => b.customerId == s.id)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

/// Bookings assigned to the signed-in Sahayak, newest first.
final partnerBookingsProvider = Provider<List<Booking>>((ref) {
  final s = ref.watch(sessionProvider);
  final list =
      ref.watch(bookingStoreProvider).where((b) => b.sahayakId == s.id).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

final bookingByIdProvider = Provider.family<Booking?, String>((ref, id) {
  for (final b in ref.watch(bookingStoreProvider)) {
    if (b.id == id) return b;
  }
  return null;
});
