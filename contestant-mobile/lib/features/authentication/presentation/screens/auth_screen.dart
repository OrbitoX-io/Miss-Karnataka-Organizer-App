import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/config/app_environment.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart' show MkInfoBanner;
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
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
  final _phoneCtrl = TextEditingController();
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

  String _normalizedPhone() {
    final raw = _phoneCtrl.text.trim();
    if (raw.startsWith('+')) return raw;
    return '+91${raw.replaceAll(RegExp(r'\s+'), '')}';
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
            phoneNumber: _normalizedPhone(),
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
    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'FIREBASE PASSWORD RESET',
      title: 'Reset Password',
      child: _PasswordResetForm(
        initialEmail: _emailCtrl.text.trim(),
        onSend: (email) =>
            ref.read(authProvider.notifier).sendPasswordResetEmail(email),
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
    final firebaseAvailable =
        ref.watch(authGatewayProvider).isFirebaseAvailable;

    return MkScaffold(
      showBottomNav: false,
      body: Form(
        key: _formKey,
        child: MkPageScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    MkCircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () => context.canPop()
                          ? context.pop()
                          : context.go(RoutePaths.home),
                    ),
                    const Spacer(),
                    const MkBrandMonogram(width: 72),
                  ],
                ),
                const SizedBox(height: MkSpacing.lg),
                MkStaggeredEntrance(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIREBASE CONTESTANT ACCESS',
                        style: MkTypography.eyebrowGold.copyWith(
                          color: MkColors.mutedGold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegister ? 'Create Your Account' : 'Welcome Back',
                        style: MkTypography.pageTitle.copyWith(fontSize: 32),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Authenticate via Firebase Phone OTP or Email to manage your Miss Karnataka application, portfolio, and receipts.',
                        style: MkTypography.body.copyWith(
                          color: MkColors.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MkSpacing.lg),
                if (authState.errorMessage != null) ...[
                  MkInfoBanner(
                    message: authState.errorMessage!,
                    icon: Icons.warning_amber_rounded,
                    tintColor: MkColors.warningPale,
                    iconColor: MkColors.warning,
                  ),
                  const SizedBox(height: MkSpacing.md),
                ],
                if (!firebaseAvailable)
                  Padding(
                    padding: const EdgeInsets.only(bottom: MkSpacing.md),
                    child: MkInfoBanner(
                      message:
                          'Pass MK_FIREBASE_* Dart-defines (or add GoogleService-Info.plist / google-services.json) to activate live Firebase Auth, or use ID Token in development.',
                      icon: Icons.info_outline_rounded,
                      tintColor: MkColors.softPlum,
                      iconColor: MkColors.primaryPlum,
                    ),
                  ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      MkFilterPill(
                        label: 'Phone OTP',
                        selected: _tab == _AuthTab.phoneOtp,
                        onTap: () => setState(() {
                          _tab = _AuthTab.phoneOtp;
                          _errorText = null;
                        }),
                      ),
                      const SizedBox(width: 8),
                      MkFilterPill(
                        label: 'Email',
                        selected: _tab == _AuthTab.email,
                        onTap: () => setState(() {
                          _tab = _AuthTab.email;
                          _errorText = null;
                        }),
                      ),
                      if (env.isDevelopment) ...[
                        const SizedBox(width: 8),
                        MkFilterPill(
                          label: 'ID Token',
                          selected: _tab == _AuthTab.token,
                          onTap: () => setState(() {
                            _tab = _AuthTab.token;
                            _errorText = null;
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: MkSpacing.md),
                MkStaggeredEntrance(
                  index: 1,
                  child: MkGlassSurface(
                    variant: MkGlassVariant.pastelFrosted,
                    enableBlur: true,
                    borderRadius: BorderRadius.circular(24),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_tab == _AuthTab.phoneOtp) ...[
                          MkGlassTextField(
                            label: 'Mobile Number',
                            controller: _phoneCtrl,
                            hintText: '98765 43210',
                            prefixText: '+91  ',
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            readOnly: _otpChallenge != null,
                            helperText:
                                'Include another country code with + if outside India.',
                            validator: (val) {
                              final digits = (val ?? '')
                                  .trim()
                                  .replaceAll(RegExp(r'\s+'), '');
                              if (digits.startsWith('+')) {
                                return digits.length < 10
                                    ? 'Enter a valid number with country code.'
                                    : null;
                              }
                              return digits.length < 10
                                  ? 'Enter your 10-digit mobile number.'
                                  : null;
                            },
                          ),
                          if (_otpChallenge != null) ...[
                            const SizedBox(height: MkSpacing.md),
                            MkGlassTextField(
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed:
                                      (_isSubmitting || _resendSeconds > 0)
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
                            MkGlassTextField(
                              label: 'Full Name',
                              controller: _nameCtrl,
                              hintText: 'Ananya Rao',
                              prefixIcon: Icons.person_outline_rounded,
                              validator: (val) => (val ?? '').trim().length < 2
                                  ? 'Enter your full name.'
                                  : null,
                            ),
                            const SizedBox(height: MkSpacing.md),
                          ],
                          MkGlassTextField(
                            label: 'Email Address',
                            controller: _emailCtrl,
                            hintText: 'contestant@example.com',
                            prefixIcon: Icons.alternate_email_rounded,
                            keyboardType: TextInputType.emailAddress,
                            validator: (val) => !(val ?? '').contains('@')
                                ? 'Enter a valid email address.'
                                : null,
                          ),
                          const SizedBox(height: MkSpacing.md),
                          MkGlassTextField(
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
                                    color: MkColors.primaryPlum,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          MkGlassTextField(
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
                          icon: Icons.arrow_forward_rounded,
                          isLoading: _isSubmitting,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ),
      ),
    );
  }
}

class _PasswordResetForm extends StatefulWidget {
  const _PasswordResetForm({
    required this.initialEmail,
    required this.onSend,
  });

  final String initialEmail;
  final Future<void> Function(String email) onSend;

  @override
  State<_PasswordResetForm> createState() => _PasswordResetFormState();
}

class _PasswordResetFormState extends State<_PasswordResetForm> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _ctrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(email);
      if (!mounted) return;
      Navigator.of(context).pop();
      MkDialogs.showSnackBar(
        context,
        'Password reset email sent to $email.',
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MkGlassTextField(
          label: 'Registered Email Address',
          controller: _ctrl,
          keyboardType: TextInputType.emailAddress,
          errorText: _error,
          prefixIcon: Icons.alternate_email_rounded,
        ),
        const SizedBox(height: MkSpacing.md),
        MkPrimaryButton(
          label: 'Send Reset Link',
          isLoading: _sending,
          onPressed: _submit,
        ),
      ],
    );
  }
}
