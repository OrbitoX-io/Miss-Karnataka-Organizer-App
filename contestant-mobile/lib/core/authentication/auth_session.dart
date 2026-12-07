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
  final String? errorMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthSession copyWith({
    AuthStatus? status,
    String? bearerToken,
    String? provider,
    String? displayName,
    String? phoneNumber,
    String? email,
    String? userId,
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
      errorMessage: errorMessage,
    );
  }
}
