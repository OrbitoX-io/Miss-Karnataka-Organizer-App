import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/config/app_environment.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_crown_emblem.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../notifications/presentation/view_models/notifications_view_model.dart';

enum _AuthTab { phoneOtp, email, token }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.redirectAfterLogin});

  final String? redirectAfterLogin;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '+91');
  final _otpCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();

  _AuthTab _tab = _AuthTab.phoneOtp;
  bool _isRegister = false;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  PhoneOtpChallenge? _otpChallenge;
  Timer? _resendTimer;
  int _resendSeconds = 0;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final firebaseReady = ref.read(authGatewayProvider).isFirebaseAvailable;
    final env = ref.read(appEnvironmentProvider);
    if (!firebaseReady && env.isDevelopment) {
      _tab = _AuthTab.email;
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendSeconds <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  Future<void> _onAuthenticated() async {
    await ref
        .read(notificationsViewModelProvider.notifier)
        .registerPushIfAvailable();
    if (!mounted) return;
    final target = widget.redirectAfterLogin;
    if (target != null && target.startsWith('/')) {
      context.go(target);
    } else {
      context.go(RoutePaths.home);
    }
  }

  Future<void> _sendOtp({bool isResend = false}) async {
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final challenge = await ref.read(authProvider.notifier).sendPhoneOtp(
            phoneNumber: _phoneCtrl.text.trim(),
            resendToken: isResend ? _otpChallenge?.resendToken : null,
          );
      if (!mounted) return;
      if (challenge.autoVerifiedResult != null) {
        await _onAuthenticated();
        return;
      }
      setState(() => _otpChallenge = challenge);
      _startResendCooldown();
      MkDialogs.showSnackBar(
        context,
        'Verification OTP sent to ${challenge.phoneNumber}.',
      );
    } catch (err) {
      setState(() => _errorText = err.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showPasswordResetSheet() async {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'FIREBASE PASSWORD RESET',
      title: 'Reset Password',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MkTextField(
            label: 'Registered Email Address',
            controller: resetEmailCtrl,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Send Reset Link',
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (!email.contains('@')) {
                MkDialogs.showSnackBar(
                  context,
                  'Enter a valid email address.',
                  isError: true,
                );
                return;
              }
              try {
                await ref
                    .read(authProvider.notifier)
                    .sendPasswordResetEmail(email);
                if (mounted) {
                  Navigator.of(context).pop();
                  MkDialogs.showSnackBar(
                    context,
                    'Password reset email sent to $email.',
                  );
                }
              } catch (e) {
                if (mounted) {
                  MkDialogs.showSnackBar(context, e.toString(), isError: true);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_tab == _AuthTab.phoneOtp && _otpChallenge == null) {
      await _sendOtp();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final notifier = ref.read(authProvider.notifier);
      if (_tab == _AuthTab.phoneOtp) {
        await notifier.verifyPhoneOtp(
          verificationId: _otpChallenge!.verificationId,
          smsCode: _otpCtrl.text.trim(),
        );
      } else if (_tab == _AuthTab.email) {
        await notifier.signInWithEmail(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          createAccount: _isRegister,
          displayName: _isRegister ? _nameCtrl.text.trim() : null,
        );
      } else {
        await notifier.signInWithBearerToken(_tokenCtrl.text.trim());
      }

      await _onAuthenticated();
    } catch (err) {
      setState(() {
        _errorText = err.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(appEnvironmentProvider);
    final authState = ref.watch(authProvider);
    final firebaseAvailable = ref.watch(authGatewayProvider).isFirebaseAvailable;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                MkSpacing.lg,
                MediaQuery.paddingOf(context).top + MkSpacing.md,
                MkSpacing.lg,
                MkSpacing.xl,
              ),
              decoration: const BoxDecoration(
                gradient: MkGradients.royalPlum,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(RoutePaths.home),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: MkColors.ivory,
                        ),
                      ),
                      const Spacer(),
                      const MkCrownEmblem(size: 30),
                    ],
                  ),
                  const SizedBox(height: MkSpacing.sm),
                  Text(
                    'FIREBASE CONTESTANT ACCESS',
                    style: MkTypography.eyebrow.copyWith(
                      color: MkColors.champagneGold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isRegister ? 'Create Your Account' : 'Welcome Back',
                    style: MkTypography.pageTitle.copyWith(
                      color: MkColors.ivory,
                      fontSize: 32,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Authenticate via Firebase Phone OTP or Email to manage your Miss Karnataka application, portfolio, and receipts.',
                    style: MkTypography.body.copyWith(
                      color: MkColors.inkOnDarkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: MkSpacing.screenPadding,
            sliver: SliverToBoxAdapter(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (authState.errorMessage != null) ...[
                      MkCard(
                        backgroundColor: MkColors.warningPale,
                        borderColor: MkColors.warning.withValues(alpha: 0.35),
                        child: Text(
                          authState.errorMessage!,
                          style: MkTypography.body.copyWith(
                            color: MkColors.warning,
                          ),
                        ),
                      ),
                      const SizedBox(height: MkSpacing.md),
                    ],
                    if (!firebaseAvailable)
                      Padding(
                        padding: const EdgeInsets.only(bottom: MkSpacing.md),
                        child: MkCard(
                          backgroundColor: MkColors.amethystPale,
                          borderColor: MkColors.amethyst.withValues(alpha: 0.3),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: MkColors.deepPlum,
                                size: 20,
                              ),
                              const SizedBox(width: MkSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Pass MK_FIREBASE_* Dart-defines (or add GoogleService-Info.plist / google-services.json) to activate live Firebase Auth, or use ID Token in development.',
                                  style: MkTypography.caption.copyWith(
                                    color: MkColors.deepPlum,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    SegmentedButton<_AuthTab>(
                      segments: [
                        const ButtonSegment(
                          value: _AuthTab.phoneOtp,
                          label: Text('Phone OTP'),
                          icon: Icon(Icons.sms_outlined, size: 17),
                        ),
                        const ButtonSegment(
                          value: _AuthTab.email,
                          label: Text('Email'),
                          icon: Icon(Icons.email_outlined, size: 17),
                        ),
                        if (env.isDevelopment)
                          const ButtonSegment(
                            value: _AuthTab.token,
                            label: Text('ID Token'),
                            icon: Icon(Icons.key_outlined, size: 17),
                          ),
                      ],
                      selected: {_tab},
                      onSelectionChanged: (set) {
                        setState(() {
                          _tab = set.first;
                          _errorText = null;
                        });
                      },
                    ),
                    const SizedBox(height: MkSpacing.lg),
                    MkCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_tab == _AuthTab.phoneOtp) ...[
                            MkTextField(
                              label: 'Mobile Number (with country code)',
                              controller: _phoneCtrl,
                              hintText: '+919876543210',
                              prefixIcon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              readOnly: _otpChallenge != null,
                              validator: (val) {
                                final v = (val ?? '').trim();
                                if (!v.startsWith('+') || v.length < 10) {
                                  return 'Enter a valid number with country code, e.g. +91...';
                                }
                                return null;
                              },
                            ),
                            if (_otpChallenge != null) ...[
                              const SizedBox(height: MkSpacing.md),
                              MkTextField(
                                label: '6-Digit Verification OTP',
                                controller: _otpCtrl,
                                hintText: '123456',
                                prefixIcon: Icons.lock_clock_outlined,
                                keyboardType: TextInputType.number,
                                validator: (val) {
                                  if ((val ?? '').trim().length < 6) {
                                    return 'Enter the 6-digit SMS code.';
                                  }
                                  return null;
                                },
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  TextButton(
                                    onPressed: (_isSubmitting || _resendSeconds > 0)
                                        ? null
                                        : () => _sendOtp(isResend: true),
                                    child: Text(
                                      _resendSeconds > 0
                                          ? 'Resend in ${_resendSeconds}s'
                                          : 'Resend OTP',
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => setState(() {
                                              _otpChallenge = null;
                                              _otpCtrl.clear();
                                            }),
                                    child: const Text('Change Number'),
                                  ),
                                ],
                              ),
                            ],
                          ] else if (_tab == _AuthTab.email) ...[
                            if (_isRegister) ...[
                              MkTextField(
                                label: 'Full Name',
                                controller: _nameCtrl,
                                hintText: 'Ananya Rao',
                                prefixIcon: Icons.person_outline_rounded,
                                validator: (val) =>
                                    (val ?? '').trim().length < 2
                                        ? 'Enter your full name.'
                                        : null,
                              ),
                              const SizedBox(height: MkSpacing.md),
                            ],
                            MkTextField(
                              label: 'Email Address',
                              controller: _emailCtrl,
                              hintText: 'contestant@example.com',
                              prefixIcon: Icons.alternate_email_rounded,
                              keyboardType: TextInputType.emailAddress,
                              validator: (val) =>
                                  !(val ?? '').contains('@')
                                      ? 'Enter a valid email address.'
                                      : null,
                            ),
                            const SizedBox(height: MkSpacing.md),
                            MkTextField(
                              label: 'Password',
                              controller: _passwordCtrl,
                              obscureText: _obscurePassword,
                              prefixIcon: Icons.lock_outline_rounded,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                              validator: (val) => (val ?? '').length < 6
                                  ? 'Password must be at least 6 characters.'
                                  : null,
                            ),
                            const SizedBox(height: MkSpacing.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (!_isRegister)
                                  TextButton(
                                    onPressed: _showPasswordResetSheet,
                                    child: const Text('Forgot Password?'),
                                  )
                                else
                                  const SizedBox.shrink(),
                                TextButton(
                                  onPressed: () => setState(
                                    () => _isRegister = !_isRegister,
                                  ),
                                  child: Text(
                                    _isRegister
                                        ? 'Have an account? Sign In'
                                        : 'Create Account',
                                    style: MkTypography.label.copyWith(
                                      color: MkColors.deepPlum,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            MkTextField(
                              label: 'Firebase Bearer ID Token (Development)',
                              controller: _tokenCtrl,
                              hintText: 'Paste valid Firebase JWT token',
                              maxLines: 3,
                              validator: (val) => (val ?? '').trim().isEmpty
                                  ? 'Paste a valid Bearer token.'
                                  : null,
                            ),
                          ],
                          if (_errorText != null) ...[
                            const SizedBox(height: MkSpacing.sm),
                            Text(
                              _errorText!,
                              style: MkTypography.caption.copyWith(
                                color: MkColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: MkSpacing.lg),
                          MkPrimaryButton(
                            label: _tab == _AuthTab.phoneOtp
                                ? (_otpChallenge == null
                                    ? 'Send Verification OTP'
                                    : 'Verify & Continue')
                                : _tab == _AuthTab.email
                                    ? (_isRegister
                                        ? 'Register & Continue'
                                        : 'Sign In')
                                    : 'Authenticate with Token',
                            isLoading: _isSubmitting,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
