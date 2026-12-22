import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/authentication/registration_models.dart';
import '../../../../core/authentication/registration_repository.dart';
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
import '../../../authentication/presentation/widgets/otp_pin_input.dart';
import '../../../authentication/presentation/widgets/phone_country_input.dart';

/// Dedicated KYC verification gate enforced before entering KYC flows.
///
/// Business rule:
/// - Fetches authoritative verification state from `GET /me/auth-status`.
/// - Only allows KYC (`child`) when `emailVerified && phoneVerified`.
/// - Supports Scenario A (both verified), B (email only), C (phone only),
///   and D (neither verified) with inline OTP sheets that automatically resume
///   the KYC flow without losing progress or drafts.
class KycVerificationGate extends ConsumerStatefulWidget {
  const KycVerificationGate({
    super.key,
    required this.child,
    this.title = 'Identity Verification (KYC)',
  });

  final Widget child;
  final String title;

  @override
  ConsumerState<KycVerificationGate> createState() =>
      _KycVerificationGateState();
}

class _KycVerificationGateState extends ConsumerState<KycVerificationGate> {
  AuthStatusSnapshot? _status;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final status =
          await ref.read(registrationRepositoryProvider).getAuthStatus();
      if (!mounted) return;
      ref.read(authProvider.notifier).applyAuthStatus(status);
      setState(() {
        _status = status;
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = err.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  void _openPhoneVerifySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _KycGatePhoneOtpSheet(
        initialPhone: _status?.phoneNumber ?? ref.read(authProvider).phoneNumber,
        onSendOtp: (e164, resendToken) => ref
            .read(authProvider.notifier)
            .requestPhoneOtpForLinking(
              phoneNumber: e164,
              resendToken: resendToken,
            ),
        onVerifyAndSync: (challenge, smsCode) async {
          await ref.read(authProvider.notifier).linkVerifiedPhone(
                verificationId: challenge.verificationId,
                smsCode: smsCode,
              );
          final updated = await ref
              .read(registrationRepositoryProvider)
              .syncVerifiedPhone();
          ref.read(authProvider.notifier).applyAuthStatus(updated);
          if (mounted) setState(() => _status = updated);
        },
        onAutoVerified: (cred) async {
          await ref
              .read(authProvider.notifier)
              .linkPhoneCredentialDirect(cred);
          final updated = await ref
              .read(registrationRepositoryProvider)
              .syncVerifiedPhone();
          ref.read(authProvider.notifier).applyAuthStatus(updated);
          if (mounted) setState(() => _status = updated);
        },
      ),
    );
  }

  void _openEmailVerifySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _KycGateEmailOtpSheet(
        initialEmail: _status?.email ?? ref.read(authProvider).email,
        onRequestOtp: (email) =>
            ref.read(registrationRepositoryProvider).requestMyEmailOtp(
                  email: email,
                ),
        onVerifyOtp: (email, challengeId, code) async {
          final updated = await ref
              .read(registrationRepositoryProvider)
              .verifyMyEmailOtp(
                email: email,
                challengeId: challengeId,
                code: code,
              );
          ref.read(authProvider.notifier).applyAuthStatus(updated);
          if (mounted) setState(() => _status = updated);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return widget.child;
    }

    if (_loading) {
      return MkScaffold(
        safeTop: false,
        appBar: MkAppBar(title: widget.title),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null && _status == null) {
      return MkScaffold(
        safeTop: false,
        appBar: MkAppBar(title: widget.title),
        body: MkPageScroll(
          child: MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Could not verify eligibility', style: MkTypography.cardTitle),
                const SizedBox(height: 8),
                Text(
                  _loadError!,
                  style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
                ),
                const SizedBox(height: 16),
                MkPrimaryButton(
                  label: 'Retry',
                  onPressed: _checkStatus,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final status = _status;
    final emailOk = status?.emailVerified ?? auth.emailVerified;
    final phoneOk = status?.phoneVerified ?? auth.phoneVerified;

    // Scenario A: Both verified -> proceed straight to KYC (existing draft preserved).
    if (emailOk && phoneOk) {
      return widget.child;
    }

    final isPhoneOnlyMissing = emailOk && !phoneOk;
    final isEmailOnlyMissing = !emailOk && phoneOk;

    final heading = isPhoneOnlyMissing
        ? 'Verify your mobile number'
        : isEmailOnlyMissing
            ? 'Verify your email address'
            : 'Complete verification for KYC';

    final description = isPhoneOnlyMissing
        ? 'Your email address is verified. Please verify your mobile number before proceeding with identity verification.'
        : isEmailOnlyMissing
            ? 'Your mobile number is verified. Please verify your email before proceeding with identity verification.'
            : 'Both a verified email address and a verified mobile number are required before starting or submitting KYC.';

    return MkScaffold(
      safeTop: false,
      appBar: MkAppBar(
        title: widget.title,
        subtitle: 'Verification Required',
      ),
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KYC ELIGIBILITY CHECK',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.royalViolet,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              heading,
              style: MkTypography.heroDisplay.copyWith(
                fontSize: 28,
                color: MkColors.primaryInk,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
            ),
            const SizedBox(height: MkSpacing.lg),

            MkGlassSurface(
              variant: MkGlassVariant.pastelFrosted,
              enableBlur: true,
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _VerificationCheckRow(
                    icon: Icons.mail_outline_rounded,
                    title: 'Email verification',
                    subtitle: emailOk
                        ? PhoneNumberUtils.maskEmail(status?.email ?? auth.email)
                        : 'Required',
                    verified: emailOk,
                  ),
                  const Divider(height: 22, color: MkColors.border),
                  _VerificationCheckRow(
                    icon: Icons.phone_iphone_rounded,
                    title: 'Phone verification',
                    subtitle: phoneOk
                        ? PhoneNumberUtils.maskPhone(
                            status?.phoneNumber ?? auth.phoneNumber,
                          )
                        : 'Required',
                    verified: phoneOk,
                  ),
                ],
              ),
            ),

            const SizedBox(height: MkSpacing.lg),
            if (!phoneOk) ...[
              MkPrimaryButton(
                label: 'Verify Phone Number',
                icon: Icons.sms_outlined,
                onPressed: _openPhoneVerifySheet,
              ),
              if (!emailOk) const SizedBox(height: 12),
            ],
            if (!emailOk)
              isPhoneOnlyMissing
                  ? const SizedBox.shrink()
                  : (!phoneOk
                      ? MkSecondaryButton(
                          label: 'Verify Email Address',
                          icon: Icons.mark_email_read_outlined,
                          onPressed: _openEmailVerifySheet,
                        )
                      : MkPrimaryButton(
                          label: 'Verify Email Address',
                          icon: Icons.mark_email_read_outlined,
                          onPressed: _openEmailVerifySheet,
                        )),
            const SizedBox(height: 14),
            Center(
              child: Text(
                'Any existing KYC draft or uploaded document is safely preserved.',
                textAlign: TextAlign.center,
                style: MkTypography.caption.copyWith(
                  color: MkColors.secondaryInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerificationCheckRow extends StatelessWidget {
  const _VerificationCheckRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.verified,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: verified ? MkColors.success : MkColors.royalViolet,
          size: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: MkTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(subtitle, style: MkTypography.caption),
            ],
          ),
        ),
        MkStatusBadge(
          label: verified ? 'VERIFIED' : 'REQUIRED',
          tone: verified ? MkBadgeTone.success : MkBadgeTone.warning,
        ),
      ],
    );
  }
}

class _KycGatePhoneOtpSheet extends StatefulWidget {
  const _KycGatePhoneOtpSheet({
    this.initialPhone,
    required this.onSendOtp,
    required this.onVerifyAndSync,
    required this.onAutoVerified,
  });

  final String? initialPhone;
  final Future<PhoneOtpChallenge> Function(String e164, int? resendToken)
      onSendOtp;
  final Future<void> Function(PhoneOtpChallenge challenge, String smsCode)
      onVerifyAndSync;
  final Future<void> Function(dynamic cred) onAutoVerified;

  @override
  State<_KycGatePhoneOtpSheet> createState() => _KycGatePhoneOtpSheetState();
}

class _KycGatePhoneOtpSheetState extends State<_KycGatePhoneOtpSheet> {
  late final TextEditingController _phoneCtrl = TextEditingController(
    text: (widget.initialPhone ?? '').replaceFirst('+91', '').trim(),
  );
  CountryDialCode _country = CountryDialCode.india;
  PhoneOtpChallenge? _challenge;
  Timer? _timer;
  int _cooldown = 0;
  String _code = '';
  bool _busy = false;
  String? _phoneError;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _cooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown -= 1);
      }
    });
  }

  Future<void> _send({bool isResend = false}) async {
    final err = PhoneNumberUtils.validate(
      rawInput: _phoneCtrl.text,
      country: _country,
    );
    setState(() {
      _phoneError = err;
      _error = null;
    });
    if (err != null) return;
    final e164 = PhoneNumberUtils.normalizeToE164(
      rawInput: _phoneCtrl.text,
      country: _country,
    );
    setState(() => _busy = true);
    try {
      final challenge = await widget.onSendOtp(
        e164,
        isResend ? _challenge?.resendToken : null,
      );
      if (!mounted) return;
      if (challenge.autoVerifiedCredential != null) {
        await widget.onAutoVerified(challenge.autoVerifiedCredential);
        if (!mounted) return;
        Navigator.of(context).pop();
        MkPastelToast.show(
          context,
          message: 'Phone verified! Continuing to KYC.',
          accent: MkColors.success,
        );
        return;
      }
      setState(() {
        _challenge = challenge;
        _busy = false;
      });
      _startCooldown();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _verify() async {
    if (_code.length != 6 || _challenge == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerifyAndSync(_challenge!, _code);
      if (!mounted) return;
      Navigator.of(context).pop();
      MkPastelToast.show(
        context,
        message: 'Phone verified! Continuing to KYC.',
        accent: MkColors.success,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final otpSent = _challenge != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Verify Mobile Number', style: MkTypography.cardTitle),
          const SizedBox(height: 6),
          Text(
            otpSent
                ? 'Enter the 6-digit SMS code sent to ${PhoneNumberUtils.maskPhone(_challenge!.phoneNumber)}.'
                : 'Enter your mobile number to receive a 6-digit verification code.',
            style: MkTypography.body.copyWith(
              fontSize: 13,
              color: MkColors.secondaryInk,
            ),
          ),
          const SizedBox(height: 16),
          if (!otpSent)
            PhoneCountryInput(
              controller: _phoneCtrl,
              selectedCountry: _country,
              onCountryChanged: (c) => setState(() => _country = c),
              errorText: _phoneError,
              onSubmitted: _send,
            )
          else ...[
            OtpPinInput(
              enabled: !_busy,
              hasError: _error != null,
              onChanged: (v) => setState(() => _code = v),
              onCompleted: (_) => _verify(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: (_busy || _cooldown > 0)
                      ? null
                      : () => _send(isResend: true),
                  child: Text(
                    _cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend OTP',
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _challenge = null;
                            _code = '';
                          }),
                  child: const Text('Change Number'),
                ),
              ],
            ),
          ],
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
          const SizedBox(height: 16),
          MkPrimaryButton(
            label: otpSent ? 'Verify & Continue' : 'Send SMS Code',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : otpSent
                    ? (_code.length == 6 ? _verify : null)
                    : _send,
          ),
        ],
      ),
    );
  }
}

class _KycGateEmailOtpSheet extends StatefulWidget {
  const _KycGateEmailOtpSheet({
    this.initialEmail,
    required this.onRequestOtp,
    required this.onVerifyOtp,
  });

  final String? initialEmail;
  final Future<EmailOtpChallenge> Function(String email) onRequestOtp;
  final Future<void> Function(String email, String challengeId, String code)
      onVerifyOtp;

  @override
  State<_KycGateEmailOtpSheet> createState() => _KycGateEmailOtpSheetState();
}

class _KycGateEmailOtpSheetState extends State<_KycGateEmailOtpSheet> {
  late final TextEditingController _emailCtrl =
      TextEditingController(text: widget.initialEmail ?? '');
  EmailOtpChallenge? _challenge;
  Timer? _timer;
  int _cooldown = 0;
  String _code = '';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds.clamp(1, 300));
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _cooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown -= 1);
      }
    });
  }

  Future<void> _send() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final challenge = await widget.onRequestOtp(email);
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        _busy = false;
      });
      _startCooldown(challenge.resendAfterSeconds);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _verify() async {
    if (_code.length != 6 || _challenge == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerifyOtp(
        _challenge!.email,
        _challenge!.challengeId,
        _code,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      MkPastelToast.show(
        context,
        message: 'Email verified successfully!',
        accent: MkColors.success,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final otpSent = _challenge != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Verify Email Address', style: MkTypography.cardTitle),
          const SizedBox(height: 6),
          Text(
            otpSent
                ? 'Enter the 6-digit code sent to ${PhoneNumberUtils.maskEmail(_challenge!.email)}.'
                : 'We will send a 6-digit numeric verification code to your email.',
            style: MkTypography.body.copyWith(
              fontSize: 13,
              color: MkColors.secondaryInk,
            ),
          ),
          const SizedBox(height: 16),
          if (!otpSent)
            MkGlassTextField(
              label: 'Email Address',
              hintText: 'ananya@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.mail_outline_rounded,
            )
          else ...[
            OtpPinInput(
              enabled: !_busy,
              hasError: _error != null,
              onChanged: (v) => setState(() => _code = v),
              onCompleted: (_) => _verify(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: (_busy || _cooldown > 0) ? null : _send,
                  child: Text(
                    _cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend OTP',
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _challenge = null;
                            _code = '';
                          }),
                  child: const Text('Change Email'),
                ),
              ],
            ),
          ],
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
          const SizedBox(height: 16),
          MkPrimaryButton(
            label: otpSent ? 'Verify & Continue' : 'Send Email OTP',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : otpSent
                    ? (_code.length == 6 ? _verify : null)
                    : _send,
          ),
        ],
      ),
    );
  }
}
