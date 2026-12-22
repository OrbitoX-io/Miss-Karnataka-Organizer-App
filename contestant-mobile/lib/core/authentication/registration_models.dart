import 'package:flutter/foundation.dart';

enum EmailOtpPurpose { registration }

enum PhoneVerificationStepState {
  idle,
  sending,
  otpSent,
  verified,
  deferred,
}

@immutable
class AuthStatusSnapshot {
  const AuthStatusSnapshot({
    required this.id,
    this.displayName,
    this.email,
    required this.emailVerified,
    this.phoneNumber,
    required this.phoneVerified,
    required this.accountState,
    required this.providers,
    required this.requiresPhoneVerification,
    required this.onboardingComplete,
    bool? kycEligible,
    bool? emailVerificationRequired,
    bool? phoneVerificationRequired,
  })  : kycEligible = kycEligible ?? (emailVerified && phoneVerified),
        emailVerificationRequired =
            emailVerificationRequired ?? !emailVerified,
        phoneVerificationRequired =
            phoneVerificationRequired ?? !phoneVerified;

  final String id;
  final String? displayName;
  final String? email;
  final bool emailVerified;
  final String? phoneNumber;
  final bool phoneVerified;
  final String accountState;
  final List<String> providers;
  final bool requiresPhoneVerification;
  final bool onboardingComplete;
  final bool kycEligible;
  final bool emailVerificationRequired;
  final bool phoneVerificationRequired;

  bool get hasPasswordProvider => providers.contains('password');
  bool get hasGoogleProvider => providers.contains('google.com');
  bool get hasAppleProvider => providers.contains('apple.com');
  bool get hasPhoneProvider => providers.contains('phone');

  factory AuthStatusSnapshot.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'];
    final providers = rawProviders is List
        ? rawProviders.map((e) => e.toString()).toList()
        : const <String>[];
    final emailVerified = json['emailVerified'] == true;
    final phoneVerified = json['phoneVerified'] == true;
    return AuthStatusSnapshot(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString(),
      email: json['email']?.toString(),
      emailVerified: emailVerified,
      phoneNumber: json['phoneNumber']?.toString(),
      phoneVerified: phoneVerified,
      accountState: json['accountState']?.toString() ?? 'ACTIVE',
      providers: providers,
      requiresPhoneVerification: json['requiresPhoneVerification'] == true,
      onboardingComplete: json['onboardingComplete'] != false,
      kycEligible: json['kycEligible'] is bool
          ? json['kycEligible'] as bool
          : (emailVerified && phoneVerified),
      emailVerificationRequired: json['emailVerificationRequired'] is bool
          ? json['emailVerificationRequired'] as bool
          : !emailVerified,
      phoneVerificationRequired: json['phoneVerificationRequired'] is bool
          ? json['phoneVerificationRequired'] as bool
          : !phoneVerified,
    );
  }
}

@immutable
class EmailOtpChallenge {
  const EmailOtpChallenge({
    required this.challengeId,
    required this.email,
    required this.purpose,
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
  });

  final String challengeId;
  final String email;
  final String purpose;
  final int expiresInSeconds;
  final int resendAfterSeconds;

  factory EmailOtpChallenge.fromJson(Map<String, dynamic> json) {
    return EmailOtpChallenge(
      challengeId: json['challengeId']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      purpose: json['purpose']?.toString() ?? 'REGISTRATION',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 600,
      resendAfterSeconds: (json['resendAfterSeconds'] as num?)?.toInt() ?? 60,
    );
  }
}

@immutable
class EmailOtpVerificationResult {
  const EmailOtpVerificationResult({
    required this.verified,
    required this.email,
    required this.purpose,
    required this.emailVerificationProof,
    required this.expiresInSeconds,
  });

  final bool verified;
  final String email;
  final String purpose;
  final String emailVerificationProof;
  final int expiresInSeconds;

  factory EmailOtpVerificationResult.fromJson(Map<String, dynamic> json) {
    return EmailOtpVerificationResult(
      verified: json['verified'] == true,
      email: json['email']?.toString() ?? '',
      purpose: json['purpose']?.toString() ?? 'REGISTRATION',
      emailVerificationProof: json['emailVerificationProof']?.toString() ?? '',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 900,
    );
  }
}

@immutable
class CompletedRegistrationUser {
  const CompletedRegistrationUser({
    required this.id,
    this.displayName,
    this.email,
    required this.emailVerified,
    this.phoneNumber,
    required this.phoneVerified,
    required this.accountState,
  });

  final String id;
  final String? displayName;
  final String? email;
  final bool emailVerified;
  final String? phoneNumber;
  final bool phoneVerified;
  final String accountState;

  factory CompletedRegistrationUser.fromJson(Map<String, dynamic> json) {
    return CompletedRegistrationUser(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString(),
      email: json['email']?.toString(),
      emailVerified: json['emailVerified'] == true,
      phoneNumber: json['phoneNumber']?.toString(),
      phoneVerified: json['phoneVerified'] == true,
      accountState: json['accountState']?.toString() ?? 'ACTIVE',
    );
  }
}

@immutable
class CompletedRegistrationResult {
  const CompletedRegistrationResult({
    required this.customToken,
    required this.user,
  });

  final String customToken;
  final CompletedRegistrationUser user;

  factory CompletedRegistrationResult.fromJson(Map<String, dynamic> json) {
    return CompletedRegistrationResult(
      customToken: json['customToken']?.toString() ?? '',
      user: CompletedRegistrationUser.fromJson(
        (json['user'] as Map<String, dynamic>? ?? const {}),
      ),
    );
  }
}

/// Evaluates the application password policy (minimum 8 characters, no arbitrary
/// symbol/uppercase requirements; provides strength guidance for UX).
@immutable
class PasswordPolicyResult {
  const PasswordPolicyResult({
    required this.hasMinLength,
    required this.hasLetterAndDigit,
    required this.hasMixedCaseOrSymbol,
    required this.isLong,
  });

  final bool hasMinLength;
  final bool hasLetterAndDigit;
  final bool hasMixedCaseOrSymbol;
  final bool isLong;

  bool get meetsPolicy => hasMinLength;

  int get strengthScore {
    if (!hasMinLength) return 0;
    var score = 1;
    if (hasLetterAndDigit) score++;
    if (hasMixedCaseOrSymbol) score++;
    if (isLong) score++;
    return score;
  }

  String get strengthLabel => switch (strengthScore) {
        0 => 'Too short',
        1 => 'Fair',
        2 => 'Good',
        3 => 'Strong',
        _ => 'Very strong',
      };

  static PasswordPolicyResult evaluate(String password) {
    final hasMin = password.length >= 8;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasLower = RegExp(r'[a-z]').hasMatch(password);
    final hasSymbol = RegExp(r'[^A-Za-z0-9]').hasMatch(password);
    return PasswordPolicyResult(
      hasMinLength: hasMin,
      hasLetterAndDigit: hasLetter && hasDigit,
      hasMixedCaseOrSymbol: (hasUpper && hasLower) || hasSymbol,
      isLong: password.length >= 12,
    );
  }
}
