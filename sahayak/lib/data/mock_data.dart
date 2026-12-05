import 'package:flutter/material.dart';

import 'models.dart';

/// Dummy data used until the Spring Boot backend is connected.
/// Everything here is replaced by repository calls later.
class MockData {
  MockData._();

  static const List<ServiceCategory> categories = [
    ServiceCategory('ac-repair', 'AC Repair', Icons.ac_unit),
    ServiceCategory('appliances', 'Appliances', Icons.kitchen),
    ServiceCategory('babysitter', 'Babysitter', Icons.sentiment_satisfied_alt),
    ServiceCategory('carpenter', 'Carpenter', Icons.handyman),
    ServiceCategory('cleaner', 'Cleaner', Icons.cleaning_services),
    ServiceCategory('driver', 'Driver', Icons.directions_car),
    ServiceCategory('electrician', 'Electrician', Icons.electrical_services),
    ServiceCategory('gardener', 'Gardener', Icons.yard),
    ServiceCategory('mechanic', 'Mechanic', Icons.build),
    ServiceCategory('painter', 'Painter', Icons.format_paint),
    ServiceCategory('pest-control', 'Pest Control', Icons.pest_control),
    ServiceCategory('plumber', 'Plumber', Icons.plumbing),
    ServiceCategory('security', 'Security', Icons.security),
    ServiceCategory('tailor', 'Tailor', Icons.checkroom),
    ServiceCategory('tutor', 'Tuition Teacher', Icons.school),
  ];

  static const List<String> popularCategoryIds = [
    'electrician',
    'plumber',
    'carpenter',
    'tutor',
  ];

  static const List<Sahayak> sahayaks = [
    Sahayak(
      id: 'ramesh',
      name: 'Ramesh Kumar',
      title: 'Master Electrician',
      shortTitle: 'Electrician',
      categoryId: 'electrician',
      experienceYears: 8,
      rating: 4.9,
      reviewCount: 124,
      distanceKm: 0.45,
      visitFee: 199,
      availability: Availability.available,
      jobsDone: 142,
      etaMinutes: 6,
      about: 'Licensed residential electrician specializing in MCB trips, inverter wiring, ceiling fans, and emergency fault finding in Indiranagar.',
      skills: [
        'Wiring & MCB',
        'Inverter Setup',
        'Fan & Lights',
        'Appliance Fix',
      ],
      rates: [
        RateItem(
          'Inspection & Minor Fix',
          'Switch, socket, or fuse check',
          199,
        ),
        RateItem('Switchboard Repair', 'MCB replacement & load balancing', 399),
        RateItem('Inverter Installation', 'Complete home backup wiring', 699),
      ],
      reviews: [
        Review(
          'Priya N.',
          '2 days ago',
          5.0,
          'Arrived in 8 minutes and fixed our tripped MCB cleanly. Very polite and transparent pricing.',
        ),
      ],
    ),
    Sahayak(
      id: 'sunita',
      name: 'Sunita Devi',
      title: 'Home Care & Errands',
      shortTitle: 'Home Care & Errands',
      categoryId: 'cleaner',
      experienceYears: 6,
      rating: 4.8,
      reviewCount: 89,
      distanceKm: 0.7,
      visitFee: 249,
      availability: Availability.available,
      jobsDone: 98,
      etaMinutes: 9,
      about: 'Reliable home cleaning and errand support with a focus on punctuality, care and clear pricing.',
      skills: ['Deep Cleaning', 'Kitchen & Bath', 'Grocery Errands'],
      rates: [
        RateItem('Home Cleaning', 'Standard 2BHK cleaning', 249),
        RateItem('Deep Cleaning', 'Kitchen, bathrooms and floors', 899),
      ],
      reviews: [
        Review(
          'Kiran S.',
          '1 week ago',
          5.0,
          'Very thorough and on time. The kitchen looks brand new.',
        ),
      ],
    ),
    Sahayak(
      id: 'arjun',
      name: 'Arjun Kulkarni',
      title: 'Electrician',
      shortTitle: 'Electrician',
      categoryId: 'electrician',
      experienceYears: 5,
      rating: 4.7,
      reviewCount: 64,
      distanceKm: 1.8,
      visitFee: 179,
      availability: Availability.busy,
      busyUntil: '4 PM',
      jobsDone: 77,
      etaMinutes: 14,
      about: 'Electrician for switchboard repair, lighting and general household wiring across Indiranagar and nearby areas.',
      skills: ['Switchboard Repair', 'Lighting', 'Wiring'],
      rates: [
        RateItem(
          'Inspection & Minor Fix',
          'Switch, socket, or fuse check',
          179,
        ),
        RateItem('Switchboard Repair', 'MCB replacement & load balancing', 399),
      ],
      reviews: [
        Review(
          'Meera R.',
          '3 days ago',
          4.5,
          'Fixed the switchboard quickly. Clear about the cost up front.',
        ),
      ],
    ),
  ];

  static const String customerId = 'aarav';
  static const String partnerId = 'ramesh';
  static const String customerName = 'Aarav Mehta';
  static const String customerPhone = '+91 88765 43210';

  static const Map<String, String> _sahayakPhones = {
    'ramesh': '+91 98450 11223',
    'sunita': '+91 98860 22110',
    'arjun': '+91 97400 33445',
  };

  static List<StatusEvent> _history(
    DateTime start,
    List<BookingStatus> steps,
    Duration gap,
  ) {
    var t = start;
    final out = <StatusEvent>[];
    for (final st in steps) {
      out.add(StatusEvent(st, t));
      t = t.add(gap);
    }
    return out;
  }

  static Booking _booking({
    required String id,
    required int n,
    required DateTime now,
    required String sahayakId,
    required String service,
    required int amount,
    required BookingStatus status,
    required DateTime scheduledAt,
    String custId = 'aarav',
    String custName = 'Aarav Mehta',
    String custPhone = '+91 88765 43210',
    String requirements = 'Please check and fix the issue.',
    String address = '100ft Rd, Indiranagar, Bengaluru',
    bool urgent = false,
    int? eta,
    DateTime? startedAt,
    DateTime? completedAt,
    CompletionDetails? completion,
    List<BookingStatus> path = const [BookingStatus.pending],
  }) {
    final s = sahayaks.firstWhere((x) => x.id == sahayakId);
    final created = scheduledAt.subtract(const Duration(hours: 2));
    return Booking(
      id: id,
      reference: 'SHY-${now.year}-${n.toString().padLeft(4, '0')}',
      customerId: custId,
      customerName: custName,
      customerPhone: custPhone,
      sahayakId: s.id,
      sahayakName: s.name,
      sahayakTitle: s.shortTitle,
      sahayakPhone: _sahayakPhones[s.id] ?? '+91 90000 00000',
      categoryName: categories
          .firstWhere(
            (c) => c.id == s.categoryId,
            orElse: () => categories.first,
          )
          .name,
      service: service,
      requirements: requirements,
      address: address,
      scheduledAt: scheduledAt,
      baseAmount: amount,
      status: status,
      createdAt: created,
      urgent: urgent,
      etaMinutes: eta,
      acceptedAt: status == BookingStatus.pending
          ? null
          : created.add(const Duration(minutes: 10)),
      startedAt: startedAt,
      completedAt: completedAt,
      completion: completion,
      history: _history(created, path, const Duration(minutes: 10)),
    );
  }

  static Booking _done(
    String id,
    int n,
    DateTime now,
    String sahayakId,
    String service,
    int amount,
    int daysAgo, {
    String custId = 'c-x',
    String custName = 'Customer',
    String custPhone = '+91 90000 11111',
  }) {
    final when = now.subtract(Duration(days: daysAgo, hours: 3));
    return _booking(
      id: id,
      n: n,
      now: now,
      sahayakId: sahayakId,
      service: service,
      amount: amount,
      status: BookingStatus.completed,
      scheduledAt: when,
      custId: custId,
      custName: custName,
      custPhone: custPhone,
      startedAt: when,
      completedAt: when.add(const Duration(minutes: 50)),
      completion: CompletionDetails(
        workDescription: 'Completed $service.',
        serviceAmount: amount,
        submittedAt: when.add(const Duration(minutes: 45)),
      ),
      path: const [
        BookingStatus.pending,
        BookingStatus.accepted,
        BookingStatus.onTheWay,
        BookingStatus.arrived,
        BookingStatus.inProgress,
        BookingStatus.completionSubmitted,
        BookingStatus.completed,
      ],
    );
  }

  /// Dummy bookings shared by the customer (Aarav) and Sahayak (Ramesh) views.
  /// The real backend replaces this.
  static List<Booking> seedBookings(DateTime now) => [
    _booking(
      id: 'b1',
      n: 1,
      now: now,
      sahayakId: 'ramesh',
      service: 'Inspection & Minor Fix',
      amount: 199,
      status: BookingStatus.onTheWay,
      scheduledAt: now,
      eta: 6,
      requirements: 'Switch in the hall sparks sometimes.',
      path: const [
        BookingStatus.pending,
        BookingStatus.accepted,
        BookingStatus.onTheWay,
      ],
    ),
    _booking(
      id: 'b2',
      n: 2,
      now: now,
      sahayakId: 'sunita',
      service: 'Home Cleaning',
      amount: 249,
      status: BookingStatus.accepted,
      scheduledAt: DateTime(
        now.year,
        now.month,
        now.day,
        10,
      ).add(const Duration(days: 1)),
      requirements: '2BHK standard cleaning, please bring supplies.',
      path: const [BookingStatus.pending, BookingStatus.accepted],
    ),
    _done(
      'b3',
      3,
      now,
      'arjun',
      'Switchboard Repair',
      399,
      12,
      custId: 'aarav',
      custName: 'Aarav Mehta',
      custPhone: customerPhone,
    ),
    _done(
      'b4',
      4,
      now,
      'ramesh',
      'Switchboard Replacement',
      450,
      0,
      custId: 'aarav',
      custName: 'Aarav Mehta',
      custPhone: customerPhone,
    ),
    _booking(
      id: 'r1',
      n: 5,
      now: now,
      sahayakId: 'ramesh',
      service: 'MCB Tripping & Power Outage',
      amount: 299,
      status: BookingStatus.pending,
      scheduledAt: now,
      custId: 'c-meera',
      custName: 'Meera K.',
      custPhone: '+91 99001 22334',
      address: 'HAL 2nd Stage, Indiranagar',
      requirements: 'MCB keeps tripping and there is sparking near the meter.',
      urgent: true,
    ),
    _booking(
      id: 'r2',
      n: 6,
      now: now,
      sahayakId: 'ramesh',
      service: 'Ceiling Fan Regulator Fix',
      amount: 199,
      status: BookingStatus.pending,
      scheduledAt: now.add(const Duration(hours: 3)),
      custId: 'c-kiran',
      custName: 'Kiran S.',
      custPhone: '+91 98111 44556',
      address: 'CMH Road, Indiranagar',
      requirements: 'Fan regulator is stuck at one speed.',
    ),
    _booking(
      id: 'r3',
      n: 7,
      now: now,
      sahayakId: 'ramesh',
      service: 'Inverter Battery Checkup',
      amount: 199,
      status: BookingStatus.accepted,
      scheduledAt: now.add(const Duration(hours: 1)),
      custId: 'c-priya',
      custName: 'Priya N.',
      custPhone: '+91 99860 77889',
      address: '12th Main, Indiranagar',
      requirements: 'Battery backup has dropped to under 20 minutes.',
      path: const [BookingStatus.pending, BookingStatus.accepted],
    ),
    _done('h1', 8, now, 'ramesh', '2BHK Wiring Inspection', 600, 1),
    _done('h2', 9, now, 'ramesh', 'Light Fitting', 350, 2),
    _done('h3', 10, now, 'ramesh', 'Inverter Installation', 780, 3),
    _done('h4', 11, now, 'ramesh', 'Socket Repair', 250, 4),
    _done('h5', 12, now, 'ramesh', 'Switchboard Repair', 520, 5),
    _done('h6', 13, now, 'ramesh', 'Fan Installation', 400, 6),
  ];

  static const List<AppNotification> customerNotifications = [
    AppNotification(
      id: 'n1',
      title: 'Sahayak Has Arrived',
      body: 'Ramesh Kumar is at your door. Share Start OTP 4821 to begin the visit.',
      timeLabel: 'Just now',
      icon: Icons.bolt,
      kind: NotificationKind.booking,
      unread: true,
      highlight: true,
      bookingId: 'b1',
    ),
    AppNotification(
      id: 'n2',
      title: 'Booking Confirmed',
      body: 'Sunita Devi accepted your Home Cleaning visit for tomorrow, 10:00 AM.',
      timeLabel: '25 mins ago',
      icon: Icons.event_available,
      kind: NotificationKind.booking,
      unread: true,
      bookingId: 'b2',
    ),
    AppNotification(
      id: 'n3',
      title: 'Visit Completed',
      body: 'Switchboard Replacement with Ramesh Kumar is complete. Paid ₹450 directly via UPI.',
      timeLabel: 'Yesterday',
      icon: Icons.check_circle_outline,
      kind: NotificationKind.booking,
    ),
    AppNotification(
      id: 'n4',
      title: 'Safety & OTP Tip',
      body: 'Share your 4-digit Start OTP only after your verified Sahayak arrives at your doorstep.',
      timeLabel: '2 days ago',
      icon: Icons.shield_outlined,
      kind: NotificationKind.update,
    ),
  ];

  static const List<AppNotification> partnerNotifications = [
    AppNotification(
      id: 'pn1',
      title: 'Urgent Request Nearby',
      body: 'MCB Tripping & Sparking · 0.8 km away in Indiranagar · Est. ₹350 direct.',
      timeLabel: '2 mins ago',
      icon: Icons.bolt,
      kind: NotificationKind.jobAlert,
      unread: true,
      highlight: true,
    ),
    AppNotification(
      id: 'pn2',
      title: 'Commission Due: ₹385',
      body: 'Your 10% app fee for recent direct jobs is ₹385. Settle anytime via UPI.',
      timeLabel: '1 hr ago',
      icon: Icons.payments_outlined,
      kind: NotificationKind.commission,
      unread: true,
    ),
    AppNotification(
      id: 'pn3',
      title: '5-Star Review Received',
      body: 'Aarav Mehta rated your Switchboard Replacement 5.0 ★: "Quick and neat work."',
      timeLabel: 'Yesterday',
      icon: Icons.star,
      kind: NotificationKind.update,
    ),
    AppNotification(
      id: 'pn4',
      title: 'App Commission Settled',
      body: '₹250 platform commission paid via UPI. Thank you for partnering with Sahayak.',
      timeLabel: 'Yesterday',
      icon: Icons.check_circle_outline,
      kind: NotificationKind.commission,
    ),
  ];

  static const List<FaqItem> guestFaqs = [
    FaqItem(
      'Do I need an account to browse helpers?',
      'No. You can explore all categories and check nearby Sahayaks as a guest. You only sign in when confirming a booking.',
    ),
    FaqItem(
      'How are Sahayaks verified?',
      'Every Sahayak goes through identity and background checks before they can accept bookings.',
    ),
    FaqItem(
      'How does pricing work?',
      'Each Sahayak lists transparent visit rates up front. You pay the Sahayak directly after the visit.',
    ),
    FaqItem(
      'How fast can a Sahayak arrive?',
      'Nearby available Sahayaks can often reach you within 10 to 20 minutes.',
    ),
    FaqItem(
      'Can I register as a Sahayak?',
      'Yes. Create an account, choose "Sign Up as Partner" and add your professional details.',
    ),
  ];

  static const List<FaqItem> customerFaqs = [
    FaqItem(
      'How do I share my arrival OTP?',
      'When your Sahayak arrives, open the booking and read out the 4-digit Start OTP to begin the visit.',
    ),
    FaqItem(
      'Are visit fees refundable if canceled?',
      'Visit fees are not charged until the visit starts. Cancel any time before the Sahayak arrives.',
    ),
  ];

  static const List<FaqItem> partnerFaqs = [
    FaqItem(
      'How does app commission work?',
      'Sahayak charges a 10% app fee on direct customer payments. You can settle the total any time via UPI.',
    ),
    FaqItem(
      'How do I pause urgent requests?',
      'Turn off "Available for urgent requests" in Services & Rates, or go Offline from the dashboard.',
    ),
  ];

  static const List<FaqItem> homeFaqs = [
    FaqItem(
      'Is SAHAYAK free to use?',
      'Browsing and booking are free. You pay the Sahayak directly for the service after the work is done.',
    ),
    FaqItem(
      'What if my Sahayak declines?',
      'You are notified straight away and can pick another available Sahayak in a few taps.',
    ),
    FaqItem(
      'Is my OTP safe to share?',
      'Share your start and completion OTPs only with the verified Sahayak at your door.',
    ),
  ];
}
