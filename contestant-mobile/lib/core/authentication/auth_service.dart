import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../storage/secure_storage_service.dart';

class MfaFactorHint {
  const MfaFactorHint({
    required this.uid,
    this.displayName,
    this.phoneNumber,
  });

  final String uid;
  final String? displayName;
  final String? phoneNumber;
}

abstract class MfaChallengeSession {
  List<MfaFactorHint> get hints;
}

class FirebaseMfaChallengeSession implements MfaChallengeSession {
  FirebaseMfaChallengeSession({
    required this.auth,
    required this.resolver,
  });

  final fb.FirebaseAuth auth;
  final fb.MultiFactorResolver resolver;

  @override
  List<MfaFactorHint> get hints => resolver.hints
      .map(
        (h) => MfaFactorHint(
          uid: h.uid,
          displayName: h.displayName,
          phoneNumber: h is fb.PhoneMultiFactorInfo ? h.phoneNumber : null,
        ),
      )
      .toList(growable: false);
}

class MfaRequiredException implements Exception {
  const MfaRequiredException(this.challenge);

  final MfaChallengeSession challenge;

  @override
  String toString() =>
      'Two-factor SMS verification is required to complete sign-in.';
}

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
    this.autoVerifiedCredential,
  });

  final String verificationId;
  final int? resendToken;
  final String phoneNumber;
  final AuthResult? autoVerifiedResult;
  final fb.PhoneAuthCredential? autoVerifiedCredential;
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
  /// Sends an SMS OTP specifically for linking / deferred verification or Path A
  /// optional verification WITHOUT calling signInWithCredential() (never creates
  /// a separate phone-only Firebase UID).
  Future<PhoneOtpChallenge> requestPhoneOtpForLinking({
    required String phoneNumber,
    int? forceResendingToken,
  });
  fb.PhoneAuthCredential buildPhoneCredential({
    required String verificationId,
    required String smsCode,
  });
  Future<AuthResult> linkPhoneCredential(fb.PhoneAuthCredential credential);
  Future<AuthResult> updatePhoneWithCredential(
    fb.PhoneAuthCredential credential,
  );
  Future<AuthResult> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  });
  Future<AuthResult> signInWithGoogle();
  Future<AuthResult> signInWithApple();
  Future<AuthResult> signInWithCustomToken(String customToken);
  Future<AuthResult> signInWithBearerToken(String token);
  Future<PhoneOtpChallenge> sendMfaSignInOtp({
    required MfaChallengeSession session,
    int factorIndex = 0,
    int? forceResendingToken,
  });
  Future<AuthResult> completeMfaSignIn({
    required MfaChallengeSession session,
    required String verificationId,
    required String smsCode,
    fb.PhoneAuthCredential? autoVerifiedCredential,
  });
  Future<List<MfaFactorHint>> getEnrolledMfaFactors();
  Future<PhoneOtpChallenge> sendMfaEnrollmentOtp({
    required String phoneNumber,
    int? forceResendingToken,
  });
  Future<void> enrollSmsMfa({
    required String verificationId,
    required String smsCode,
    fb.PhoneAuthCredential? autoVerifiedCredential,
    String? displayName,
  });
  Future<void> unenrollMfaFactor(String factorUid);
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
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw MfaRequiredException(
        FirebaseMfaChallengeSession(auth: auth, resolver: e.resolver),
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
  Future<PhoneOtpChallenge> requestPhoneOtpForLinking({
    required String phoneNumber,
    int? forceResendingToken,
  }) async {
    final auth = _requireAuth();
    final completer = Completer<PhoneOtpChallenge>();

    await auth.verifyPhoneNumber(
      phoneNumber: phoneNumber.trim(),
      forceResendingToken: forceResendingToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) {
        // IMPORTANT: Do NOT call signInWithCredential() here — retain in memory
        // so the caller links it to the canonical Firebase UID.
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpChallenge(
              verificationId: '',
              phoneNumber: phoneNumber.trim(),
              autoVerifiedCredential: credential,
            ),
          );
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
  fb.PhoneAuthCredential buildPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) {
    return fb.PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
  }

  @override
  Future<AuthResult> linkPhoneCredential(
    fb.PhoneAuthCredential credential,
  ) async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'Please sign in before linking your phone number.',
        code: 'no-current-user',
      );
    }
    try {
      final userCred = await user.linkWithCredential(credential);
      final updated = auth.currentUser ?? userCred.user ?? user;
      final token = await updated.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure(
          'Failed to refresh authentication token after linking phone.',
        );
      }
      await _storage.saveSession(
        token: token,
        provider: 'FIREBASE',
        displayName: updated.displayName,
        phoneNumber: updated.phoneNumber,
        email: updated.email,
      );
      return AuthResult(
        token: token,
        provider: 'FIREBASE',
        displayName: updated.displayName,
        phoneNumber: updated.phoneNumber,
        email: updated.email,
        emailVerified: updated.emailVerified,
      );
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'provider-already-linked') {
        return updatePhoneWithCredential(credential);
      }
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<AuthResult> updatePhoneWithCredential(
    fb.PhoneAuthCredential credential,
  ) async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'Please sign in before updating your phone number.',
        code: 'no-current-user',
      );
    }
    try {
      await user.updatePhoneNumber(credential);
      final updated = auth.currentUser ?? user;
      final token = await updated.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure(
          'Failed to refresh authentication token after updating phone.',
        );
      }
      await _storage.saveSession(
        token: token,
        provider: 'FIREBASE',
        displayName: updated.displayName,
        phoneNumber: updated.phoneNumber,
        email: updated.email,
      );
      return AuthResult(
        token: token,
        provider: 'FIREBASE',
        displayName: updated.displayName,
        phoneNumber: updated.phoneNumber,
        email: updated.email,
        emailVerified: updated.emailVerified,
      );
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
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
  Future<AuthResult> signInWithGoogle() async {
    final auth = _requireAuth();
    try {
      final googleSignIn = GoogleSignIn(scopes: const ['email', 'profile']);
      final account = await googleSignIn.signIn();
      if (account == null) {
        throw const AuthFailure(
          'Google sign-in was cancelled.',
          code: 'google-sign-in-cancelled',
        );
      }

      final googleAuth = await account.authentication;
      if ((googleAuth.idToken == null || googleAuth.idToken!.isEmpty) &&
          (googleAuth.accessToken == null || googleAuth.accessToken!.isEmpty)) {
        throw const AuthFailure(
          'Google sign-in did not return authentication tokens. Verify OAuth client configuration in Firebase Console.',
          code: 'google-missing-tokens',
        );
      }

      final credential = fb.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCred = await auth.signInWithCredential(credential);
      final user = userCred.user;
      final token = await user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure('Failed to retrieve Firebase ID token.');
      }

      await _storage.saveSession(
        token: token,
        provider: 'FIREBASE',
        displayName: user?.displayName ?? account.displayName,
        phoneNumber: user?.phoneNumber,
        email: user?.email ?? account.email,
      );

      return AuthResult(
        token: token,
        provider: 'FIREBASE',
        displayName: user?.displayName ?? account.displayName,
        phoneNumber: user?.phoneNumber,
        email: user?.email ?? account.email,
        emailVerified: user?.emailVerified ?? true,
      );
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw MfaRequiredException(
        FirebaseMfaChallengeSession(auth: auth, resolver: e.resolver),
      );
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    } on PlatformException catch (e) {
      throw AuthFailure(
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Google Sign-In is not configured yet for this platform (check OAuth client ID in Firebase Console).',
        code: e.code,
      );
    }
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  @override
  Future<AuthResult> signInWithApple() async {
    final auth = _requireAuth();
    try {
      final available = await SignInWithApple.isAvailable();
      if (!available) {
        throw const AuthFailure(
          'Sign in with Apple is not available on this device.',
          code: 'apple-sign-in-unavailable',
        );
      }

      final rawNonce = _generateNonce();
      final hashedNonce = _sha256ofString(rawNonce);

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final idToken = appleCredential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          'Apple Sign-In did not return an identity token.',
          code: 'apple-missing-token',
        );
      }

      final oauthCredential = fb.OAuthProvider('apple.com').credential(
        idToken: idToken,
        rawNonce: rawNonce,
        accessToken: appleCredential.authorizationCode,
      );

      final userCred = await auth.signInWithCredential(oauthCredential);
      var user = userCred.user;

      // Apple only sends the user's name on the very first authorization.
      final nameParts = [
        appleCredential.givenName?.trim() ?? '',
        appleCredential.familyName?.trim() ?? '',
      ].where((s) => s.isNotEmpty).toList();
      final appleDisplayName =
          nameParts.isNotEmpty ? nameParts.join(' ') : null;

      if (appleDisplayName != null &&
          user != null &&
          (user.displayName == null || user.displayName!.trim().isEmpty)) {
        await user.updateDisplayName(appleDisplayName);
        user = auth.currentUser ?? user;
      }

      final token = await user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure(
          'Failed to retrieve Firebase ID token after Apple Sign-In.',
        );
      }

      final resolvedName = user?.displayName ?? appleDisplayName;
      final resolvedEmail = user?.email ?? appleCredential.email;

      await _storage.saveSession(
        token: token,
        provider: 'FIREBASE',
        displayName: resolvedName,
        phoneNumber: user?.phoneNumber,
        email: resolvedEmail,
      );

      return AuthResult(
        token: token,
        provider: 'FIREBASE',
        displayName: resolvedName,
        phoneNumber: user?.phoneNumber,
        email: resolvedEmail,
        emailVerified: user?.emailVerified ?? true,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AuthFailure(
          'Apple sign-in was cancelled.',
          code: 'apple-sign-in-cancelled',
        );
      }
      throw AuthFailure(
        e.message.isNotEmpty
            ? e.message
            : 'Sign in with Apple could not be completed.',
        code: e.code.name,
      );
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw MfaRequiredException(
        FirebaseMfaChallengeSession(auth: auth, resolver: e.resolver),
      );
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<AuthResult> signInWithCustomToken(String customToken) async {
    final auth = _requireAuth();
    final trimmed = customToken.trim();
    if (trimmed.isEmpty) {
      throw const AuthFailure('Verification token must not be empty.');
    }
    try {
      final userCred = await auth.signInWithCustomToken(trimmed);
      final user = userCred.user;
      final token = await user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure(
          'Failed to retrieve Firebase ID token after Email OTP verification.',
        );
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
        emailVerified: user?.emailVerified ?? true,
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
  Future<PhoneOtpChallenge> sendMfaSignInOtp({
    required MfaChallengeSession session,
    int factorIndex = 0,
    int? forceResendingToken,
  }) async {
    if (session is! FirebaseMfaChallengeSession) {
      throw const AuthFailure('Unsupported MFA challenge session.');
    }
    final hints = session.resolver.hints;
    if (hints.isEmpty || factorIndex < 0 || factorIndex >= hints.length) {
      throw const AuthFailure('No enrolled SMS factor found for this account.');
    }
    final hint = hints[factorIndex];
    if (hint is! fb.PhoneMultiFactorInfo) {
      throw const AuthFailure(
        'This account requires a non-SMS second factor that is not supported here.',
      );
    }

    final completer = Completer<PhoneOtpChallenge>();
    await session.auth.verifyPhoneNumber(
      multiFactorSession: session.resolver.session,
      multiFactorInfo: hint,
      forceResendingToken: forceResendingToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpChallenge(
              verificationId: '',
              phoneNumber: hint.phoneNumber,
              autoVerifiedCredential: credential,
            ),
          );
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
              phoneNumber: hint.phoneNumber,
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpChallenge(
              verificationId: verificationId,
              phoneNumber: hint.phoneNumber,
            ),
          );
        }
      },
    );
    return completer.future;
  }

  @override
  Future<AuthResult> completeMfaSignIn({
    required MfaChallengeSession session,
    required String verificationId,
    required String smsCode,
    fb.PhoneAuthCredential? autoVerifiedCredential,
  }) async {
    if (session is! FirebaseMfaChallengeSession) {
      throw const AuthFailure('Unsupported MFA challenge session.');
    }
    try {
      final credential = autoVerifiedCredential ??
          fb.PhoneAuthProvider.credential(
            verificationId: verificationId,
            smsCode: smsCode.trim(),
          );
      final assertion = fb.PhoneMultiFactorGenerator.getAssertion(credential);
      final userCred = await session.resolver.resolveSignIn(assertion);
      final user = userCred.user;
      final token = await user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw const AuthFailure(
          'Failed to retrieve Firebase ID token after MFA verification.',
        );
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
  Future<List<MfaFactorHint>> getEnrolledMfaFactors() async {
    final user = _auth?.currentUser;
    if (user == null) return const [];
    final factors = await user.multiFactor.getEnrolledFactors();
    return factors
        .map(
          (f) => MfaFactorHint(
            uid: f.uid,
            displayName: f.displayName,
            phoneNumber: f is fb.PhoneMultiFactorInfo ? f.phoneNumber : null,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<PhoneOtpChallenge> sendMfaEnrollmentOtp({
    required String phoneNumber,
    int? forceResendingToken,
  }) async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Sign in first to enable SMS two-factor auth.');
    }
    try {
      final mfaSession = await user.multiFactor.getSession();
      final completer = Completer<PhoneOtpChallenge>();
      await auth.verifyPhoneNumber(
        multiFactorSession: mfaSession,
        phoneNumber: phoneNumber.trim(),
        forceResendingToken: forceResendingToken,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) {
          if (!completer.isCompleted) {
            completer.complete(
              PhoneOtpChallenge(
                verificationId: '',
                phoneNumber: phoneNumber.trim(),
                autoVerifiedCredential: credential,
              ),
            );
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
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> enrollSmsMfa({
    required String verificationId,
    required String smsCode,
    fb.PhoneAuthCredential? autoVerifiedCredential,
    String? displayName,
  }) async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Sign in first to enable SMS two-factor auth.');
    }
    try {
      final credential = autoVerifiedCredential ??
          fb.PhoneAuthProvider.credential(
            verificationId: verificationId,
            smsCode: smsCode.trim(),
          );
      final assertion = fb.PhoneMultiFactorGenerator.getAssertion(credential);
      await user.multiFactor.enroll(
        assertion,
        displayName: displayName?.trim().isNotEmpty == true
            ? displayName!.trim()
            : 'Primary Mobile',
      );
      await user.getIdToken(true);
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> unenrollMfaFactor(String factorUid) async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Sign in first to update two-factor auth.');
    }
    try {
      await user.multiFactor.unenroll(factorUid: factorUid);
      await user.getIdToken(true);
    } on fb.FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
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
      'account-exists-with-different-credential' =>
        'An account already exists with this email using a different sign-in method. Sign in with your original method first to link providers.',
      'credential-already-in-use' =>
        'This phone number or sign-in credential is already linked to another account.',
      'provider-already-linked' =>
        'This sign-in method is already linked to your account.',
      'quota-exceeded' =>
        'SMS verification limit reached temporarily. Please try again later.',
      'requires-recent-login' =>
        'For your security, please sign out and sign back in before changing two-factor authentication.',
      'second-factor-already-in-use' =>
        'This phone number is already enrolled for two-factor authentication.',
      'maximum-second-factor-count-exceeded' =>
        'Maximum number of two-factor authentication methods reached.',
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
