import 'package:flutter/foundation.dart';

enum AuthStatus {
  unknown,
  unauthenticated,
  lockedBiometric,
  authenticated,
  expired,
}

@immutable
class AuthSession {
  const AuthSession({
    required this.status,
    this.bearerToken,
    this.provider = 'FIREBASE',
    this.displayName,
    this.phoneNumber,
    this.email,
    this.userId,
    this.emailVerified = false,
    this.phoneVerified = false,
    this.providers = const [],
    this.onboardingComplete = true,
    this.requiresPhoneVerification = false,
    this.errorMessage,
  });

  const AuthSession.unknown() : this(status: AuthStatus.unknown);

  const AuthSession.unauthenticated({String? message})
      : this(status: AuthStatus.unauthenticated, errorMessage: message);

  const AuthSession.expired({String? message})
      : this(status: AuthStatus.expired, errorMessage: message);

  final AuthStatus status;
  final String? bearerToken;
  final String provider;
  final String? displayName;
  final String? phoneNumber;
  final String? email;
  final String? userId;
  final bool emailVerified;
  final bool phoneVerified;
  final List<String> providers;
  final bool onboardingComplete;
  final bool requiresPhoneVerification;
  final String? errorMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  /// Phone verification is optional during registration for all methods.
  /// KYC eligibility requires BOTH emailVerified && phoneVerified.
  bool get kycEligible => emailVerified && phoneVerified;

  bool get needsOnboarding => false;

  AuthSession copyWith({
    AuthStatus? status,
    String? bearerToken,
    String? provider,
    String? displayName,
    String? phoneNumber,
    String? email,
    String? userId,
    bool? emailVerified,
    bool? phoneVerified,
    List<String>? providers,
    bool? onboardingComplete,
    bool? requiresPhoneVerification,
    String? errorMessage,
  }) {
    return AuthSession(
      status: status ?? this.status,
      bearerToken: bearerToken ?? this.bearerToken,
      provider: provider ?? this.provider,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      userId: userId ?? this.userId,
      emailVerified: emailVerified ?? this.emailVerified,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      providers: providers ?? this.providers,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      requiresPhoneVerification:
          requiresPhoneVerification ?? this.requiresPhoneVerification,
      errorMessage: errorMessage,
    );
  }
}
