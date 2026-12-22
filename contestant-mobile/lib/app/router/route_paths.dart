class RoutePaths {
  const RoutePaths._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String register = '/auth/register';
  static const String registerVerify = '/auth/register/verify';
  static const String registerPassword = '/auth/register/password';
  static const String socialOnboarding = '/auth/complete-profile';
  static const String biometricLock = '/biometric-lock';
  static const String issues = '/issues';

  // Primary 5 tabs
  static const String home = '/home';
  static const String seasonHub = '/home/season';
  static const String journey = '/journey';
  static const String events = '/events';
  static const String videos = '/videos';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String governmentIdProfile = '/profile/government-id';
  static const String kycStatus = '/profile/kyc-status';
  static const String kycView = '/profile/kyc-view';
  static const String personalDetails = '/profile/personal-details';
  static const String securitySettings = '/profile/security';
  static const String paymentHistory = '/profile/payment-history';
  static const String appSettings = '/profile/settings';

  // Nested contestant routes
  static const String eligibility = '/journey/eligibility';
  static const String registration = '/journey/registration';
  static const String portfolio = '/journey/portfolio';
  static const String documents = '/journey/documents';
  static const String payment = '/journey/payment';

  static const String eventDetail = '/events/detail/:scheduleId';
  static const String eventTicket = '/events/ticket/:scheduleId';
  static const String live = '/events/live';

  static String eventDetailPath(String scheduleId) =>
      '/events/detail/$scheduleId';

  static String eventTicketPath(String scheduleId) =>
      '/events/ticket/$scheduleId';
}
