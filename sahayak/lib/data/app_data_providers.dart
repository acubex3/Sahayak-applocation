import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_endpoints.dart';
import '../core/services/app_prefs.dart';
import 'mock_data.dart';
import 'models.dart';
import 'providers.dart';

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
        'Standard 10% platform commission',
        'In-app booking & OTP support',
      ],
      limitations: [
        'Standard search ranking',
        'Limited to 1 service category',
      ],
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
      commissionRateOverride: 0.08,
      benefits: [
        'Priority listing in nearby & category search',
        'Unlimited booking requests',
        'Reduced 8% platform commission',
        'Up to 3 service categories',
        'Priority customer support',
      ],
      limitations: [
        'Quarterly renewal cycle',
      ],
    ),
    SubscriptionPlan(
      id: 'plan_elite',
      code: 'ELITE_1499',
      name: 'Sahayak Elite',
      tagline: 'Maximum reach & lowest commission',
      priceInr: 1499,
      durationDays: 365,
      durationLabel: '1 Year',
      commissionRateOverride: 0.05,
      benefits: [
        'Top-featured placement in your service area',
        'Unlimited booking requests & urgent alerts',
        'Lowest 5% platform commission',
        'Up to 5 service categories',
        'Dedicated partner support line',
      ],
      limitations: [
        'Annual commitment',
      ],
    ),
  ];
}

final subscriptionPlansProvider =
    NotifierProvider<SubscriptionPlansNotifier, List<SubscriptionPlan>>(
      SubscriptionPlansNotifier.new,
    );

class ActiveSubscriptionNotifier extends Notifier<SahayakSubscription?> {
  @override
  SahayakSubscription? build() {
    final plans = ref.read(subscriptionPlansProvider);
    final now = DateTime.now();
    return SahayakSubscription(
      id: 'sub_init_1',
      plan: plans.first,
      status: SubscriptionStatus.active,
      startsAt: now.subtract(const Duration(days: 12)),
      expiresAt: now.add(const Duration(days: 18)),
      autoRenew: true,
      lastTransactionId: 'pay_seed_199',
    );
  }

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
  final Set<String> _processedIdempotencyKeys = {};
  final Set<String> _processedPaymentIds = {};

  @override
  List<PaymentRecord> build() {
    final now = DateTime.now();
    return [
      PaymentRecord(
        id: 'tx_1',
        orderId: 'order_seed_001',
        paymentId: 'pay_seed_001',
        purpose: PaymentPurpose.booking,
        title: 'Switchboard Repair · Ramesh Kumar',
        amountInr: 450,
        status: PaymentStatus.paid,
        createdAt: now.subtract(const Duration(days: 2)),
        referenceLabel: 'SHY-2026-0004',
        commission: CommissionBreakdown.fromBookingAmount(450, rate: 0.10),
      ),
      PaymentRecord(
        id: 'tx_2',
        orderId: 'order_seed_002',
        paymentId: 'pay_seed_199',
        purpose: PaymentPurpose.subscription,
        title: 'Starter Plan (1 Month)',
        amountInr: 199,
        status: PaymentStatus.paid,
        createdAt: now.subtract(const Duration(days: 12)),
        referenceLabel: 'STARTER_199',
      ),
    ];
  }

  /// Simulates backend `POST /payments/orders` with idempotency protection.
  String createBackendOrder({
    required String idempotencyKey,
    required int amountInr,
  }) {
    if (amountInr <= 0) {
      throw ArgumentError('Amount must be positive');
    }
    return 'order_${idempotencyKey.hashCode.abs()}_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Simulates backend `POST /payments/verify` (HMAC-SHA256 + duplicate guard).
  PaymentRecord verifyAndRecord({
    required String idempotencyKey,
    required String orderId,
    required String? paymentId,
    required String? signature,
    required PaymentPurpose purpose,
    required String title,
    required int amountInr,
    required PaymentStatus status,
    double commissionRate = 0.10,
    String? referenceLabel,
    String? failureReason,
  }) {
    // Prevent duplicate transaction processing
    if (_processedIdempotencyKeys.contains(idempotencyKey)) {
      return state.firstWhere(
        (p) => p.orderId == orderId,
        orElse: () => state.first,
      );
    }
    if (paymentId != null && _processedPaymentIds.contains(paymentId)) {
      return state.firstWhere(
        (p) => p.paymentId == paymentId,
        orElse: () => state.first,
      );
    }

    // Backend signature check simulation: paid requires non-empty paymentId & signature
    final verified =
        status == PaymentStatus.paid &&
        paymentId != null &&
        paymentId.isNotEmpty &&
        signature != null &&
        signature.isNotEmpty;

    final effectiveStatus = status == PaymentStatus.paid && !verified
        ? PaymentStatus.failed
        : status;

    final record = PaymentRecord(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      orderId: orderId,
      paymentId: paymentId,
      purpose: purpose,
      title: title,
      amountInr: amountInr,
      status: effectiveStatus,
      createdAt: DateTime.now(),
      referenceLabel: referenceLabel,
      failureReason: effectiveStatus == PaymentStatus.failed
          ? (failureReason ?? 'Signature verification failed')
          : failureReason,
      commission: purpose == PaymentPurpose.booking &&
              effectiveStatus == PaymentStatus.paid
          ? CommissionBreakdown.fromBookingAmount(
              amountInr,
              rate: commissionRate,
            )
          : null,
    );

    _processedIdempotencyKeys.add(idempotencyKey);
    if (paymentId != null && effectiveStatus == PaymentStatus.paid) {
      _processedPaymentIds.add(paymentId);
    }
    state = [record, ...state];
    return record;
  }
}

final paymentHistoryProvider =
    NotifierProvider<PaymentHistoryNotifier, List<PaymentRecord>>(
      PaymentHistoryNotifier.new,
    );

// ------------------------------------------------- Favourite Sahayaks (Req 4)

class FavouritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {'ramesh', 'sunita'};

  void toggle(String sahayakId) {
    if (state.contains(sahayakId)) {
      state = {...state}..remove(sahayakId);
    } else {
      state = {...state, sahayakId};
    }
  }

  void remove(String sahayakId) {
    state = {...state}..remove(sahayakId);
  }
}

final favouritesProvider = NotifierProvider<FavouritesNotifier, Set<String>>(
  FavouritesNotifier.new,
);

// ------------------------------------------- User & Sahayak Profiles (Req 6)

class UserProfileNotifier extends Notifier<UserProfileData> {
  @override
  UserProfileData build() => const UserProfileData(
    id: MockData.customerId,
    fullName: MockData.customerName,
    mobile: MockData.customerPhone,
    email: 'aarav.mehta@example.com',
    address: '100ft Rd, Indiranagar, Bengaluru 560038',
    locationLabel: 'Indiranagar, Bengaluru',
  );

  void update(UserProfileData updated) {
    state = updated;
    ref.read(sessionProvider.notifier).signInCustomer(updated.fullName);
  }
}

final userProfileProvider =
    NotifierProvider<UserProfileNotifier, UserProfileData>(
      UserProfileNotifier.new,
    );

class SahayakProfileNotifier extends Notifier<SahayakProfileData> {
  @override
  SahayakProfileData build() => const SahayakProfileData(
    id: MockData.partnerId,
    fullName: 'Ramesh Kumar',
    mobile: '+91 98450 11223',
    email: 'ramesh.kumar@example.com',
    shopName: 'Kumar Electricals & Services',
    serviceAddress: '12th Main, HAL 2nd Stage, Indiranagar, Bengaluru',
    locationLabel: 'Indiranagar, Bengaluru',
    about:
        'Licensed residential electrician specializing in MCB trips, inverter wiring, ceiling fans, and emergency fault finding in Indiranagar.',
    categoryIds: ['electrician', 'appliances'],
    upiId: 'ramesh@okaxis',
    serviceRadiusKm: 5.0,
  );

  void update(SahayakProfileData updated) {
    state = updated;
    ref.read(sessionProvider.notifier).signInPartner(updated.fullName);
  }
}

final sahayakProfileProvider =
    NotifierProvider<SahayakProfileNotifier, SahayakProfileData>(
      SahayakProfileNotifier.new,
    );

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
}

final workingHoursProvider =
    NotifierProvider<WorkingHoursNotifier, List<WorkingHoursDay>>(
      WorkingHoursNotifier.new,
    );

class BlockedSlotsNotifier extends Notifier<List<BlockedSlot>> {
  @override
  List<BlockedSlot> build() => const [];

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

      final hours = [
        for (final h in data['workingHours'] as List)
          _workingHoursFromJson(h as Map<String, dynamic>),
      ];
      final blocks = [
        for (final b in data['blocks'] as List)
          _blockFromJson(b as Map<String, dynamic>),
      ];
      return SahayakAvailability(weeklyHours: hours, blocks: blocks);
    });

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

BlockedSlot _blockFromJson(Map<String, dynamic> j) {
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
  for (var mins = startTotal;
      mins + dayConfig.slotDurationMinutes <= endTotal;
      mins += stepMins) {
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
    return const ['Electrician', 'AC Repair', 'Ramesh Kumar'];
  }

  Future<void> _load() async {
    final saved = await AppPrefs.recentSearches();
    if (saved.isNotEmpty) state = saved;
  }

  Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final next = [q, ...state.where((e) => e.toLowerCase() != q.toLowerCase())]
        .take(8)
        .toList();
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
  List<SupportTicket> build() => [
    SupportTicket(
      id: 'tkt_1',
      reference: 'SUP-2026-0104',
      category: 'Commission & Payouts',
      subject: 'UPI settlement confirmation',
      description: 'Checking settlement status for last week.',
      status: SupportTicketStatus.resolved,
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
    ),
  ];

  SupportTicket submit({
    required String category,
    required String subject,
    required String description,
  }) {
    final n = 105 + state.length;
    final ticket = SupportTicket(
      id: 'tkt_${DateTime.now().microsecondsSinceEpoch}',
      reference: 'SUP-${DateTime.now().year}-${n.toString().padLeft(4, '0')}',
      category: category,
      subject: subject.trim(),
      description: description.trim(),
      status: SupportTicketStatus.open,
      createdAt: DateTime.now(),
    );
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
