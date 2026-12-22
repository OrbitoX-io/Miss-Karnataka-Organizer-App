import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/authentication/registration_repository.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_pastel_dialogs.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../widgets/otp_pin_input.dart';
import '../widgets/phone_country_input.dart';

/// Path B — Screens B3, B4, B5: Social Auth (Google / Apple) Profile Completion
/// & Mandatory Phone Verification.
///
/// - Prefills name/email from Google/Apple; asks only if genuinely missing.
/// - Links verified PhoneAuthCredential directly to the EXISTING Firebase UID
///   using `linkWithCredential()` (never replaces UID with a phone-only user).
/// - Never asks the user to create a password.
class SocialPhoneOnboardingScreen extends ConsumerStatefulWidget {
  const SocialPhoneOnboardingScreen({super.key});

  @override
  ConsumerState<SocialPhoneOnboardingScreen> createState() =>
      _SocialPhoneOnboardingScreenState();
}

class _SocialPhoneOnboardingScreenState
    extends ConsumerState<SocialPhoneOnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pinKey = GlobalKey<OtpPinInputState>();

  CountryDialCode _country = CountryDialCode.india;
  PhoneOtpChallenge? _challenge;
  Timer? _resendTimer;
  int _resendSeconds = 0;
  String _otpCode = '';
  bool _busy = false;
  bool _phoneLinked = false;
  bool _acceptTerms = true;
  String? _nameError;
  String? _phoneError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    _nameCtrl.text = auth.displayName?.trim() ?? '';
    _emailCtrl.text = auth.email?.trim() ?? '';
    _phoneLinked = auth.phoneVerified;
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startCooldown([int seconds = 30]) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _resendSeconds <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  Future<void> _sendSmsOtp({bool isResend = false}) async {
    FocusScope.of(context).unfocus();
    final phoneErr = PhoneNumberUtils.validate(
      rawInput: _phoneCtrl.text,
      country: _country,
    );
    setState(() {
      _phoneError = phoneErr;
      _error = null;
    });
    if (phoneErr != null) {
      HapticFeedback.heavyImpact();
      return;
    }

    final e164 = PhoneNumberUtils.normalizeToE164(
      rawInput: _phoneCtrl.text,
      country: _country,
    );

    setState(() => _busy = true);
    try {
      final challenge =
          await ref.read(authProvider.notifier).requestPhoneOtpForLinking(
                phoneNumber: e164,
                resendToken: isResend ? _challenge?.resendToken : null,
              );
      if (!mounted) return;
      if (challenge.autoVerifiedCredential != null) {
        await ref
            .read(authProvider.notifier)
            .linkPhoneCredentialDirect(challenge.autoVerifiedCredential!);
        setState(() {
          _challenge = challenge;
          _phoneLinked = true;
          _busy = false;
        });
        await _completeOnboarding();
        return;
      }
      setState(() {
        _challenge = challenge;
        _busy = false;
      });
      _startCooldown(30);
    } catch (err) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = err.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _verifyAndLinkPhone() async {
    if (_otpCode.length != 6 || _challenge == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).linkVerifiedPhone(
            verificationId: _challenge!.verificationId,
            smsCode: _otpCode,
          );
      if (!mounted) return;
      setState(() => _phoneLinked = true);
      await _completeOnboarding();
    } catch (err) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = err.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _skipForLater() async {
    final name = _nameCtrl.text.trim();
    if (name.length >= 2) {
      setState(() => _busy = true);
      try {
        final status = await ref
            .read(registrationRepositoryProvider)
            .completeSocialOnboarding(
              displayName: name,
              email: _emailCtrl.text.trim().isNotEmpty
                  ? _emailCtrl.text.trim()
                  : null,
              acceptTerms: _acceptTerms,
            );
        ref.read(authProvider.notifier).applyAuthStatus(status);
      } catch (_) {
        // Proceed anyway so deferred phone never blocks normal account entry.
      }
      if (!mounted) return;
    }
    await SessionSyncCoordinator.syncAuthenticatedSession(
      ref,
      isMounted: () => mounted,
      registerPush: false,
    );
    if (!mounted) return;
    MkPastelToast.show(
      context,
      message: 'You can verify your phone anytime in Account & Security.',
      accent: MkColors.royalViolet,
    );
    context.go(RoutePaths.home);
  }

  Future<void> _completeOnboarding() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() {
        _busy = false;
        _nameError = 'Enter your full name to continue.';
      });
      return;
    }
    if (!_acceptTerms) {
      setState(() {
        _busy = false;
        _error = 'Please accept the Terms & Privacy Policy to continue.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _nameError = null;
      _error = null;
    });
    try {
      final status = await ref
          .read(registrationRepositoryProvider)
          .completeSocialOnboarding(
            displayName: name,
            email: _emailCtrl.text.trim().isNotEmpty
                ? _emailCtrl.text.trim()
                : null,
            acceptTerms: _acceptTerms,
          );
      ref.read(authProvider.notifier).applyAuthStatus(status);
      if (!mounted) return;
      await SessionSyncCoordinator.syncAuthenticatedSession(
        ref,
        isMounted: () => mounted,
        registerPush: false,
      );
      if (!mounted) return;
      MkPastelToast.show(
        context,
        message: 'Phone verified! Your Miss Karnataka account is ready.',
        icon: Icons.check_circle_rounded,
        accent: MkColors.success,
      );
      context.go(RoutePaths.home);
    } catch (err) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = err.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final hasNameFromProvider =
        auth.displayName != null && auth.displayName!.trim().length >= 2;
    final hasEmailFromProvider =
        auth.email != null && auth.email!.trim().isNotEmpty;
    final otpSent = _challenge != null && !_phoneLinked;
    final maskedPhone = PhoneNumberUtils.maskPhone(
      _challenge?.phoneNumber ??
          PhoneNumberUtils.normalizeToE164(
            rawInput: _phoneCtrl.text,
            country: _country,
          ),
    );

    return MkScaffold(
      safeTop: false,
      appBar: MkAppBar(
        title: 'Complete Setup',
        subtitle: 'Verify Mobile Number',
        showBack: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go(RoutePaths.auth);
            },
          ),
        ],
      ),
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OPTIONAL FOR REGISTRATION',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.royalViolet,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Secure your account',
              style: MkTypography.heroDisplay.copyWith(
                fontSize: 30,
                color: MkColors.primaryInk,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add and verify your mobile number to help protect your contestant account. You can skip this for now — both email and phone verification will be required before KYC.',
              style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
            ),
            const SizedBox(height: MkSpacing.lg),

            // Profile card — only ask for missing info
            if (!hasNameFromProvider || !hasEmailFromProvider) ...[
              MkGlassSurface(
                variant: MkGlassVariant.pastelFrosted,
                enableBlur: true,
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PROFILE DETAILS', style: MkTypography.eyebrow),
                    const SizedBox(height: 12),
                    if (!hasNameFromProvider) ...[
                      MkGlassTextField(
                        label: 'Full Name',
                        hintText: 'Ananya Rao',
                        controller: _nameCtrl,
                        prefixIcon: Icons.person_outline_rounded,
                        errorText: _nameError,
                      ),
                      if (!hasEmailFromProvider) const SizedBox(height: 14),
                    ],
                    if (!hasEmailFromProvider)
                      MkGlassTextField(
                        label: 'Email Address (Optional)',
                        hintText: 'ananya@example.com',
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.mail_outline_rounded,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: MkSpacing.md),
            ] else ...[
              MkGlassSurface(
                variant: MkGlassVariant.pastelFrosted,
                borderRadius: BorderRadius.circular(20),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: MkColors.success,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.displayName!,
                            style: MkTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            auth.email!,
                            style: MkTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    const MkStatusBadge(
                      label: 'VERIFIED',
                      tone: MkBadgeTone.success,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MkSpacing.md),
            ],

            MkGlassSurface(
              variant: MkGlassVariant.pastelFrosted,
              enableBlur: true,
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Mobile Verification',
                          style: MkTypography.cardTitle,
                        ),
                      ),
                      MkStatusBadge(
                        label: _phoneLinked ? 'VERIFIED' : 'REQUIRED',
                        tone: _phoneLinked
                            ? MkBadgeTone.success
                            : MkBadgeTone.plum,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_phoneLinked)
                    Text(
                      'Verified $maskedPhone.',
                      style: MkTypography.body.copyWith(
                        color: MkColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (!otpSent) ...[
                    PhoneCountryInput(
                      controller: _phoneCtrl,
                      selectedCountry: _country,
                      onCountryChanged: (c) => setState(() => _country = c),
                      errorText: _phoneError,
                      helperText:
                          'We will send a 6-digit SMS code to verify ownership.',
                      onSubmitted: _sendSmsOtp,
                    ),
                  ] else ...[
                    Text(
                      'Enter the 6-digit SMS code sent to $maskedPhone.',
                      style: MkTypography.body.copyWith(
                        fontSize: 13,
                        color: MkColors.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OtpPinInput(
                      key: _pinKey,
                      enabled: !_busy,
                      hasError: _error != null,
                      onChanged: (v) => setState(() => _otpCode = v),
                      onCompleted: (_) => _verifyAndLinkPhone(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: (_busy || _resendSeconds > 0)
                              ? null
                              : () => _sendSmsOtp(isResend: true),
                          child: Text(
                            _resendSeconds > 0
                                ? 'Resend in ${_resendSeconds}s'
                                : 'Resend OTP',
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _challenge = null;
                                    _otpCode = '';
                                  }),
                          child: const Text('Change Number'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _acceptTerms,
                        activeColor: MkColors.royalViolet,
                        onChanged: (v) =>
                            setState(() => _acceptTerms = v ?? false),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            'I agree to the Terms of Service and Privacy Policy.',
                            style: MkTypography.caption.copyWith(
                              color: MkColors.secondaryInk,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: MkSpacing.lg),
            MkPrimaryButton(
              label: _phoneLinked
                  ? 'Continue to App'
                  : otpSent
                      ? 'Verify & Continue'
                      : 'Verify Now',
              isLoading: _busy,
              onPressed: _busy
                  ? null
                  : _phoneLinked
                      ? _completeOnboarding
                      : otpSent
                          ? (_otpCode.length == 6
                              ? _verifyAndLinkPhone
                              : null)
                          : _sendSmsOtp,
            ),
            if (!_phoneLinked) ...[
              const SizedBox(height: 10),
              MkSecondaryButton(
                label: "I'll Do This Later",
                onPressed: _busy ? null : _skipForLater,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
