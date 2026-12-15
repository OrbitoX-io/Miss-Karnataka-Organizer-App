import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/secure_storage_service.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class PhoneOtpChallenge {
  const PhoneOtpChallenge({
    required this.verificationId,
    this.resendToken,
    required this.phoneNumber,
    this.autoVerifiedResult,
  });

  final String verificationId;
  final int? resendToken;
  final String phoneNumber;
  final AuthResult? autoVerifiedResult;
}

class AuthResult {
  const AuthResult({
    required this.token,
    required this.provider,
    this.displayName,
    this.phoneNumber,
    this.email,
    this.emailVerified = false,
  });

  final String token;
  final String provider;
  final String? displayName;
  final String? phoneNumber;
  final String? email;
  final bool emailVerified;
}

/// Abstract authentication gateway supporting Firebase Phone OTP, Email/Password,
/// password reset, email verification, ID token stream, session restoration, and logout.
abstract class AuthGateway {
  bool get isFirebaseAvailable;
  Stream<String?> idTokenChanges();
  Future<String?> getCurrentToken({bool forceRefresh = false});
  Future<AuthResult> signInWithEmailPassword({
    required String email,
    required String password,
    bool createAccount = false,
    String? displayName,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> sendEmailVerification();
  Future<PhoneOtpChallenge> sendPhoneOtp({
    required String phoneNumber,
    int? forceResendingToken,
  });
  Future<AuthResult> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  });
  Future<AuthResult> signInWithBearerToken(String token);
  Future<void> signOut();
}

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway(this._storage);

  final SecureStorageService _storage;

  @override
  bool get isFirebaseAvailable => Firebase.apps.isNotEmpty;

  fb.FirebaseAuth? get _auth =>
      isFirebaseAvailable ? fb.FirebaseAuth.instance : null;

  @override
  Stream<String?> idTokenChanges() {
    final auth = _auth;
    if (auth == null) return const Stream<String?>.empty();
    return auth.idTokenChanges().asyncMap((user) async {
      if (user == null) return null;
      final token = await user.getIdToken();
      if (token != null && token.isNotEmpty) {
        await _storage.saveSession(
          token: token,
          provider: 'FIREBASE',
          displayName: user.displayName,
          phoneNumber: user.phoneNumber,
          email: user.email,
        );
      }
      return token;
    });
  }

  @override
  Future<String?> getCurrentToken({bool forceRefresh = false}) async {
    final user = _auth?.currentUser;
    if (user != null) {
      final idToken = await user.getIdToken(forceRefresh);
      if (idToken != null && idToken.isNotEmpty) {
        await _storage.saveSession(
          token: idToken,
          provider: 'FIREBASE',
          displayName: user.displayName,
          phoneNumber: user.phoneNumber,
          email: user.email,
        );
        return idToken;
      }
    }
    if (forceRefresh) {
      return null;
    }
    return _storage.readBearerToken();
  }

  @override
  Future<AuthResult> signInWithEmailPassword({
    required String email,
    required String password,
    bool createAccount = false,
    String? displayName,
  }) async {
    final auth = _requireAuth();
    try {
      final credential = createAccount
          ? await auth.createUserWithEmailAndPassword(
              email: email.trim(),
              password: password,
            )
          : await auth.signInWithEmailAndPassword(
              email: email.trim(),
              password: password,
            );

      if (createAccount &&
          displayName != null &&
          displayName.trim().isNotEmpty &&
          credential.user != null) {
        await credential.user!.updateDisplayName(displayName.trim());
      }

      if (createAccount &&
          credential.user != null &&
          !credential.user!.emailVerified) {
        await credential.user!.sendEmailVerification().catchError((_) {});
      }

      final user = auth.currentUser ?? credential.user;
      final token = await user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure('Failed to obtain Firebase ID token.');
      }

      await _storage.saveSession(
        token: token,
        provider: 'FIREBASE',
        displayName: user?.displayName ?? displayName,
        phoneNumber: user?.phoneNumber,
        email: user?.email ?? email.trim(),
      );

      return AuthResult(
        token: token,
        provider: 'FIREBASE',
        displayName: user?.displayName ?? displayName,
        phoneNumber: user?.phoneNumber,
        email: user?.email ?? email.trim(),
        emailVerified: user?.emailVerified ?? false,
      );
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final auth = _requireAuth();
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth?.currentUser;
    if (user == null) {
      throw const AuthFailure('Sign in first to verify your email address.');
    }
    try {
      await user.sendEmailVerification();
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<PhoneOtpChallenge> sendPhoneOtp({
    required String phoneNumber,
    int? forceResendingToken,
  }) async {
    final auth = _requireAuth();
    final completer = Completer<PhoneOtpChallenge>();

    await auth.verifyPhoneNumber(
      phoneNumber: phoneNumber.trim(),
      forceResendingToken: forceResendingToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        try {
          final cred = await auth.signInWithCredential(credential);
          final user = cred.user;
          final token = await user?.getIdToken(true);
          if (token != null && token.isNotEmpty && !completer.isCompleted) {
            await _storage.saveSession(
              token: token,
              provider: 'FIREBASE',
              displayName: user?.displayName,
              phoneNumber: user?.phoneNumber,
              email: user?.email,
            );
            completer.complete(
              PhoneOtpChallenge(
                verificationId: '',
                phoneNumber: phoneNumber.trim(),
                autoVerifiedResult: AuthResult(
                  token: token,
                  provider: 'FIREBASE',
                  displayName: user?.displayName,
                  phoneNumber: user?.phoneNumber,
                  email: user?.email,
                ),
              ),
            );
          }
        } on fb.FirebaseAuthException catch (e) {
          if (!completer.isCompleted) {
            completer.completeError(_mapFirebaseError(e));
          }
        }
      },
      verificationFailed: (exception) {
        if (!completer.isCompleted) {
          completer.completeError(_mapFirebaseError(exception));
        }
      },
      codeSent: (verificationId, resendToken) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpChallenge(
              verificationId: verificationId,
              resendToken: resendToken,
              phoneNumber: phoneNumber.trim(),
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpChallenge(
              verificationId: verificationId,
              phoneNumber: phoneNumber.trim(),
            ),
          );
        }
      },
    );

    return completer.future;
  }

  @override
  Future<AuthResult> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final auth = _requireAuth();
    try {
      final credential = fb.PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode.trim(),
      );
      final userCred = await auth.signInWithCredential(credential);
      final user = userCred.user;
      final token = await user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure(
            'Failed to retrieve Firebase ID token after OTP.');
      }

      await _storage.saveSession(
        token: token,
        provider: 'FIREBASE',
        displayName: user?.displayName,
        phoneNumber: user?.phoneNumber,
        email: user?.email,
      );

      return AuthResult(
        token: token,
        provider: 'FIREBASE',
        displayName: user?.displayName,
        phoneNumber: user?.phoneNumber,
        email: user?.email,
        emailVerified: user?.emailVerified ?? false,
      );
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<AuthResult> signInWithBearerToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      throw const AuthFailure('Bearer token must not be empty.');
    }
    await _storage.saveSession(
      token: trimmed,
      provider: 'FIREBASE_BEARER',
    );
    return AuthResult(token: trimmed, provider: 'FIREBASE_BEARER');
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth?.signOut();
    } catch (_) {}
    await _storage.clearSession();
  }

  fb.FirebaseAuth _requireAuth() {
    final auth = _auth;
    if (auth == null) {
      throw const AuthFailure(
        'Firebase Auth is not initialized in this build. Pass MK_FIREBASE_* Dart-defines or add GoogleService-Info.plist / google-services.json.',
        code: 'firebase-not-configured',
      );
    }
    return auth;
  }

  AuthFailure _mapFirebaseError(fb.FirebaseAuthException e) {
    final msg = switch (e.code) {
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Invalid email or password. Please check your credentials.',
      'email-already-in-use' =>
        'An account with this email already exists. Try signing in instead.',
      'weak-password' =>
        'Please choose a stronger password (at least 6 characters).',
      'invalid-email' => 'Please enter a valid email address.',
      'invalid-phone-number' =>
        'Please enter a valid phone number with country code (e.g., +91...).',
      'invalid-verification-code' =>
        'The OTP code entered is incorrect. Please check and retry.',
      'session-expired' =>
        'OTP session expired. Request a fresh verification code.',
      'too-many-requests' =>
        'Too many verification attempts. Please wait a few minutes and try again.',
      'user-disabled' =>
        'This account has been disabled. Contact Miss Karnataka support.',
      'network-request-failed' =>
        'Network error while contacting Firebase Authentication.',
      _ => e.message ?? 'Authentication could not be completed.',
    };
    return AuthFailure(msg, code: e.code);
  }
}

final authGatewayProvider = Provider<AuthGateway>((ref) {
  return FirebaseAuthGateway(ref.watch(secureStorageProvider));
});
