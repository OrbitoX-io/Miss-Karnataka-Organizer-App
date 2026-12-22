import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/authentication/registration_models.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../view_models/registration_view_model.dart';
import '../widgets/otp_pin_input.dart';

/// Path A — Screens A2 & A3: Dual Verification Hub.
/// - Email verification (Required): numeric 6-digit OTP verified by backend.
/// - Phone verification (Optional during registration): Verify phone now (SMS OTP
///   retained in memory for linking after password creation) OR I'll do this later.
class RegistrationVerifyScreen extends ConsumerStatefulWidget {
  const RegistrationVerifyScreen({super.key});

  @override
  ConsumerState<RegistrationVerifyScreen> createState() =>
      _RegistrationVerifyScreenState();
}

class _RegistrationVerifyScreenState
    extends ConsumerState<RegistrationVerifyScreen> {
  final _emailPinKey = GlobalKey<OtpPinInputState>();
  final _phonePinKey = GlobalKey<OtpPinInputState>();

  String _emailCode = '';
  String _phoneCode = '';
  Timer? _emailTimer;
  Timer? _phoneTimer;
  int _emailCooldown = 0;
  int _phoneCooldown = 0;

  @override
  void initState() {
    super.initState();
    final challenge = ref.read(registrationViewModelProvider).emailChallenge;
    _startEmailCooldown(challenge?.resendAfterSeconds ?? 60);
  }

  @override
  void dispose() {
    _emailTimer?.cancel();
    _phoneTimer?.cancel();
    super.dispose();
  }

  void _startEmailCooldown(int seconds) {
    _emailTimer?.cancel();
    setState(() => _emailCooldown = seconds.clamp(1, 300));
    _emailTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _emailCooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => _emailCooldown = 0);
      } else {
        setState(() => _emailCooldown -= 1);
      }
    });
  }

  void _startPhoneCooldown([int seconds = 30]) {
    _phoneTimer?.cancel();
    setState(() => _phoneCooldown = seconds);
    _phoneTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _phoneCooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => _phoneCooldown = 0);
      } else {
        setState(() => _phoneCooldown -= 1);
      }
    });
  }

  Future<void> _verifyEmail() async {
    if (_emailCode.length != 6) return;
    HapticFeedback.mediumImpact();
    await ref
        .read(registrationViewModelProvider.notifier)
        .verifyEmailOtp(_emailCode);
  }

  Future<void> _resendEmail() async {
    final ok = await ref
        .read(registrationViewModelProvider.notifier)
        .resendEmailOtp();
    if (ok && mounted) {
      _emailPinKey.currentState?.clear();
      final secs = ref
              .read(registrationViewModelProvider)
              .emailChallenge
              ?.resendAfterSeconds ??
          60;
      _startEmailCooldown(secs);
    }
  }

  Future<void> _sendPhoneOtp({bool isResend = false}) async {
    HapticFeedback.selectionClick();
    final ok = await ref
        .read(registrationViewModelProvider.notifier)
        .requestPhoneOtpNow(isResend: isResend);
    if (ok && mounted) {
      _startPhoneCooldown(30);
    }
  }

  void _verifyPhone() {
    if (_phoneCode.length != 6) return;
    HapticFeedback.mediumImpact();
    ref
        .read(registrationViewModelProvider.notifier)
        .confirmPhoneOtpCodeForLinking(_phoneCode);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registrationViewModelProvider);
    final notifier = ref.read(registrationViewModelProvider.notifier);

    if (state.email.isEmpty) {
      return MkScaffold(
        safeTop: false,
        appBar: const MkAppBar(title: 'Verify Contact'),
        body: Center(
          child: MkPrimaryButton(
            label: 'Start Registration',
            onPressed: () => context.go(RoutePaths.register),
          ),
        ),
      );
    }

    final maskedEmail = PhoneNumberUtils.maskEmail(state.email);
    final maskedPhone = PhoneNumberUtils.maskPhone(state.phoneE164);
    final expiryMins =
        ((state.emailChallenge?.expiresInSeconds ?? 600) / 60).ceil();

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'Verify Your Details',
        subtitle: 'Step 2 of 3 · Verification',
      ),
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'STEP 2 · VERIFICATION',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.royalViolet,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Confirm your identity',
              style: MkTypography.heroDisplay.copyWith(
                fontSize: 30,
                color: MkColors.primaryInk,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Email verification is required. Verify your phone now or defer it to later.',
              style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
            ),
            const SizedBox(height: MkSpacing.lg),

            // ── Email Verification (Required) ────────────────────────────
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
                          'Email Verification',
                          style: MkTypography.cardTitle,
                        ),
                      ),
                      MkStatusBadge(
                        label: state.emailVerified ? 'VERIFIED' : 'REQUIRED',
                        tone: state.emailVerified
                            ? MkBadgeTone.success
                            : MkBadgeTone.plum,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.emailVerified
                        ? 'Confirmed for $maskedEmail'
                        : 'Enter the 6-digit code sent to $maskedEmail (expires in ~$expiryMins min).',
                    style: MkTypography.body.copyWith(
                      fontSize: 13,
                      color: MkColors.secondaryInk,
                    ),
                  ),
                  if (!state.emailVerified) ...[
                    const SizedBox(height: 16),
                    OtpPinInput(
                      key: _emailPinKey,
                      enabled: !state.isBusy,
                      hasError: state.errorMessage != null,
                      onChanged: (v) => setState(() => _emailCode = v),
                      onCompleted: (_) => _verifyEmail(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: (state.isBusy || _emailCooldown > 0)
                              ? null
                              : _resendEmail,
                          child: Text(
                            _emailCooldown > 0
                                ? 'Resend in ${_emailCooldown}s'
                                : 'Resend OTP',
                          ),
                        ),
                        TextButton(
                          onPressed:
                              state.isBusy ? null : () => context.pop(),
                          child: const Text('Change Email'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    MkPrimaryButton(
                      label: 'Verify Email',
                      isLoading: state.isBusy,
                      onPressed:
                          state.isBusy || _emailCode.length != 6
                              ? null
                              : _verifyEmail,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: MkSpacing.md),

            // ── Phone Verification (Optional during registration) ─────────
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
                          'Phone Verification',
                          style: MkTypography.cardTitle,
                        ),
                      ),
                      MkStatusBadge(
                        label: switch (state.phoneStep) {
                          PhoneVerificationStepState.verified => 'VERIFIED',
                          PhoneVerificationStepState.deferred => 'DEFERRED',
                          _ => 'OPTIONAL',
                        },
                        tone: switch (state.phoneStep) {
                          PhoneVerificationStepState.verified =>
                            MkBadgeTone.success,
                          PhoneVerificationStepState.deferred =>
                            MkBadgeTone.warning,
                          _ => MkBadgeTone.gold,
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    switch (state.phoneStep) {
                      PhoneVerificationStepState.verified =>
                        'Verified $maskedPhone — will link automatically when your account is created.',
                      PhoneVerificationStepState.deferred =>
                        'Skipped for now. $maskedPhone will be saved as unverified until you verify it in Account & Security.',
                      PhoneVerificationStepState.otpSent =>
                        'Enter the 6-digit SMS code sent to $maskedPhone.',
                      _ =>
                        'Verify $maskedPhone now via SMS OTP, or skip and verify later from Account & Security.',
                    },
                    style: MkTypography.body.copyWith(
                      fontSize: 13,
                      color: MkColors.secondaryInk,
                    ),
                  ),
                  if (state.phoneStep == PhoneVerificationStepState.idle ||
                      state.phoneStep ==
                          PhoneVerificationStepState.deferred) ...[
                    const SizedBox(height: 16),
                    MkPrimaryButton(
                      label: 'Verify phone now',
                      icon: Icons.sms_outlined,
                      isLoading: state.isBusy &&
                          state.phoneStep == PhoneVerificationStepState.sending,
                      onPressed: state.isBusy ? null : () => _sendPhoneOtp(),
                    ),
                    if (state.phoneStep !=
                        PhoneVerificationStepState.deferred) ...[
                      const SizedBox(height: 10),
                      MkSecondaryButton(
                        label: "I'll do this later",
                        onPressed: state.isBusy
                            ? null
                            : notifier.deferPhoneVerification,
                      ),
                    ],
                  ] else if (state.phoneStep ==
                      PhoneVerificationStepState.otpSent) ...[
                    const SizedBox(height: 16),
                    OtpPinInput(
                      key: _phonePinKey,
                      enabled: !state.isBusy,
                      onChanged: (v) => setState(() => _phoneCode = v),
                      onCompleted: (_) => _verifyPhone(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: (state.isBusy || _phoneCooldown > 0)
                              ? null
                              : () => _sendPhoneOtp(isResend: true),
                          child: Text(
                            _phoneCooldown > 0
                                ? 'Resend in ${_phoneCooldown}s'
                                : 'Resend SMS',
                          ),
                        ),
                        TextButton(
                          onPressed: state.isBusy
                              ? null
                              : notifier.deferPhoneVerification,
                          child: const Text('Skip for later'),
                        ),
                      ],
                    ),
                    MkPrimaryButton(
                      label: 'Confirm Phone OTP',
                      onPressed: _phoneCode.length != 6 ? null : _verifyPhone,
                    ),
                  ] else if (state.phoneStep ==
                      PhoneVerificationStepState.sending) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),

            if (state.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                state.errorMessage!,
                style: MkTypography.caption.copyWith(
                  color: MkColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (state.infoMessage != null && state.errorMessage == null) ...[
              const SizedBox(height: 12),
              Text(
                state.infoMessage!,
                style: MkTypography.caption.copyWith(
                  color: MkColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: MkSpacing.lg),
            MkPrimaryButton(
              label: 'Continue to Create Password',
              icon: Icons.arrow_forward_rounded,
              onPressed: state.canProceedToPassword
                  ? () => context.push(RoutePaths.registerPassword)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
