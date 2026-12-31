import 'package:flutter/material.dart';

enum UserRole { guest, customer, partner }

enum Availability { available, busy }

class ServiceCategory {
  const ServiceCategory(
    this.id,
    this.name,
    this.icon, {
    this.description = '',
    this.imageUrl,
    this.subcategories = const [],
    this.isActive = true,
  });

  final String id;
  final String name;
  final IconData icon;
  final String description;
  final String? imageUrl;
  final List<ServiceCategory> subcategories;
  final bool isActive;
}

class RateItem {
  const RateItem(this.name, this.description, this.price);
  final String name;
  final String description;
  final int price;
}

class Review {
  const Review(this.author, this.when, this.rating, this.text);
  final String author;
  final String when;
  final double rating;
  final String text;
}

class WorkMedia {
  const WorkMedia({required this.id, required this.isVideo, required this.url});
  final String id;
  final bool isVideo;
  final String url;
}

class HomeBannerConfig {
  const HomeBannerConfig({
    required this.id,
    required this.headlineLine1,
    required this.version,
    this.tagText,
    this.headlineLine2,
    this.subtitle,
    this.buttonText,
    this.backgroundImageUrl,
    this.foregroundImageUrl,
    this.styleConfig = const {},
    this.animationConfig = const {},
    this.tapAction = 'NONE',
    this.targetUrl,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String? tagText;
  final String headlineLine1;
  final String? headlineLine2;
  final String? subtitle;
  final String? buttonText;
  final String? backgroundImageUrl;
  final String? foregroundImageUrl;
  final Map<String, dynamic> styleConfig;
  final Map<String, dynamic> animationConfig;
  final String tapAction;
  final String? targetUrl;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int version;

  bool isScheduledAt(DateTime now) =>
      (startsAt == null || !now.isBefore(startsAt!)) &&
      (endsAt == null || now.isBefore(endsAt!));

  factory HomeBannerConfig.fromJson(Map<String, dynamic> json) {
    String? optionalText(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    DateTime? optionalInstant(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) return null;
      return DateTime.tryParse(value);
    }

    Map<String, dynamic> mapOrEmpty(String key) {
      final value = json[key];
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return value.map((k, v) => MapEntry('$k', v));
      return const {};
    }

    return HomeBannerConfig(
      id: json['id'] as String? ?? '',
      tagText: optionalText('tagText'),
      headlineLine1: optionalText('headlineLine1') ?? 'Find helpers',
      headlineLine2: optionalText('headlineLine2'),
      subtitle: optionalText('subtitle'),
      buttonText: optionalText('buttonText'),
      backgroundImageUrl: optionalText('backgroundImageUrl'),
      foregroundImageUrl: optionalText('foregroundImageUrl'),
      styleConfig: mapOrEmpty('styleConfig'),
      animationConfig: mapOrEmpty('animationConfig'),
      tapAction: optionalText('tapAction') ?? 'NONE',
      targetUrl: optionalText('targetUrl'),
      startsAt: optionalInstant('startsAt'),
      endsAt: optionalInstant('endsAt'),
      version: json['version'] is num ? (json['version'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tagText': tagText,
        'headlineLine1': headlineLine1,
        'headlineLine2': headlineLine2,
        'subtitle': subtitle,
        'buttonText': buttonText,
        'backgroundImageUrl': backgroundImageUrl,
        'foregroundImageUrl': foregroundImageUrl,
        'styleConfig': styleConfig,
        'animationConfig': animationConfig,
        'tapAction': tapAction,
        'targetUrl': targetUrl,
        'startsAt': startsAt?.toIso8601String(),
        'endsAt': endsAt?.toIso8601String(),
        'version': version,
      };
}

class AdvertisementConfig {
  const AdvertisementConfig({
    required this.id,
    required this.title,
    required this.positions,
    this.subtitle,
    this.imageUrl,
    this.buttonText,
    this.targetType = 'NONE',
    this.targetUrl,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? buttonText;
  final String targetType;
  final String? targetUrl;
  final List<String> positions;
  final DateTime? startsAt;
  final DateTime? endsAt;

  bool isScheduledAt(DateTime now) =>
      (startsAt == null || !now.isBefore(startsAt!)) &&
      (endsAt == null || now.isBefore(endsAt!));

  factory AdvertisementConfig.fromJson(Map<String, dynamic> json) {
    String? optionalText(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    DateTime? optionalInstant(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) return null;
      return DateTime.tryParse(value);
    }

    return AdvertisementConfig(
      id: json['id'] as String? ?? '',
      title: optionalText('title') ?? '',
      subtitle: optionalText('subtitle'),
      imageUrl: optionalText('imageUrl'),
      buttonText: optionalText('buttonText'),
      targetType: optionalText('targetType') ?? 'NONE',
      targetUrl: optionalText('targetUrl'),
      startsAt: optionalInstant('startsAt'),
      endsAt: optionalInstant('endsAt'),
      positions: (json['positions'] as List? ?? const [])
          .whereType<String>()
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'imageUrl': imageUrl,
        'buttonText': buttonText,
        'targetType': targetType,
        'targetUrl': targetUrl,
        'startsAt': startsAt?.toIso8601String(),
        'endsAt': endsAt?.toIso8601String(),
        'positions': positions,
      };
}

class Sahayak {
  const Sahayak({
    required this.id,
    required this.name,
    required this.title,
    required this.shortTitle,
    required this.categoryId,
    required this.experienceYears,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.visitFee,
    required this.availability,
    this.busyUntil,
    this.verified = true,
    required this.jobsDone,
    required this.etaMinutes,
    required this.about,
    required this.skills,
    required this.rates,
    required this.reviews,
    this.photoPath,
    this.lat,
    this.lng,
    this.online = false,
    this.lastSeenAt,
    this.media = const [],
  });

  final String id;
  final String name;
  final String title;
  final String shortTitle;
  final String categoryId;
  final int experienceYears;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final int visitFee;
  final Availability availability;
  final String? busyUntil;
  final bool verified;
  final int jobsDone;
  final int etaMinutes;
  final String about;
  final List<String> skills;
  final List<RateItem> rates;
  final List<Review> reviews;
  final String? photoPath;
  final double? lat;
  final double? lng;
  final bool online;
  final DateTime? lastSeenAt;
  final List<WorkMedia> media;

  bool get isAvailable => availability == Availability.available;

  Sahayak withMedia(List<WorkMedia> items) => Sahayak(
        id: id,
        name: name,
        title: title,
        shortTitle: shortTitle,
        categoryId: categoryId,
        experienceYears: experienceYears,
        rating: rating,
        reviewCount: reviewCount,
        distanceKm: distanceKm,
        visitFee: visitFee,
        availability: availability,
        busyUntil: busyUntil,
        verified: verified,
        jobsDone: jobsDone,
        etaMinutes: etaMinutes,
        about: about,
        skills: skills,
        rates: rates,
        reviews: reviews,
        photoPath: photoPath,
        lat: lat,
        lng: lng,
        online: online,
        lastSeenAt: lastSeenAt,
        media: items,
      );

  bool get hasDistance => distanceKm > 0;

  String get distanceLabel => !hasDistance
      ? 'Distance n/a'
      : distanceKm < 1
          ? '${(distanceKm * 1000).round()}m away'
          : '${distanceKm.toStringAsFixed(1)} km';
}

enum BookingStatus {
  pending,
  accepted,
  onTheWay,
  arrived,
  startOtpVerified,
  inProgress,
  completionSubmitted,
  completionOtpVerified,
  completed,
  declined,
  cancelled,
}

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
        BookingStatus.pending => 'Pending',
        BookingStatus.accepted => 'Accepted',
        BookingStatus.onTheWay => 'On the way',
        BookingStatus.arrived => 'Arrived',
        BookingStatus.startOtpVerified => 'Starting service',
        BookingStatus.inProgress => 'In progress',
        BookingStatus.completionSubmitted => 'Awaiting completion OTP',
        BookingStatus.completionOtpVerified => 'Finishing',
        BookingStatus.completed => 'Completed',
        BookingStatus.declined => 'Declined',
        BookingStatus.cancelled => 'Cancelled',
      };

  /// Service has been accepted and is under way (travel -> completion).
  bool get isActive =>
      this == BookingStatus.onTheWay ||
      this == BookingStatus.arrived ||
      this == BookingStatus.startOtpVerified ||
      this == BookingStatus.inProgress ||
      this == BookingStatus.completionSubmitted ||
      this == BookingStatus.completionOtpVerified;

  bool get isPending => this == BookingStatus.pending;
  bool get isAccepted => this == BookingStatus.accepted;

  /// Closed bookings: shown under Past / History.
  bool get isClosed =>
      this == BookingStatus.completed ||
      this == BookingStatus.declined ||
      this == BookingStatus.cancelled;

  bool get customerCanCancel =>
      this == BookingStatus.pending ||
      this == BookingStatus.accepted ||
      this == BookingStatus.onTheWay ||
      this == BookingStatus.arrived;

  bool get canReschedule =>
      this == BookingStatus.pending || this == BookingStatus.accepted;

  bool get canCall =>
      this == BookingStatus.accepted ||
      this == BookingStatus.onTheWay ||
      this == BookingStatus.arrived ||
      this == BookingStatus.startOtpVerified ||
      this == BookingStatus.inProgress ||
      this == BookingStatus.completionSubmitted;
}

class LineItem {
  const LineItem(this.name, this.amount);
  final String name;
  final int amount;
}

/// Work completion details submitted by the Sahayak.
class CompletionDetails {
  const CompletionDetails({
    required this.workDescription,
    required this.serviceAmount,
    this.materials = const [],
    this.additionalWork = '',
    this.additionalCharges = 0,
    this.photoPaths = const [],
    required this.submittedAt,
  });

  final String workDescription;
  final int serviceAmount;
  final List<LineItem> materials;
  final String additionalWork;
  final int additionalCharges;
  final List<String> photoPaths;
  final DateTime submittedAt;

  int get materialsTotal => materials.fold(0, (a, m) => a + m.amount);
  int get total => serviceAmount + materialsTotal + additionalCharges;
}

class StatusEvent {
  const StatusEvent(this.status, this.at);
  final BookingStatus status;
  final DateTime at;
}

class Booking {
  const Booking({
    required this.id,
    required this.reference,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.sahayakId,
    required this.sahayakName,
    required this.sahayakTitle,
    required this.sahayakPhone,
    required this.categoryName,
    required this.service,
    required this.requirements,
    required this.address,
    required this.scheduledAt,
    required this.baseAmount,
    required this.status,
    required this.createdAt,
    this.urgent = false,
    this.etaMinutes,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.declineReason,
    this.completion,
    this.history = const [],
    this.version = 1,
    this.priceAgreementEnabled = false,
    this.offerId,
    this.offerAmount,
    this.offerBy,
    this.isPaid = false,
    this.paymentTransactionId,
    this.paymentStatus = 'PAY_AFTER_SERVICE',
    this.destinationLat,
    this.destinationLng,
    this.rating,
    this.review,
    this.addressMasked = false,
    this.cancellationRequestStatus = 'NONE',
    this.cancellationReason,
    this.cancellationRequestedAt,
    this.cancellationResponseNote,
    this.clientFreeBookingAccessUsed = false,
  });

  /// Maps a booking-service `BookingDto`.
  factory Booking.fromJson(Map<String, dynamic> j) {
    final c = j['completion'] as Map<String, dynamic>?;
    return Booking(
      id: j['id'] as String,
      reference: j['reference'] as String,
      customerId: j['customerId'] as String,
      customerName: j['customerName'] as String,
      customerPhone: j['customerPhone'] as String? ?? '',
      sahayakId: j['sahayakId'] as String,
      sahayakName: j['sahayakName'] as String,
      sahayakTitle: j['sahayakTitle'] as String? ?? '',
      sahayakPhone: j['sahayakPhone'] as String? ?? '',
      categoryName: j['categoryName'] as String? ?? '',
      service: j['service'] as String,
      requirements: j['requirements'] as String? ?? '',
      address: j['address'] as String,
      addressMasked: j['addressMasked'] as bool? ?? false,
      scheduledAt: _instant(j['scheduledAt'])!,
      baseAmount: (j['baseAmount'] as num).toInt(),
      status: BookingStatus.values.byName(j['status'] as String),
      createdAt: _instant(j['createdAt'])!,
      urgent: j['urgent'] as bool? ?? false,
      etaMinutes: (j['etaMinutes'] as num?)?.toInt(),
      acceptedAt: _instant(j['acceptedAt']),
      startedAt: _instant(j['startedAt']),
      completedAt: _instant(j['completedAt']),
      declineReason: j['declineReason'] as String?,
      completion: c == null
          ? null
          : CompletionDetails(
              workDescription: c['workDescription'] as String? ?? '',
              serviceAmount: (c['serviceAmount'] as num).toInt(),
              materials: [
                for (final m in (c['materials'] as List? ?? const []))
                  LineItem(
                    (m as Map)['name'] as String,
                    (m['amount'] as num).toInt(),
                  ),
              ],
              additionalWork: c['additionalWork'] as String? ?? '',
              additionalCharges: (c['additionalCharges'] as num? ?? 0).toInt(),
              submittedAt: _instant(c['submittedAt']) ?? DateTime.now(),
            ),
      history: [
        for (final e in (j['history'] as List? ?? const []))
          StatusEvent(
            BookingStatus.values.byName((e as Map)['status'] as String),
            _instant(e['occurredAt'])!,
          ),
      ],
      version: (j['version'] as num? ?? 1).toInt(),
      priceAgreementEnabled: j['priceAgreementEnabled'] as bool? ?? false,
      offerId: j['offerId'] as String?,
      offerAmount: (j['offerAmount'] as num?)?.toInt(),
      offerBy: j['offerBy'] as String?,
      paymentStatus: j['paymentStatus'] as String? ?? 'PAY_AFTER_SERVICE',
      rating: (j['rating'] as num?)?.toInt(),
      review: j['review'] as String?,
      cancellationRequestStatus:
          j['cancellationRequestStatus'] as String? ?? 'NONE',
      cancellationReason: j['cancellationReason'] as String?,
      cancellationRequestedAt: _instant(j['cancellationRequestedAt']),
      cancellationResponseNote: j['cancellationResponseNote'] as String?,
      clientFreeBookingAccessUsed:
          j['clientFreeBookingAccessUsed'] as bool? ?? false,
    );
  }

  static DateTime? _instant(Object? v) =>
      v == null ? null : DateTime.parse(v as String).toLocal();

  final String id;

  /// Human-readable unique reference, e.g. SHY-2026-0007.
  final String reference;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String sahayakId;
  final String sahayakName;
  final String sahayakTitle;
  final String sahayakPhone;
  final String categoryName;
  final String service;
  final String requirements;
  final String address;
  final bool addressMasked;
  final DateTime scheduledAt;
  final int baseAmount;
  final BookingStatus status;
  final DateTime createdAt;
  final bool urgent;
  final int? etaMinutes;
  final DateTime? acceptedAt;

  /// Server timestamp of service start (after start-OTP verification).
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? declineReason;
  final CompletionDetails? completion;
  final List<StatusEvent> history;

  /// Incremented on every change; lets the backend reject stale updates.
  final int version;
  final bool priceAgreementEnabled;
  final String? offerId;
  final int? offerAmount;
  final String? offerBy;

  final bool isPaid;
  final String? paymentTransactionId;
  final String paymentStatus;
  final double? destinationLat;
  final double? destinationLng;

  /// Customer's star rating (1-5) and optional review, set before the completion OTP.
  final int? rating;
  final String? review;
  final String cancellationRequestStatus;
  final String? cancellationReason;
  final DateTime? cancellationRequestedAt;
  final String? cancellationResponseNote;
  final bool clientFreeBookingAccessUsed;

  bool get isRated => rating != null;

  int get finalAmount => completion?.total ?? baseAmount;

  Booking copyWith({
    DateTime? scheduledAt,
    BookingStatus? status,
    int? etaMinutes,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    String? declineReason,
    CompletionDetails? completion,
    List<StatusEvent>? history,
    int? version,
    bool? isPaid,
    String? paymentTransactionId,
    String? paymentStatus,
    bool? addressMasked,
  }) =>
      Booking(
        id: id,
        reference: reference,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        sahayakId: sahayakId,
        sahayakName: sahayakName,
        sahayakTitle: sahayakTitle,
        sahayakPhone: sahayakPhone,
        categoryName: categoryName,
        service: service,
        requirements: requirements,
        address: address,
        addressMasked: addressMasked ?? this.addressMasked,
        scheduledAt: scheduledAt ?? this.scheduledAt,
        baseAmount: baseAmount,
        status: status ?? this.status,
        createdAt: createdAt,
        urgent: urgent,
        etaMinutes: etaMinutes ?? this.etaMinutes,
        acceptedAt: acceptedAt ?? this.acceptedAt,
        startedAt: startedAt ?? this.startedAt,
        completedAt: completedAt ?? this.completedAt,
        declineReason: declineReason ?? this.declineReason,
        completion: completion ?? this.completion,
        history: history ?? this.history,
        version: version ?? this.version,
        priceAgreementEnabled: priceAgreementEnabled,
        offerId: offerId,
        offerAmount: offerAmount,
        offerBy: offerBy,
        isPaid: isPaid ?? this.isPaid,
        paymentTransactionId: paymentTransactionId ?? this.paymentTransactionId,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        destinationLat: destinationLat,
        destinationLng: destinationLng,
        rating: rating,
        review: review,
        cancellationRequestStatus: cancellationRequestStatus,
        cancellationReason: cancellationReason,
        cancellationRequestedAt: cancellationRequestedAt,
        cancellationResponseNote: cancellationResponseNote,
        clientFreeBookingAccessUsed: clientFreeBookingAccessUsed,
      );
}

enum NotificationKind { booking, update, jobAlert, commission }

enum NotificationSource { notifications, liveJobs }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.icon,
    required this.kind,
    this.unread = false,
    this.highlight = false,
    this.bookingId,
    this.jobId,
    this.source = NotificationSource.notifications,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final IconData icon;
  final NotificationKind kind;
  final bool unread;
  final bool highlight;

  /// When set, tapping the notification opens that booking.
  final String? bookingId;
  final String? jobId;
  final NotificationSource source;
  final DateTime? createdAt;

  AppNotification copyWith({bool? unread}) => AppNotification(
        id: id,
        title: title,
        body: body,
        timeLabel: timeLabel,
        icon: icon,
        kind: kind,
        unread: unread ?? this.unread,
        highlight: highlight,
        bookingId: bookingId,
        jobId: jobId,
        source: source,
        createdAt: createdAt,
      );
}

class Session {
  const Session({
    required this.role,
    this.name = 'Guest',
    this.id = '',
    this.profileComplete = true,
    this.approved = true,
  });
  final UserRole role;
  final String name;

  /// Customer id or Sahayak id of the signed-in account.
  final String id;

  /// False for accounts (e.g. Google sign-in) that still need mobile, OTP and
  /// the remaining details before they can use the app.
  final bool profileComplete;

  /// False for a Sahayak whose admin approval is still pending or was rejected.
  final bool approved;

  bool get isGuest => role == UserRole.guest;
}

class FaqItem {
  const FaqItem(this.question, this.answer);
  final String question;
  final String answer;
}

// ------------------------------------------------------------ Subscriptions

enum SubscriptionStatus {
  none,
  pendingVerification,
  active,
  expired,
  cancelled
}

class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.code,
    required this.name,
    required this.tagline,
    required this.priceInr,
    required this.durationDays,
    required this.durationLabel,
    required this.benefits,
    required this.limitations,
    this.isPopular = false,
    this.commissionRateOverride,
  });

  final String id;
  final String code;
  final String name;
  final String tagline;
  final int priceInr;
  final int durationDays;
  final String durationLabel;
  final List<String> benefits;
  final List<String> limitations;
  final bool isPopular;
  final double? commissionRateOverride;
}

class SahayakSubscription {
  const SahayakSubscription({
    required this.id,
    required this.plan,
    required this.status,
    this.startsAt,
    this.expiresAt,
    this.autoRenew = false,
    this.lastTransactionId,
  });

  final String id;
  final SubscriptionPlan plan;
  final SubscriptionStatus status;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final bool autoRenew;
  final String? lastTransactionId;

  bool get isActive =>
      status == SubscriptionStatus.active &&
      expiresAt != null &&
      expiresAt!.isAfter(DateTime.now());
}

// --------------------------------------------------- Razorpay & Commission

enum PaymentPurpose {
  booking,
  bookingPlatformFee,
  subscription,
  commissionSettlement,
  liveWorkPostSubscription,
  liveWorkAcceptSubscription,
}

enum PaymentStatus {
  created,
  pending,
  paid,
  failed,
  cancelled,
  refundPending,
  refunded,
  refundFailed,
}

class CommissionBreakdown {
  const CommissionBreakdown({
    required this.customerPaidInr,
    required this.platformCommissionRate,
    required this.platformCommissionInr,
    required this.sahayakEarningsInr,
    this.refundAmountInr = 0,
  });

  final int customerPaidInr;
  final double platformCommissionRate;
  final int platformCommissionInr;
  final int sahayakEarningsInr;
  final int refundAmountInr;

  factory CommissionBreakdown.fromBookingAmount(
    int amountInr, {
    double rate = 0.10,
    int refundInr = 0,
  }) {
    final fee = (amountInr * rate).round();
    return CommissionBreakdown(
      customerPaidInr: amountInr,
      platformCommissionRate: rate,
      platformCommissionInr: fee,
      sahayakEarningsInr: amountInr - fee,
      refundAmountInr: refundInr,
    );
  }
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.orderId,
    required this.purpose,
    required this.title,
    required this.amountInr,
    required this.status,
    required this.createdAt,
    this.paymentId,
    this.commission,
    this.referenceLabel,
    this.failureReason,
    this.publicKeyId,
    this.refundId,
    this.refundStatus,
  });

  final String id;
  final String orderId;
  final PaymentPurpose purpose;
  final String title;
  final int amountInr;
  final PaymentStatus status;
  final DateTime createdAt;
  final String? paymentId;
  final CommissionBreakdown? commission;
  final String? referenceLabel;
  final String? failureReason;
  final String? publicKeyId;
  final String? refundId;
  final String? refundStatus;

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    final purpose = switch (json['purpose'] as String) {
      'BOOKING' => PaymentPurpose.booking,
      'BOOKING_PLATFORM_FEE' => PaymentPurpose.bookingPlatformFee,
      'COMMISSION_SETTLEMENT' => PaymentPurpose.commissionSettlement,
      'SUBSCRIPTION' => PaymentPurpose.subscription,
      'LIVE_WORK_POST_SUBSCRIPTION' => PaymentPurpose.liveWorkPostSubscription,
      'LIVE_WORK_ACCEPT_SUBSCRIPTION' => PaymentPurpose.liveWorkAcceptSubscription,
      _ => throw const FormatException('Unknown payment purpose'),
    };
    final status = switch (json['status'] as String) {
      'PAID' => PaymentStatus.paid,
      'FAILED' => PaymentStatus.failed,
      'CANCELLED' => PaymentStatus.cancelled,
      'REFUNDED' => PaymentStatus.refunded,
      'REFUND_PENDING' => PaymentStatus.refundPending,
      'REFUND_FAILED' => PaymentStatus.refundFailed,
      'PENDING' => PaymentStatus.pending,
      _ => PaymentStatus.created,
    };
    return PaymentRecord(
      id: json['id'] as String,
      orderId: json['orderId'] as String? ?? '',
      paymentId: json['paymentId'] as String?,
      purpose: purpose,
      title: switch (purpose) {
        PaymentPurpose.commissionSettlement => 'Platform Commission Settlement',
        PaymentPurpose.subscription =>
          'Sahayak Subscription${json['referenceId'] == null ? '' : ' · ${json['referenceId']}'}',
        PaymentPurpose.liveWorkPostSubscription =>
          'Live Work Posting Subscription${json['referenceId'] == null ? '' : ' · ${json['referenceId']}'}',
        PaymentPurpose.liveWorkAcceptSubscription =>
          'Live Work Acceptance Subscription${json['referenceId'] == null ? '' : ' · ${json['referenceId']}'}',
        PaymentPurpose.booking => 'Service Booking Payment',
        PaymentPurpose.bookingPlatformFee => 'Booking Platform Charge',
      },
      amountInr: (json['amountInr'] as num).toInt(),
      status: status,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      referenceLabel: json['referenceId'] as String?,
      failureReason: json['failureReason'] as String?,
      publicKeyId: json['publicKeyId'] as String?,
      refundId: json['refundId'] as String?,
      refundStatus: json['refundStatus'] as String?,
    );
  }
}

// ------------------------------------------------------ Editable Profiles

class UserProfileData {
  const UserProfileData({
    required this.id,
    required this.fullName,
    required this.mobile,
    required this.email,
    required this.address,
    required this.locationLabel,
    this.latitude,
    this.longitude,
    this.photoPath,
    this.displayId,
    this.mobileVerified = true,
    this.nomineeName,
    this.nomineeRelation,
    this.nomineeMobile,
  });

  final String id;
  final String fullName;
  final String mobile;
  final String email;
  final String address;
  final String locationLabel;
  final double? latitude;
  final double? longitude;
  final String? photoPath;
  final String? displayId;
  final bool mobileVerified;
  final String? nomineeName;
  final String? nomineeRelation;
  final String? nomineeMobile;

  UserProfileData copyWith({
    String? fullName,
    String? mobile,
    String? email,
    String? address,
    String? locationLabel,
    double? latitude,
    double? longitude,
    String? photoPath,
    String? displayId,
    bool clearPhoto = false,
    bool? mobileVerified,
    String? nomineeName,
    String? nomineeRelation,
    String? nomineeMobile,
  }) =>
      UserProfileData(
        id: id,
        fullName: fullName ?? this.fullName,
        mobile: mobile ?? this.mobile,
        email: email ?? this.email,
        address: address ?? this.address,
        locationLabel: locationLabel ?? this.locationLabel,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        displayId: displayId ?? this.displayId,
        mobileVerified: mobileVerified ?? this.mobileVerified,
        nomineeName: nomineeName ?? this.nomineeName,
        nomineeRelation: nomineeRelation ?? this.nomineeRelation,
        nomineeMobile: nomineeMobile ?? this.nomineeMobile,
      );
}

class SahayakProfileData {
  const SahayakProfileData({
    required this.id,
    required this.fullName,
    required this.mobile,
    required this.email,
    required this.shopName,
    required this.serviceAddress,
    required this.locationLabel,
    required this.about,
    required this.categoryIds,
    required this.upiId,
    required this.serviceRadiusKm,
    this.latitude,
    this.longitude,
    this.photoPath,
    this.displayId,
    this.mobileVerified = true,
  });

  final String id;
  final String fullName;
  final String mobile;
  final String email;
  final String shopName;
  final String serviceAddress;
  final String locationLabel;
  final String about;
  final List<String> categoryIds;
  final String upiId;
  final double serviceRadiusKm;
  final double? latitude;
  final double? longitude;
  final String? photoPath;
  final String? displayId;
  final bool mobileVerified;

  SahayakProfileData copyWith({
    String? fullName,
    String? mobile,
    String? email,
    String? shopName,
    String? serviceAddress,
    String? locationLabel,
    String? about,
    List<String>? categoryIds,
    String? upiId,
    double? serviceRadiusKm,
    double? latitude,
    double? longitude,
    String? photoPath,
    String? displayId,
    bool clearPhoto = false,
    bool? mobileVerified,
  }) =>
      SahayakProfileData(
        id: id,
        fullName: fullName ?? this.fullName,
        mobile: mobile ?? this.mobile,
        email: email ?? this.email,
        shopName: shopName ?? this.shopName,
        serviceAddress: serviceAddress ?? this.serviceAddress,
        locationLabel: locationLabel ?? this.locationLabel,
        about: about ?? this.about,
        categoryIds: categoryIds ?? this.categoryIds,
        upiId: upiId ?? this.upiId,
        serviceRadiusKm: serviceRadiusKm ?? this.serviceRadiusKm,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        displayId: displayId ?? this.displayId,
        mobileVerified: mobileVerified ?? this.mobileVerified,
      );
}

// ------------------------------------------- Working Hours & Scheduling

class WorkingHoursDay {
  const WorkingHoursDay({
    required this.weekday, // 1 = Mon .. 7 = Sun
    required this.isWorking,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    this.breakStartHour,
    this.breakStartMinute,
    this.breakEndHour,
    this.breakEndMinute,
    this.slotDurationMinutes = 60,
    this.bufferMinutes = 15,
  });

  final int weekday;
  final bool isWorking;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final int? breakStartHour;
  final int? breakStartMinute;
  final int? breakEndHour;
  final int? breakEndMinute;
  final int slotDurationMinutes;
  final int bufferMinutes;

  bool get hasBreak =>
      breakStartHour != null &&
      breakStartMinute != null &&
      breakEndHour != null &&
      breakEndMinute != null;

  WorkingHoursDay copyWith({
    bool? isWorking,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    int? breakStartHour,
    int? breakStartMinute,
    int? breakEndHour,
    int? breakEndMinute,
    bool clearBreak = false,
    int? slotDurationMinutes,
    int? bufferMinutes,
  }) =>
      WorkingHoursDay(
        weekday: weekday,
        isWorking: isWorking ?? this.isWorking,
        startHour: startHour ?? this.startHour,
        startMinute: startMinute ?? this.startMinute,
        endHour: endHour ?? this.endHour,
        endMinute: endMinute ?? this.endMinute,
        breakStartHour:
            clearBreak ? null : (breakStartHour ?? this.breakStartHour),
        breakStartMinute:
            clearBreak ? null : (breakStartMinute ?? this.breakStartMinute),
        breakEndHour: clearBreak ? null : (breakEndHour ?? this.breakEndHour),
        breakEndMinute:
            clearBreak ? null : (breakEndMinute ?? this.breakEndMinute),
        slotDurationMinutes: slotDurationMinutes ?? this.slotDurationMinutes,
        bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      );
}

class BlockedSlot {
  const BlockedSlot({
    required this.id,
    required this.date,
    this.startHour,
    this.startMinute,
    this.endHour,
    this.endMinute,
    this.reason = '',
  });

  final String id;
  final DateTime date;
  final int? startHour;
  final int? startMinute;
  final int? endHour;
  final int? endMinute;
  final String reason;

  bool get isFullDay => startHour == null || endHour == null;
}

class TimeSlotOption {
  const TimeSlotOption({
    required this.dateTime,
    required this.available,
    this.reason,
  });

  final DateTime dateTime;
  final bool available;
  final String? reason;
}

// -------------------------------------------------- Live Location & Support

class LiveLocationSnapshot {
  const LiveLocationSnapshot({
    required this.lat,
    required this.lng,
    required this.updatedAt,
    required this.statusLabel,
    this.etaMinutes,
  });

  final double lat;
  final double lng;
  final DateTime updatedAt;
  final String statusLabel;
  final int? etaMinutes;
}

enum SupportTicketStatus { open, inProgress, resolved, closed }

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.reference,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String reference;
  final String category;
  final String subject;
  final String description;
  final SupportTicketStatus status;
  final DateTime createdAt;
}
