// Kept as a thin re-export wrapper so any existing imports stay compatible
// while registration & email OTP share one canonical repository.
export 'registration_models.dart'
    show EmailOtpChallenge, EmailOtpVerificationResult;
export 'registration_repository.dart'
    show RegistrationRepository, registrationRepositoryProvider;
