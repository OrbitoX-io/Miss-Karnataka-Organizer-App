import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import 'registration_models.dart';

abstract class RegistrationRepository {
  Future<EmailOtpChallenge> requestEmailOtp({
    required String email,
    String purpose = 'REGISTRATION',
  });

  Future<EmailOtpVerificationResult> verifyEmailOtp({
    required String email,
    required String challengeId,
    required String code,
    String purpose = 'REGISTRATION',
  });

  Future<CompletedRegistrationResult> completeEmailRegistration({
    required String fullName,
    required String email,
    required String emailVerificationProof,
    String? phoneNumber,
    required bool phoneDeferred,
    required String password,
    required bool acceptTerms,
    String policyVersion = 'v2027.1',
  });

  Future<AuthStatusSnapshot> getAuthStatus();

  Future<AuthStatusSnapshot> completeSocialOnboarding({
    String? displayName,
    String? email,
    required bool acceptTerms,
    String policyVersion = 'v2027.1',
  });

  Future<AuthStatusSnapshot> syncVerifiedPhone();

  Future<EmailOtpChallenge> requestMyEmailOtp({required String email});

  Future<AuthStatusSnapshot> verifyMyEmailOtp({
    required String email,
    required String challengeId,
    required String code,
  });
}

class ApiRegistrationRepository implements RegistrationRepository {
  ApiRegistrationRepository(this._client);

  final ApiClient _client;

  @override
  Future<EmailOtpChallenge> requestEmailOtp({
    required String email,
    String purpose = 'REGISTRATION',
  }) {
    return _client.post(
      '/auth/email-otp/request',
      requiresAuth: false,
      data: {
        'email': email.trim().toLowerCase(),
        'purpose': purpose,
      },
      parser: (json) =>
          EmailOtpChallenge.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<EmailOtpVerificationResult> verifyEmailOtp({
    required String email,
    required String challengeId,
    required String code,
    String purpose = 'REGISTRATION',
  }) {
    return _client.post(
      '/auth/email-otp/verify',
      requiresAuth: false,
      data: {
        'email': email.trim().toLowerCase(),
        'challengeId': challengeId,
        'code': code.trim(),
        'purpose': purpose,
      },
      parser: (json) =>
          EmailOtpVerificationResult.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<CompletedRegistrationResult> completeEmailRegistration({
    required String fullName,
    required String email,
    required String emailVerificationProof,
    String? phoneNumber,
    required bool phoneDeferred,
    required String password,
    required bool acceptTerms,
    String policyVersion = 'v2027.1',
  }) {
    return _client.post(
      '/auth/register/complete',
      requiresAuth: false,
      data: {
        'fullName': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'emailVerificationProof': emailVerificationProof,
        if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          'phoneNumber': phoneNumber.trim(),
        'phoneDeferred': phoneDeferred,
        'password': password,
        'acceptTerms': acceptTerms,
        'policyVersion': policyVersion,
      },
      parser: (json) =>
          CompletedRegistrationResult.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<AuthStatusSnapshot> getAuthStatus() {
    return _client.get(
      '/me/auth-status',
      parser: (json) =>
          AuthStatusSnapshot.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<AuthStatusSnapshot> completeSocialOnboarding({
    String? displayName,
    String? email,
    required bool acceptTerms,
    String policyVersion = 'v2027.1',
  }) {
    return _client.post(
      '/me/onboarding/social-complete',
      data: {
        if (displayName != null && displayName.trim().isNotEmpty)
          'displayName': displayName.trim(),
        if (email != null && email.trim().isNotEmpty)
          'email': email.trim().toLowerCase(),
        'acceptTerms': acceptTerms,
        'policyVersion': policyVersion,
      },
      parser: (json) =>
          AuthStatusSnapshot.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<AuthStatusSnapshot> syncVerifiedPhone() {
    return _client.post(
      '/me/phone/sync',
      parser: (json) =>
          AuthStatusSnapshot.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<EmailOtpChallenge> requestMyEmailOtp({required String email}) {
    return _client.post(
      '/me/email-otp/request',
      data: {
        'email': email.trim().toLowerCase(),
        'purpose': 'EMAIL_VERIFICATION',
      },
      parser: (json) =>
          EmailOtpChallenge.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<AuthStatusSnapshot> verifyMyEmailOtp({
    required String email,
    required String challengeId,
    required String code,
  }) {
    return _client.post(
      '/me/email-otp/verify',
      data: {
        'email': email.trim().toLowerCase(),
        'challengeId': challengeId,
        'code': code.trim(),
        'purpose': 'EMAIL_VERIFICATION',
      },
      parser: (json) =>
          AuthStatusSnapshot.fromJson(json as Map<String, dynamic>),
    );
  }
}

final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return ApiRegistrationRepository(ref.watch(apiClientProvider));
});
