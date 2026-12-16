/// Centralized route names and path builders to avoid hardcoded navigation strings.
class RouteNames {
  RouteNames._();

  // Auth & onboarding
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String onboardingReplay = '/onboarding?replay=1';
  static const String login = '/login';
  static const String authRequired = '/auth-required';
  static const String register = '/register';
  static const String completeProfile = '/complete-profile';
  static const String forgotPassword = '/forgot-password';

  // Partner signup flow
  static const String partnerSignupPersonal = '/partner-signup/personal';
  static const String partnerSignupProfessional =
      '/partner-signup/professional';
  static const String partnerSignupPassword = '/partner-signup/password';
  static const String partnerSignupDone = '/partner-signup/done';

  // Guest shell
  static const String guestHome = '/g/home';
  static const String guestSearch = '/g/search';
  static const String guestProfile = '/g/profile';

  // Customer shell
  static const String customerHome = '/home';
  static const String customerSearch = '/search';
  static const String customerBookings = '/bookings';
  static const String customerProfile = '/profile';
  static const String raju = '/raju';

  // Partner shell
  static const String partnerHome = '/p/home';
  static const String partnerJobs = '/p/jobs';
  static const String partnerEarnings = '/p/earnings';
  static const String partnerProfile = '/p/profile';

  // Feature routes
  static const String notifications = '/notifications';
  static const String partnerNotifications = '/partner/notifications';
  static const String security = '/security';
  static const String legal = '/legal';
  static const String support = '/support';
  static const String payments = '/payments';
  static const String favourites = '/favourites';
  static const String editProfile = '/edit-profile';
  static const String subscriptions = '/subscriptions';
  static const String partnerEditProfile = '/p/edit-profile';
  static const String partnerNominee = '/p/nominee';
  static const String partnerWorkingHours = '/p/working-hours';

  // Dynamic path builders
  static String searchCategory(String basePath, String categoryId) =>
      '$basePath/category/$categoryId';
  static String sahayakDetails(String id) => '/sahayak/$id';
  static String book(String sahayakId, {int? rateIndex}) => rateIndex == null
      ? '/book/$sahayakId'
      : '/book/$sahayakId?rate=$rateIndex';
  static String bookingDetail(String id) => '/booking/$id';
  static String bookingMap(String id) => '/booking/$id/map';
  static String partnerBooking(String id) => '/p/booking/$id';
  static String partnerBookingComplete(String id) => '/p/booking/$id/complete';
}
