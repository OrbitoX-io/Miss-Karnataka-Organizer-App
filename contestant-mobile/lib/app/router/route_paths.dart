class RoutePaths {
  const RoutePaths._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String biometricLock = '/biometric-lock';

  // Primary 5 tabs
  static const String home = '/home';
  static const String journey = '/journey';
  static const String events = '/events';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String governmentIdProfile = '/profile/government-id';

  // Nested contestant routes
  static const String eligibility = '/journey/eligibility';
  static const String registration = '/journey/registration';
  static const String portfolio = '/journey/portfolio';
  static const String documents = '/journey/documents';
  static const String payment = '/journey/payment';

  static const String eventDetail = '/events/detail/:scheduleId';
  static const String live = '/events/live';

  static String eventDetailPath(String scheduleId) =>
      '/events/detail/$scheduleId';
}
