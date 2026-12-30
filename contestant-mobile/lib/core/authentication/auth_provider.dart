import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../storage/secure_storage_service.dart';
import 'auth_service.dart';
import 'auth_session.dart';
import 'biometric_service.dart';
import 'registration_models.dart';

/// Central Riverpod controller managing contestant session restoration,
/// Firebase ID token synchronization, biometric lock, logout, and expiry.
class AuthNotifier extends StateNotifier<AuthSession> {
  AuthNotifier({
    required AuthGateway gateway,
    required SecureStorageService storage,
    required BiometricService biometrics,
  })  : _gateway = gateway,
        _storage = storage,
        _biometrics = biometrics,
        super(const AuthSession.unknown()) {
    _tokenSub = _gateway.idTokenChanges().listen((token) {
      if (token != null &&
          token.isNotEmpty &&
          state.status == AuthStatus.authenticated) {
        state = state.copyWith(bearerToken: token);
      }
    });
  }

  final AuthGateway _gateway;
  final SecureStorageService _storage;
  final BiometricService _biometrics;
  StreamSubscription<String?>? _tokenSub;

  Future<void> restoreSession() async {
    final token = await _gateway.getCurrentToken(forceRefresh: false);
    if (token == null || token.isEmpty) {
      state = const AuthSession.unauthenticated();
      return;
    }

    final displayName = await _storage.readDisplayName();
    final phone = await _storage.readPhoneNumber();
    final email = await _storage.readEmail();
    final provider = (await _storage.readAuthProvider()) ?? 'FIREBASE';
    final bioEnabled = await _storage.isBiometricEnabled();

    if (bioEnabled && await _biometrics.isSupported()) {
      state = AuthSession(
        status: AuthStatus.lockedBiometric,
        bearerToken: token,
        provider: provider,
        displayName: displayName,
        phoneNumber: phone,
        email: email,
      );
      return;
    }

    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: token,
      provider: provider,
      displayName: displayName,
      phoneNumber: phone,
      email: email,
    );
  }

  Future<bool> unlockWithBiometrics() async {
    final ok = await _biometrics.authenticate();
    if (ok && state.bearerToken != null) {
      state = state.copyWith(
        status: AuthStatus.authenticated,
        errorMessage: null,
      );
      return true;
    }
    return false;
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
    bool createAccount = false,
    String? displayName,
  }) async {
    final result = await _gateway.signInWithEmailPassword(
      email: email,
      password: password,
      createAccount: createAccount,
      displayName: displayName,
    );
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
      displayName: result.displayName,
      phoneNumber: result.phoneNumber,
      email: result.email,
    );
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _gateway.sendPasswordResetEmail(email);
  }

  Future<PhoneOtpChallenge> sendPhoneOtp({
    required String phoneNumber,
    int? resendToken,
  }) async {
    final challenge = await _gateway.sendPhoneOtp(
      phoneNumber: phoneNumber,
      forceResendingToken: resendToken,
    );
    final auto = challenge.autoVerifiedResult;
    if (auto != null) {
      state = AuthSession(
        status: AuthStatus.authenticated,
        bearerToken: auto.token,
        provider: auto.provider,
        displayName: auto.displayName,
        phoneNumber: auto.phoneNumber,
        email: auto.email,
      );
    }
    return challenge;
  }

  Future<void> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final result = await _gateway.verifyPhoneOtp(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
      displayName: result.displayName,
      phoneNumber: result.phoneNumber,
      email: result.email,
    );
  }

  Future<void> signInWithGoogle() async {
    final result = await _gateway.signInWithGoogle();
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
      displayName: result.displayName,
      phoneNumber: result.phoneNumber,
      email: result.email,
    );
  }

  Future<void> signInWithApple() async {
    final result = await _gateway.signInWithApple();
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
      displayName: result.displayName,
      phoneNumber: result.phoneNumber,
      email: result.email,
      emailVerified: result.emailVerified,
    );
  }

  Future<PhoneOtpChallenge> requestPhoneOtpForLinking({
    required String phoneNumber,
    int? resendToken,
  }) {
    return _gateway.requestPhoneOtpForLinking(
      phoneNumber: phoneNumber,
      forceResendingToken: resendToken,
    );
  }

  Future<AuthResult> linkVerifiedPhone({
    required String verificationId,
    required String smsCode,
  }) async {
    final cred = _gateway.buildPhoneCredential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final result = await _gateway.linkPhoneCredential(cred);
    state = state.copyWith(
      bearerToken: result.token,
      phoneNumber: result.phoneNumber,
      phoneVerified: result.phoneNumber != null && result.phoneNumber!.isNotEmpty,
    );
    return result;
  }

  Future<AuthResult> updateVerifiedPhone({
    required String verificationId,
    required String smsCode,
  }) async {
    final cred = _gateway.buildPhoneCredential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final result = await _gateway.updatePhoneWithCredential(cred);
    state = state.copyWith(
      bearerToken: result.token,
      phoneNumber: result.phoneNumber,
      phoneVerified: result.phoneNumber != null && result.phoneNumber!.isNotEmpty,
    );
    return result;
  }

  Future<AuthResult> linkPhoneCredentialDirect(dynamic credential) async {
    final result = await _gateway.linkPhoneCredential(credential);
    state = state.copyWith(
      bearerToken: result.token,
      phoneNumber: result.phoneNumber,
      phoneVerified: result.phoneNumber != null && result.phoneNumber!.isNotEmpty,
    );
    return result;
  }

  Future<AuthResult> updatePhoneCredentialDirect(dynamic credential) async {
    final result = await _gateway.updatePhoneWithCredential(credential);
    state = state.copyWith(
      bearerToken: result.token,
      phoneNumber: result.phoneNumber,
      phoneVerified: result.phoneNumber != null && result.phoneNumber!.isNotEmpty,
    );
    return result;
  }

  void applyAuthStatus(AuthStatusSnapshot snapshot) {
    state = state.copyWith(
      userId: snapshot.id,
      displayName: snapshot.displayName ?? state.displayName,
      email: snapshot.email ?? state.email,
      emailVerified: snapshot.emailVerified,
      phoneNumber: snapshot.phoneNumber ?? state.phoneNumber,
      phoneVerified: snapshot.phoneVerified,
      providers: snapshot.providers,
      onboardingComplete: snapshot.onboardingComplete,
      requiresPhoneVerification: snapshot.requiresPhoneVerification,
    );
  }

  Future<void> signInWithCustomToken(String customToken) async {
    final result = await _gateway.signInWithCustomToken(customToken);
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
      displayName: result.displayName,
      phoneNumber: result.phoneNumber,
      email: result.email,
    );
  }

  Future<void> signInWithBearerToken(String token) async {
    final result = await _gateway.signInWithBearerToken(token);
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
    );
  }

  Future<PhoneOtpChallenge> sendMfaSignInOtp({
    required MfaChallengeSession session,
    int factorIndex = 0,
    int? resendToken,
  }) {
    return _gateway.sendMfaSignInOtp(
      session: session,
      factorIndex: factorIndex,
      forceResendingToken: resendToken,
    );
  }

  Future<void> completeMfaSignIn({
    required MfaChallengeSession session,
    required String verificationId,
    required String smsCode,
    dynamic autoVerifiedCredential,
  }) async {
    final result = await _gateway.completeMfaSignIn(
      session: session,
      verificationId: verificationId,
      smsCode: smsCode,
      autoVerifiedCredential: autoVerifiedCredential,
    );
    state = AuthSession(
      status: AuthStatus.authenticated,
      bearerToken: result.token,
      provider: result.provider,
      displayName: result.displayName,
      phoneNumber: result.phoneNumber,
      email: result.email,
      emailVerified: result.emailVerified,
    );
  }

  Future<List<MfaFactorHint>> getEnrolledMfaFactors() {
    return _gateway.getEnrolledMfaFactors();
  }

  Future<PhoneOtpChallenge> sendMfaEnrollmentOtp({
    required String phoneNumber,
    int? resendToken,
  }) {
    return _gateway.sendMfaEnrollmentOtp(
      phoneNumber: phoneNumber,
      forceResendingToken: resendToken,
    );
  }

  Future<void> enrollSmsMfa({
    required String verificationId,
    required String smsCode,
    dynamic autoVerifiedCredential,
    String? displayName,
  }) {
    return _gateway.enrollSmsMfa(
      verificationId: verificationId,
      smsCode: smsCode,
      autoVerifiedCredential: autoVerifiedCredential,
      displayName: displayName,
    );
  }

  Future<void> unenrollMfaFactor(String factorUid) {
    return _gateway.unenrollMfaFactor(factorUid);
  }

  void updateProfileSnapshot({String? userId, String? displayName}) {
    state = state.copyWith(
      userId: userId ?? state.userId,
      displayName: displayName ?? state.displayName,
    );
  }

  Future<void> handleSessionExpired() async {
    await _gateway.signOut();
    state = const AuthSession.expired(
      message: 'Your session has expired. Please sign in again to continue.',
    );
  }

  Future<void> logout() async {
    await _gateway.signOut();
    state = const AuthSession.unauthenticated();
  }

  @override
  void dispose() {
    _tokenSub?.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthSession>((ref) {
  return AuthNotifier(
    gateway: ref.watch(authGatewayProvider),
    storage: ref.watch(secureStorageProvider),
    biometrics: ref.watch(biometricServiceProvider),
  );
});

final wiredApiClientProvider = Provider<ApiClient>((ref) {
  return ref.watch(apiClientProvider);
});
