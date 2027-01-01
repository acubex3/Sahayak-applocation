/// Centralized REST API endpoints for the Spring Boot backend.
class ApiEndpoints {
  ApiEndpoints._();

  // Authentication
  static const String login = '/auth/login';
  static const String registerCustomer = '/auth/customer/register';
  static const String registerSahayak = '/auth/sahayak/register';
  static const String refreshToken = '/auth/refresh';
  static const String googleSignIn = '/auth/google';
  static const String sendOtp = '/auth/otp/send';
  static const String verifyOtp = '/auth/otp/verify';
  static const String checkMobile = '/auth/register/check-mobile';
  static const String resetPassword = '/auth/password/reset';

  // Profile
  static const String profile = '/profile';
  static const String profilePhoto = '/profile/photo';
  static const String profileComplete = '/profile/complete';
  static const String profileDocuments = '/profile/documents';
  static const String mobileChangeOtp = '/profile/mobile-change/otp';
  static const String mobileChangeVerify = '/profile/mobile-change/verify';
  static const String accountDeletion = '/account/deletion-request';
  static const String changePassword = '/account/change-password';
  static const String accountExport = '/account/export';
  static const String accountNominee = '/account/nominee';
  static const String privacyRequests = '/account/privacy-requests';

  // Categories & Search
  static const String categories = '/categories';
  static const String searchSuggestions = '/search/suggestions';
  static const String sahayaks = '/sahayaks';
  static String sahayakDetails(String id) => '/sahayaks/$id';
  static String sahayakSlots(String id, String dateIso) =>
      '/sahayaks/$id/slots?date=$dateIso';
  static const String myListing = '/sahayaks/me/listing';
  static const String acceptMyListing = '/sahayaks/me/accept';
  static const String myRates = '/sahayaks/me/rates';
  static String acceptRate(String id) => '/sahayaks/me/rates/$id/accept';
  static String deleteRate(String id) => '/sahayaks/me/rates/$id';
  static String deleteRateProposal(String id) =>
      '/sahayaks/me/rate-proposals/$id';

  // Favourites
  static const String favourites = '/favourites';
  static String favouriteById(String sahayakId) => '/favourites/$sahayakId';

  // Bookings & Lifecycle
  static const String bookings = '/bookings';
  static String bookingById(String id) => '/bookings/$id';
  static String bookingAccept(String id) => '/bookings/$id/accept';
  static String bookingRating(String id) => '/bookings/$id/rating';
  static String bookingInvoice(String id) => '/bookings/$id/invoice';
  static String bookingOffers(String id) => '/bookings/$id/offers';
  static String bookingAcceptOffer(String id) => '/bookings/$id/offers/accept';
  static String bookingDecline(String id) => '/bookings/$id/decline';
  static String bookingCancel(String id) => '/bookings/$id/cancel';
  static String bookingCancellationDecision(String id) =>
      '/bookings/$id/cancellation/decision';
  static String bookingReschedule(String id) => '/bookings/$id/reschedule';
  static String bookingTravel(String id) => '/bookings/$id/travel';
  static String bookingArrive(String id) => '/bookings/$id/arrive';
  static String bookingStartOtp(String id) => '/bookings/$id/otp/start';
  static String bookingVerifyStartOtp(String id) =>
      '/bookings/$id/otp/start/verify';
  static String bookingCompletion(String id) => '/bookings/$id/completion';
  static String bookingCompletionOtp(String id) =>
      '/bookings/$id/otp/completion';
  static String bookingVerifyCompletionOtp(String id) =>
      '/bookings/$id/otp/completion/verify';
  static String bookingRegenerateOtp(String id) =>
      '/bookings/$id/otp/regenerate';
  static String bookingLocation(String id) => '/bookings/$id/location';

  // Working Hours & Availability
  static String sahayakAvailability(String sahayakId) =>
      '/availability/$sahayakId';
  static const String partnerAvailability = '/partner/availability';
  static const String partnerAvailabilityHours = '/partner/availability/hours';
  static const String partnerAccess = '/partner/access';
  static const String partnerLink = '/partner/link';
  static const String partnerBlocks = '/partner/availability/blocks';
  static String partnerBlockById(String id) =>
      '/partner/availability/blocks/$id';

  // Payments & Subscriptions
  static const String paymentOrders = '/payments/orders';
  static String paymentOrderCancel(String id) => '$paymentOrders/$id/cancel';
  static const String paymentVerify = '/payments/verify';
  static const String googlePlayPurchaseVerify = '/payments/google-play/verify';
  static const String paymentHistory = '/payments/history';
  static const String liveWorkSubscriptionPlans =
      '/payments/live-work-subscription-plans';
  static const String accessGrants = '/payments/access';
  static const String subscriptionPlans = '/subscriptions/plans';
  static const String currentSubscription = '/subscriptions/current';
  static const String subscriptionCheckout = '/subscriptions/checkout';
  static const String homeBanners = '/home-banners';
  static const String advertisements = '/advertisements';
  static const String contentPolicies = '/content-policies';

  // Notifications & Support
  static const String notifications = '/notifications';
  static String notificationRead(String id) => '/notifications/$id/read';
  static String notification(String id) => '/notifications/$id';
  static const String notificationsReadAll = '/notifications/read-all';
  static const String notificationDevices = '/notifications/devices';
  static const String supportFaqs = '/support/faqs';
  static const String supportTickets = '/support/tickets';

  // Raju AI
  static const String rajuChat = '/assistant/raju/chat';
}
