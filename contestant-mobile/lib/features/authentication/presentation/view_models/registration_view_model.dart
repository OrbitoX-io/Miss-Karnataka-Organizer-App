import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/authentication/registration_models.dart';
import '../../../../core/authentication/registration_repository.dart';

/// Volatile in-memory state for Path A (Email + Password Registration).
/// Passwords, OTP codes, verification proofs, and PhoneAuthCredentials are
/// NEVER persisted to SecureStorage or SharedPreferences.
@immutable
class PathARegistrationState {
  const PathARegistrationState({
    this.fullName = '',
    this.email = '',
    this.rawPhone = '',
    this.country = CountryDialCode.india,
    this.phoneE164 = '',
    this.emailChallenge,
    this.emailVerified = false,
    this.emailVerificationProof,
    this.phoneStep = PhoneVerificationStepState.idle,
    this.phoneChallenge,
    this.phoneCredentialInMemory,
    this.acceptTerms = true,
    this.isBusy = false,
    this.errorMessage,
    this.infoMessage,
    this.phoneLinkWarning,
  });

  final String fullName;
  final String email;
  final String rawPhone;
  final CountryDialCode country;
  final String phoneE164;

  final EmailOtpChallenge? emailChallenge;
  final bool emailVerified;
  final String? emailVerificationProof;

  final PhoneVerificationStepState phoneStep;
  final PhoneOtpChallenge? phoneChallenge;
  final fb.PhoneAuthCredential? phoneCredentialInMemory;

  final bool acceptTerms;
  final bool isBusy;
  final String? errorMessage;
  final String? infoMessage;
  final String? phoneLinkWarning;

  bool get canProceedToPassword =>
      emailVerified &&
      emailVerificationProof != null &&
      (phoneStep == PhoneVerificationStepState.verified ||
          phoneStep == PhoneVerificationStepState.deferred);

  bool get phoneDeferred => phoneStep == PhoneVerificationStepState.deferred;
  bool get phoneVerifiedInSession =>
      phoneStep == PhoneVerificationStepState.verified &&
      phoneCredentialInMemory != null;

  PathARegistrationState copyWith({
    String? fullName,
    String? email,
    String? rawPhone,
    CountryDialCode? country,
    String? phoneE164,
    EmailOtpChallenge? emailChallenge,
    bool clearEmailChallenge = false,
    bool? emailVerified,
    String? emailVerificationProof,
    bool clearEmailProof = false,
    PhoneVerificationStepState? phoneStep,
    PhoneOtpChallenge? phoneChallenge,
    bool clearPhoneChallenge = false,
    fb.PhoneAuthCredential? phoneCredentialInMemory,
    bool clearPhoneCredential = false,
    bool? acceptTerms,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    String? phoneLinkWarning,
    bool clearPhoneLinkWarning = false,
  }) {
    return PathARegistrationState(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      rawPhone: rawPhone ?? this.rawPhone,
      country: country ?? this.country,
      phoneE164: phoneE164 ?? this.phoneE164,
      emailChallenge:
          clearEmailChallenge ? null : (emailChallenge ?? this.emailChallenge),
      emailVerified: emailVerified ?? this.emailVerified,
      emailVerificationProof: clearEmailProof
          ? null
          : (emailVerificationProof ?? this.emailVerificationProof),
      phoneStep: phoneStep ?? this.phoneStep,
      phoneChallenge:
          clearPhoneChallenge ? null : (phoneChallenge ?? this.phoneChallenge),
      phoneCredentialInMemory: clearPhoneCredential
          ? null
          : (phoneCredentialInMemory ?? this.phoneCredentialInMemory),
      acceptTerms: acceptTerms ?? this.acceptTerms,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      phoneLinkWarning: clearPhoneLinkWarning
          ? null
          : (phoneLinkWarning ?? this.phoneLinkWarning),
    );
  }
}

class RegistrationViewModel extends StateNotifier<PathARegistrationState> {
  RegistrationViewModel({
    required RegistrationRepository repository,
    required AuthGateway authGateway,
    required AuthNotifier authNotifier,
  })  : _repo = repository,
        _gateway = authGateway,
        _authNotifier = authNotifier,
        super(const PathARegistrationState());

  final RegistrationRepository _repo;
  final AuthGateway _gateway;
  final AuthNotifier _authNotifier;

  void reset() {
    state = const PathARegistrationState();
  }

  void updateDetails({
    String? fullName,
    String? email,
    String? rawPhone,
    CountryDialCode? country,
    bool? acceptTerms,
  }) {
    final nextEmail = email ?? state.email;
    final emailChanged =
        email != null && email.trim().toLowerCase() != state.email;
    final nextCountry = country ?? state.country;
    final nextRawPhone = rawPhone ?? state.rawPhone;
    final nextE164 = PhoneNumberUtils.normalizeToE164(
      rawInput: nextRawPhone,
      country: nextCountry,
    );
    final phoneChanged = nextE164 != state.phoneE164;

    state = state.copyWith(
      fullName: fullName ?? state.fullName,
      email: nextEmail.trim().toLowerCase(),
      rawPhone: nextRawPhone,
      country: nextCountry,
      phoneE164: nextE164,
      acceptTerms: acceptTerms ?? state.acceptTerms,
      clearEmailChallenge: emailChanged,
      clearEmailProof: emailChanged,
      emailVerified: emailChanged ? false : state.emailVerified,
      clearPhoneChallenge: phoneChanged,
      clearPhoneCredential: phoneChanged,
      phoneStep: phoneChanged ? PhoneVerificationStepState.idle : state.phoneStep,
      clearError: true,
    );
  }

  /// Step A1 -> A2: Sends mandatory numeric Email OTP.
  Future<bool> submitDetailsAndRequestEmailOtp({
    required String fullName,
    required String email,
    required String rawPhone,
    required CountryDialCode country,
    required bool acceptTerms,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final phoneE164 = PhoneNumberUtils.normalizeToE164(
      rawInput: rawPhone,
      country: country,
    );

    state = state.copyWith(
      fullName: fullName.trim(),
      email: normalizedEmail,
      rawPhone: rawPhone.trim(),
      country: country,
      phoneE164: phoneE164,
      acceptTerms: acceptTerms,
      isBusy: true,
      clearError: true,
      clearInfo: true,
    );

    try {
      final challenge = await _repo.requestEmailOtp(
        email: normalizedEmail,
        purpose: 'REGISTRATION',
      );
      state = state.copyWith(
        emailChallenge: challenge,
        emailVerified: false,
        clearEmailProof: true,
        isBusy: false,
        infoMessage:
            'A 6-digit verification code has been sent to ${PhoneNumberUtils.maskEmail(normalizedEmail)}.',
      );
      return true;
    } catch (err) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: _cleanMessage(err),
      );
      return false;
    }
  }

  Future<bool> resendEmailOtp() async {
    if (state.email.isEmpty) return false;
    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      final challenge = await _repo.requestEmailOtp(
        email: state.email,
        purpose: 'REGISTRATION',
      );
      state = state.copyWith(
        emailChallenge: challenge,
        isBusy: false,
        infoMessage: 'A new 6-digit verification code has been sent.',
      );
      return true;
    } catch (err) {
      state = state.copyWith(isBusy: false, errorMessage: _cleanMessage(err));
      return false;
    }
  }

  Future<bool> verifyEmailOtp(String code) async {
    final challenge = state.emailChallenge;
    if (challenge == null) {
      state = state.copyWith(
        errorMessage: 'Please request an email verification code first.',
      );
      return false;
    }
    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      final res = await _repo.verifyEmailOtp(
        email: state.email,
        challengeId: challenge.challengeId,
        code: code.trim(),
        purpose: 'REGISTRATION',
      );
      if (!res.verified || res.emailVerificationProof.isEmpty) {
        state = state.copyWith(
          isBusy: false,
          errorMessage: 'Email verification failed. Please retry.',
        );
        return false;
      }
      state = state.copyWith(
        emailVerified: true,
        emailVerificationProof: res.emailVerificationProof,
        isBusy: false,
        infoMessage: 'Email address verified.',
      );
      return true;
    } catch (err) {
      state = state.copyWith(isBusy: false, errorMessage: _cleanMessage(err));
      return false;
    }
  }

  /// Step A3 Option 1: Sends SMS OTP for linking ONLY (never calls signInWithCredential).
  Future<bool> requestPhoneOtpNow({bool isResend = false}) async {
    if (state.phoneE164.isEmpty) {
      state = state.copyWith(errorMessage: 'Enter a valid mobile number.');
      return false;
    }
    state = state.copyWith(
      phoneStep: PhoneVerificationStepState.sending,
      isBusy: true,
      clearError: true,
      clearInfo: true,
    );
    try {
      final challenge = await _gateway.requestPhoneOtpForLinking(
        phoneNumber: state.phoneE164,
        forceResendingToken:
            isResend ? state.phoneChallenge?.resendToken : null,
      );
      if (challenge.autoVerifiedCredential != null) {
        state = state.copyWith(
          phoneChallenge: challenge,
          phoneCredentialInMemory: challenge.autoVerifiedCredential,
          phoneStep: PhoneVerificationStepState.verified,
          isBusy: false,
          infoMessage:
              'Phone number verified and ready to link after creating your password.',
        );
        return true;
      }
      state = state.copyWith(
        phoneChallenge: challenge,
        phoneStep: PhoneVerificationStepState.otpSent,
        isBusy: false,
        infoMessage:
            'SMS code sent to ${PhoneNumberUtils.maskPhone(state.phoneE164)}.',
      );
      return true;
    } catch (err) {
      state = state.copyWith(
        phoneStep: PhoneVerificationStepState.idle,
        isBusy: false,
        errorMessage: _cleanMessage(err),
      );
      return false;
    }
  }

  /// Retains the PhoneAuthCredential in volatile memory only until A4 completes.
  void confirmPhoneOtpCodeForLinking(String smsCode) {
    final challenge = state.phoneChallenge;
    if (challenge == null || challenge.verificationId.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Request a phone verification code first.',
      );
      return;
    }
    final trimmed = smsCode.trim();
    if (trimmed.length != 6 || int.tryParse(trimmed) == null) {
      state = state.copyWith(errorMessage: 'Enter the 6-digit SMS code.');
      return;
    }
    final cred = _gateway.buildPhoneCredential(
      verificationId: challenge.verificationId,
      smsCode: trimmed,
    );
    state = state.copyWith(
      phoneCredentialInMemory: cred,
      phoneStep: PhoneVerificationStepState.verified,
      clearError: true,
      infoMessage:
          'Phone number ready to link when you finish creating your account.',
    );
  }

  /// Step A3 Option 2: Skip phone verification; keeps phoneNumber unverified.
  void deferPhoneVerification() {
    state = state.copyWith(
      phoneStep: PhoneVerificationStepState.deferred,
      clearPhoneChallenge: true,
      clearPhoneCredential: true,
      clearError: true,
      infoMessage: 'You can verify your phone anytime from Account & Security.',
    );
  }

  /// Step A4: Creates Firebase email/password account + backend profile, signs in
  /// with returned custom token, links retained PhoneAuthCredential (if verified),
  /// and synchronizes phone status with the backend.
  Future<bool> completeRegistration({required String password}) async {
    final proof = state.emailVerificationProof;
    if (!state.emailVerified || proof == null || proof.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Please verify your email address first.',
      );
      return false;
    }

    state = state.copyWith(
      isBusy: true,
      clearError: true,
      clearInfo: true,
      clearPhoneLinkWarning: true,
    );

    try {
      final completed = await _repo.completeEmailRegistration(
        fullName: state.fullName,
        email: state.email,
        emailVerificationProof: proof,
        phoneNumber: state.phoneE164.isNotEmpty ? state.phoneE164 : null,
        phoneDeferred: state.phoneDeferred,
        password: password,
        acceptTerms: state.acceptTerms,
      );

      // Sign in to the newly created canonical Firebase UID.
      await _authNotifier.signInWithCustomToken(completed.customToken);

      String? linkWarning;
      final retainedCred = state.phoneCredentialInMemory;
      if (retainedCred != null &&
          state.phoneStep == PhoneVerificationStepState.verified) {
        try {
          await _authNotifier.linkPhoneCredentialDirect(retainedCred);
          final synced = await _repo.syncVerifiedPhone();
          _authNotifier.applyAuthStatus(synced);
        } catch (linkErr) {
          // Account creation succeeded; phone linking failed (e.g., expired OTP
          // or phone belongs to another account). Do NOT fail account creation!
          linkWarning =
              'Your account is created, but your phone could not be linked (${_cleanMessage(linkErr)}). You can verify it in Account & Security.';
        }
      }

      try {
        final status = await _repo.getAuthStatus();
        _authNotifier.applyAuthStatus(status);
      } catch (_) {}

      state = state.copyWith(
        isBusy: false,
        clearEmailProof: true,
        clearPhoneCredential: true,
        phoneLinkWarning: linkWarning,
      );
      return true;
    } catch (err) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: _cleanMessage(err),
      );
      return false;
    }
  }

  String _cleanMessage(Object err) {
    return err
        .toString()
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Exception: ', '');
  }
}

final registrationViewModelProvider =
    StateNotifierProvider<RegistrationViewModel, PathARegistrationState>((ref) {
  return RegistrationViewModel(
    repository: ref.watch(registrationRepositoryProvider),
    authGateway: ref.watch(authGatewayProvider),
    authNotifier: ref.read(authProvider.notifier),
  );
});
