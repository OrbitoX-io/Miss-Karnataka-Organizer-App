import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/config/app_environment.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_cards.dart'
    show MkInfoBanner;
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_floating_background.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

enum _AuthMode { signIn, signUp }

/// Pastel Couture authentication screen featuring Sign In / Create Account mode
/// toggle, frosted glass fields, Password Reset & Phone OTP bottom sheets,
/// development Bearer token access, and guest browse mode.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.redirectAfterLogin});

  final String? redirectAfterLogin;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;

  _AuthMode _mode = _AuthMode.signIn;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptTerms = true;
  bool _animationsStarted = false;
  String? _errorText;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entryController.value = 1.0;
      _animationsStarted = true;
    } else if (!_animationsStarted) {
      _animationsStarted = true;
      _entryController.forward();
    }
  }

  @override
  void dispose() {
    _entryController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mode = mode;
      _errorText = null;
      _formKey.currentState?.reset();
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      _entryController.forward(from: 0);
    }
  }

  Future<void> _onAuthenticated() async {
    await SessionSyncCoordinator.syncAuthenticatedSession(
      ref,
      isMounted: () => mounted,
      registerPush: false,
    );
    if (!mounted) return;
    if (ref.read(authProvider).needsOnboarding) {
      context.go(RoutePaths.socialOnboarding);
      return;
    }
    final target = widget.redirectAfterLogin;
    if (target != null && target.startsWith('/')) {
      context.go(target);
    } else {
      context.go(RoutePaths.home);
    }
  }

  Future<void> _submitEmail() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.heavyImpact();
      return;
    }
    final isSignUp = _mode == _AuthMode.signUp;
    if (isSignUp && !_acceptTerms) {
      HapticFeedback.heavyImpact();
      MkDialogs.showSnackBar(
        context,
        'Please accept the Terms & Privacy Policy to continue.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    HapticFeedback.mediumImpact();

    try {
      await ref.read(authProvider.notifier).signInWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            createAccount: isSignUp,
            displayName: isSignUp ? _nameController.text.trim() : null,
          );
      await _onAuthenticated();
    } on MfaRequiredException catch (mfa) {
      if (mounted) {
        _openMfaChallengeSheet(mfa.challenge, onDone: _onAuthenticated);
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          _errorText = err.toString().replaceFirst('Bad state: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openForgotPasswordSheet() {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'PASSWORD RECOVERY',
      title: 'Reset Password',
      child: _PasswordResetSheetBody(
        initialEmail: _emailController.text.trim(),
        onSend: (email) =>
            ref.read(authProvider.notifier).sendPasswordResetEmail(email),
      ),
    );
  }

  Future<void> _onSocialAuthenticated() async {
    await SessionSyncCoordinator.syncAuthenticatedSession(
      ref,
      isMounted: () => mounted,
      registerPush: false,
    );
    if (!mounted) return;
    final auth = ref.read(authProvider);
    if (!auth.phoneVerified) {
      context.go(RoutePaths.socialOnboarding);
      return;
    }
    final target = widget.redirectAfterLogin;
    if (target != null && target.startsWith('/')) {
      context.go(target);
    } else {
      context.go(RoutePaths.home);
    }
  }

  Future<void> _signInWithApple() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    HapticFeedback.mediumImpact();
    try {
      await ref.read(authProvider.notifier).signInWithApple();
      await _onSocialAuthenticated();
    } on MfaRequiredException catch (mfa) {
      if (mounted) {
        _openMfaChallengeSheet(mfa.challenge, onDone: _onSocialAuthenticated);
      }
    } catch (err) {
      if (mounted) {
        final msg = err.toString().replaceFirst('Bad state: ', '');
        if (!msg.toLowerCase().contains('cancelled')) {
          setState(() => _errorText = msg);
        }
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    HapticFeedback.mediumImpact();
    try {
      await ref.read(authProvider.notifier).signInWithGoogle();
      await _onSocialAuthenticated();
    } on MfaRequiredException catch (mfa) {
      if (mounted) {
        _openMfaChallengeSheet(mfa.challenge, onDone: _onSocialAuthenticated);
      }
    } catch (err) {
      if (mounted) {
        final msg = err.toString().replaceFirst('Bad state: ', '');
        if (!msg.toLowerCase().contains('cancelled')) {
          setState(() => _errorText = msg);
        }
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openMfaChallengeSheet(
    MfaChallengeSession challenge, {
    required Future<void> Function() onDone,
  }) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'TWO-FACTOR VERIFICATION',
      title: 'Verify SMS Code',
      child: _MfaChallengeSheetBody(
        session: challenge,
        onSendOtp: (resendToken) => ref
            .read(authProvider.notifier)
            .sendMfaSignInOtp(session: challenge, resendToken: resendToken),
        onCompleteMfa: (verificationId, smsCode, autoCred) => ref
            .read(authProvider.notifier)
            .completeMfaSignIn(
              session: challenge,
              verificationId: verificationId,
              smsCode: smsCode,
              autoVerifiedCredential: autoCred,
            ),
        onAuthenticated: onDone,
      ),
    );
  }

  void _openPhoneOtpSheet() {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'MOBILE ACCESS',
      title: 'Phone OTP Sign In',
      child: _PhoneOtpSheetBody(
        initialPhone: _phoneController.text.trim(),
        onSendOtp: (phone, resendToken) => ref
            .read(authProvider.notifier)
            .sendPhoneOtp(phoneNumber: phone, resendToken: resendToken),
        onVerifyOtp: (verificationId, smsCode) => ref
            .read(authProvider.notifier)
            .verifyPhoneOtp(verificationId: verificationId, smsCode: smsCode),
        onAuthenticated: _onAuthenticated,
      ),
    );
  }

  void _openDevTokenSheet() {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'DEVELOPMENT ACCESS',
      title: 'Bearer ID Token',
      child: _BearerTokenSheetBody(
        onAuthenticate: (token) =>
            ref.read(authProvider.notifier).signInWithBearerToken(token),
        onAuthenticated: _onAuthenticated,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(appEnvironmentProvider);
    final authState = ref.watch(authProvider);
    final firebaseAvailable =
        ref.watch(authGatewayProvider).isFirebaseAvailable;
    final activeEdition =
        ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;
    final editionBadge =
        (activeEdition?.title ?? 'MISS KARNATAKA 2027').toUpperCase();

    return Scaffold(
      backgroundColor: MkColors.canvas,
      body: Stack(
        children: [
          _buildAurora(),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                22,
                12,
                22,
                28 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stagger(0, _buildTopBar(editionBadge)),
                  const SizedBox(height: 24),
                  _stagger(1, _buildHeroHeading()),
                  if (authState.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    MkInfoBanner(
                      message: authState.errorMessage!,
                      icon: Icons.warning_amber_rounded,
                      tintColor: MkColors.warningPale,
                      iconColor: MkColors.warning,
                    ),
                  ],
                  if (!firebaseAvailable) ...[
                    const SizedBox(height: 14),
                    MkInfoBanner(
                      message:
                          'Configure Firebase or sign in with Bearer ID Token in development mode.',
                      icon: Icons.info_outline_rounded,
                      tintColor: MkColors.softPlum,
                      iconColor: MkColors.primaryPlum,
                    ),
                  ],
                  const SizedBox(height: 24),
                  _stagger(2, _buildModeSwitcher()),
                  const SizedBox(height: 20),
                  _stagger(3, _buildFormCard(env.isDevelopment)),
                  const SizedBox(height: 22),
                  _stagger(4, _buildGuestEntry()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAurora() {
    return const MkFloatingBackground();
  }

  Widget _buildTopBar(String editionBadge) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        MkPressScale(
          onTap: () {
            HapticFeedback.selectionClick();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.home);
            }
          },
          child: Tooltip(
            message: 'Back',
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MkColors.pureWhite.withValues(alpha: 0.88),
                shape: BoxShape.circle,
                border: Border.all(color: MkColors.pureWhite, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: MkColors.softViolet.withValues(alpha: 0.10),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: MkColors.primaryInk,
                size: 20,
              ),
            ),
          ),
        ),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: MkColors.pureWhite.withValues(alpha: 0.82),
              borderRadius: MkRadii.pillAll,
              border: Border.all(color: MkColors.pureWhite, width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: MkColors.champagne,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    editionBadge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.label.copyWith(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: MkColors.royalViolet,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroHeading() {
    final isSignUp = _mode == _AuthMode.signUp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isSignUp ? 'CREATE CONTESTANT PROFILE' : 'WELCOME BACK',
          style: MkTypography.eyebrow.copyWith(
            fontSize: 9.5,
            letterSpacing: 1.8,
            color: MkColors.softViolet,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isSignUp
              ? 'Begin your\npageant story.'
              : 'Step back into\nyour atelier.',
          style: MkTypography.serifDisplayFont(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: MkColors.primaryInk,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isSignUp
              ? 'Register to unlock eligibility, portfolio uploads, KYC vault, and live audition passes.'
              : 'Sign in to track your verification progress, explore masterclasses, and receive organizer updates.',
          style: MkTypography.body.copyWith(
            fontSize: 13.5,
            color: MkColors.secondaryInk,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: MkColors.pureWhite.withValues(alpha: 0.82),
        borderRadius: MkRadii.pillAll,
        border: Border.all(color: MkColors.pureWhite, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: MkColors.softViolet.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildModeTab(
              label: 'Sign In',
              active: _mode == _AuthMode.signIn,
              onTap: () => _switchMode(_AuthMode.signIn),
            ),
          ),
          Expanded(
            child: _buildModeTab(
              label: 'Create Account',
              active: _mode == _AuthMode.signUp,
              onTap: () {
                HapticFeedback.selectionClick();
                context.push(RoutePaths.register);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: active ? MkColors.primaryInk : Colors.transparent,
          borderRadius: MkRadii.pillAll,
          boxShadow: active
              ? [
                  BoxShadow(
                    color: MkColors.primaryInk.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            label,
            style: MkTypography.label.copyWith(
              fontSize: 13,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active
                  ? MkColors.pureWhite
                  : MkColors.secondaryInk.withValues(alpha: 0.85),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(bool isDev) {
    final isSignUp = _mode == _AuthMode.signUp;
    const pebbleRadius = BorderRadius.only(
      topLeft: Radius.circular(42),
      topRight: Radius.circular(14),
      bottomLeft: Radius.circular(14),
      bottomRight: Radius.circular(42),
    );

    return ClipRRect(
      borderRadius: pebbleRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: MkColors.pureWhite.withValues(alpha: 0.86),
            borderRadius: pebbleRadius,
            border: Border.all(color: MkColors.pureWhite, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: MkColors.softViolet.withValues(alpha: 0.12),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isSignUp) ...[
                  _AuthGlassField(
                    label: 'Full Name',
                    hint: 'Ananya Rao',
                    controller: _nameController,
                    icon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.trim().length < 2) {
                        return 'Enter your full name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                _AuthGlassField(
                  label: 'Email Address',
                  hint: 'ananya@example.com',
                  controller: _emailController,
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty ||
                        !text.contains('@') ||
                        !text.contains('.')) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                if (isSignUp) ...[
                  _AuthGlassField(
                    label: 'Phone Number (Optional)',
                    hint: '+91 98765 43210',
                    controller: _phoneController,
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return null;
                      final digits = trimmed.replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 10) {
                        return 'Enter a valid 10-digit mobile number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                _AuthGlassField(
                  label: 'Password',
                  hint: '••••••••••',
                  controller: _passwordController,
                  icon: Icons.lock_outline_rounded,
                  obscureText: _obscurePassword,
                  textInputAction:
                      isSignUp ? TextInputAction.next : TextInputAction.done,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: MkColors.secondaryInk.withValues(alpha: 0.65),
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  validator: (v) {
                    if (v == null || v.length < 6) {
                      return 'Password must be at least 6 characters.';
                    }
                    return null;
                  },
                ),
                if (isSignUp) ...[
                  const SizedBox(height: 16),
                  _AuthGlassField(
                    label: 'Confirm Password',
                    hint: 'Re-enter password',
                    controller: _confirmController,
                    icon: Icons.lock_reset_rounded,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    suffix: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: MkColors.secondaryInk.withValues(alpha: 0.65),
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    validator: (v) {
                      if (v != _passwordController.text) {
                        return 'Passwords do not match.';
                      }
                      return null;
                    },
                  ),
                ],
                if (!isSignUp) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: MkPressScale(
                      onTap: _openForgotPasswordSheet,
                      child: Text(
                        'Forgot password?',
                        style: MkTypography.label.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: MkColors.royalViolet,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  MkPressScale(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _acceptTerms = !_acceptTerms);
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: _acceptTerms
                                ? MkColors.softViolet
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: _acceptTerms
                                  ? MkColors.softViolet
                                  : MkColors.secondaryInk
                                      .withValues(alpha: 0.4),
                              width: 2,
                            ),
                          ),
                          child: _acceptTerms
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: MkColors.pureWhite,
                                  size: 15,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'I agree to the Miss Karnataka Terms of Service and Privacy Policy.',
                            style: MkTypography.body.copyWith(
                              fontSize: 12,
                              color: MkColors.secondaryInk,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorText!,
                    style: MkTypography.caption.copyWith(
                      color: MkColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                MkPressScale(
                  onTap: _isSubmitting ? () {} : _submitEmail,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    height: 56,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color:
                          isSignUp ? MkColors.champagne : MkColors.softViolet,
                      borderRadius: MkRadii.pillAll,
                      boxShadow: [
                        BoxShadow(
                          color: (isSignUp
                                  ? MkColors.champagne
                                  : MkColors.softViolet)
                              .withValues(alpha: 0.38),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isSubmitting
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: isSignUp
                                    ? MkColors.primaryInk
                                    : MkColors.pureWhite,
                              ),
                            )
                          : Text(
                              isSignUp
                                  ? 'Create Contestant Account'
                                  : 'Sign In to Atelier',
                              style: MkTypography.label.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: isSignUp
                                    ? MkColors.primaryInk
                                    : MkColors.pureWhite,
                                letterSpacing: 0.4,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: Divider(color: MkColors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'OR CONTINUE WITH',
                        style: MkTypography.label.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: MkColors.secondaryInk.withValues(alpha: 0.65),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider(color: MkColors.border)),
                  ],
                ),
                const SizedBox(height: 16),
                if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) ...[
                  MkPressScale(
                    onTap: _isSubmitting ? () {} : _signInWithApple,
                    child: Container(
                      height: 50,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: MkColors.primaryInk,
                        borderRadius: MkRadii.pillAll,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.apple_rounded,
                            size: 20,
                            color: MkColors.pureWhite,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Continue with Apple',
                            style: MkTypography.label.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: MkColors.pureWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _quickAuthButton(
                  icon: Icons.g_mobiledata_rounded,
                  label: 'Continue with Google',
                  onTap: _isSubmitting ? () {} : _signInWithGoogle,
                ),
                const SizedBox(height: 12),
                // Row(
                //   children: [
                //     Expanded(
                //       child: _quickAuthButton(
                //         icon: Icons.person_add_outlined,
                //         label: 'Create Account',
                //         onTap: () => context.push(RoutePaths.register),
                //       ),
                //     ),
                //     const SizedBox(width: 12),
                //     Expanded(
                //       child: _quickAuthButton(
                //         icon: Icons.phone_iphone_rounded,
                //         label: 'Phone OTP',
                //         onTap: _openPhoneOtpSheet,
                //       ),
                //     ),
                //   ],
                // ),
                if (isDev) ...[
                  const SizedBox(height: 12),
                  _quickAuthButton(
                    icon: Icons.key_rounded,
                    label: 'ID Token (Dev)',
                    onTap: _openDevTokenSheet,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickAuthButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return MkPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: MkColors.canvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MkColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: MkColors.primaryInk, size: 19),
            const SizedBox(width: 8),
            Text(
              label,
              style: MkTypography.label.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: MkColors.primaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestEntry() {
    return Center(
      child: Column(
        children: [
          MkPressScale(
            onTap: () => context.go(RoutePaths.home),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: MkColors.pureWhite.withValues(alpha: 0.75),
                borderRadius: MkRadii.pillAll,
                border: Border.all(color: MkColors.pureWhite, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: MkColors.softViolet.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.explore_outlined,
                    color: MkColors.royalViolet,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Explore Miss Karnataka as Guest',
                    style: MkTypography.label.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: MkColors.royalViolet,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Protected pages like Portfolio & Profile require sign in.',
            textAlign: TextAlign.center,
            style: MkTypography.caption.copyWith(
              fontSize: 11.5,
              color: MkColors.secondaryInk.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stagger(int index, Widget child) {
    final delay = (index * 0.1).clamp(0.0, 0.6);
    final curved = CurvedAnimation(
      parent: _entryController,
      curve: Interval(delay, 1.0, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class _AuthGlassField extends StatelessWidget {
  const _AuthGlassField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.suffix,
    this.validator,
    this.maxLines = 1,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffix;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: MkTypography.label.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: MkColors.secondaryInk.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 7),
        Container(
          decoration: BoxDecoration(
            color: MkColors.pureWhite,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: MkColors.softViolet.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLines: maxLines,
            style: MkTypography.bodyMedium.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: MkColors.primaryInk,
            ),
            validator: validator,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: MkTypography.body.copyWith(
                fontSize: 13.5,
                color: MkColors.secondaryInk.withValues(alpha: 0.45),
              ),
              prefixIcon: Icon(icon, color: MkColors.softViolet, size: 20),
              suffixIcon: suffix,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: InputBorder.none,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: MkColors.softViolet.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: MkColors.liveCoral,
                  width: 1.4,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: MkColors.liveCoral,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordResetSheetBody extends StatefulWidget {
  const _PasswordResetSheetBody({
    required this.initialEmail,
    required this.onSend,
  });

  final String initialEmail;
  final Future<void> Function(String email) onSend;

  @override
  State<_PasswordResetSheetBody> createState() =>
      _PasswordResetSheetBodyState();
}

class _PasswordResetSheetBodyState extends State<_PasswordResetSheetBody> {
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
      MkDialogs.showSnackBar(context, 'Password reset email sent to $email.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Enter your registered email address and we will send a secure reset link.',
          style: MkTypography.body.copyWith(
            fontSize: 13,
            color: MkColors.secondaryInk,
          ),
        ),
        const SizedBox(height: 16),
        _AuthGlassField(
          label: 'Email Address',
          hint: 'ananya@example.com',
          controller: _ctrl,
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: MkTypography.caption.copyWith(color: MkColors.error),
          ),
        ],
        const SizedBox(height: 16),
        MkPressScale(
          onTap: _sending ? () {} : _submit,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: MkColors.primaryInk,
              borderRadius: MkRadii.pillAll,
            ),
            child: Center(
              child: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MkColors.pureWhite,
                      ),
                    )
                  : Text(
                      'Send Reset Link',
                      style: MkTypography.label.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: MkColors.pureWhite,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PhoneOtpSheetBody extends StatefulWidget {
  const _PhoneOtpSheetBody({
    required this.initialPhone,
    required this.onSendOtp,
    required this.onVerifyOtp,
    required this.onAuthenticated,
  });

  final String initialPhone;
  final Future<PhoneOtpChallenge> Function(String phone, int? resendToken)
      onSendOtp;
  final Future<void> Function(String verificationId, String smsCode)
      onVerifyOtp;
  final Future<void> Function() onAuthenticated;

  @override
  State<_PhoneOtpSheetBody> createState() => _PhoneOtpSheetBodyState();
}

class _PhoneOtpSheetBodyState extends State<_PhoneOtpSheetBody> {
  late final TextEditingController _phoneCtrl =
      TextEditingController(text: widget.initialPhone);
  final TextEditingController _otpCtrl = TextEditingController();

  PhoneOtpChallenge? _challenge;
  Timer? _resendTimer;
  int _resendSeconds = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  String _normalizedPhone() {
    final raw = _phoneCtrl.text.trim();
    if (raw.startsWith('+')) return raw;
    return '+91${raw.replaceAll(RegExp(r'\s+'), '')}';
  }

  void _startCooldown() {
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

  Future<void> _send({bool isResend = false}) async {
    final digits = _normalizedPhone().replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await widget.onSendOtp(
        _normalizedPhone(),
        isResend ? _challenge?.resendToken : null,
      );
      if (!mounted) return;
      if (res.autoVerifiedResult != null) {
        Navigator.of(context).pop();
        await widget.onAuthenticated();
        return;
      }
      setState(() => _challenge = res);
      _startCooldown();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_otpCtrl.text.trim().length < 6) {
      setState(() => _error = 'Enter the 6-digit SMS code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerifyOtp(
          _challenge!.verificationId, _otpCtrl.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop();
      await widget.onAuthenticated();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final otpSent = _challenge != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          otpSent
              ? 'Enter the 6-digit code sent to ${_challenge!.phoneNumber}.'
              : 'We will send a 6-digit verification code to your mobile number.',
          style: MkTypography.body.copyWith(
            fontSize: 13,
            color: MkColors.secondaryInk,
          ),
        ),
        const SizedBox(height: 16),
        if (!otpSent)
          _AuthGlassField(
            label: 'Mobile Number',
            hint: '+91 98765 43210',
            controller: _phoneCtrl,
            icon: Icons.phone_iphone_rounded,
            keyboardType: TextInputType.phone,
          )
        else ...[
          _AuthGlassField(
            label: 'Enter 6-Digit OTP',
            hint: '••••••',
            controller: _otpCtrl,
            icon: Icons.security_rounded,
            keyboardType: TextInputType.number,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: (_busy || _resendSeconds > 0)
                    ? null
                    : () => _send(isResend: true),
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
                          _otpCtrl.clear();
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
            style: MkTypography.caption.copyWith(color: MkColors.error),
          ),
        ],
        const SizedBox(height: 16),
        MkPressScale(
          onTap: _busy ? () {} : (otpSent ? _verify : () => _send()),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: otpSent ? MkColors.primaryInk : MkColors.softViolet,
              borderRadius: MkRadii.pillAll,
            ),
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MkColors.pureWhite,
                      ),
                    )
                  : Text(
                      otpSent ? 'Verify & Continue' : 'Send OTP',
                      style: MkTypography.label.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: MkColors.pureWhite,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BearerTokenSheetBody extends StatefulWidget {
  const _BearerTokenSheetBody({
    required this.onAuthenticate,
    required this.onAuthenticated,
  });

  final Future<void> Function(String token) onAuthenticate;
  final Future<void> Function() onAuthenticated;

  @override
  State<_BearerTokenSheetBody> createState() => _BearerTokenSheetBodyState();
}

class _BearerTokenSheetBodyState extends State<_BearerTokenSheetBody> {
  final TextEditingController _ctrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final token = _ctrl.text.trim();
    if (token.isEmpty) {
      setState(() => _error = 'Paste a valid Firebase Bearer token.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onAuthenticate(token);
      if (!mounted) return;
      Navigator.of(context).pop();
      await widget.onAuthenticated();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AuthGlassField(
          label: 'Firebase Bearer ID Token (Development)',
          hint: 'Paste valid Firebase JWT token',
          controller: _ctrl,
          icon: Icons.key_rounded,
          maxLines: 3,
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: MkTypography.caption.copyWith(color: MkColors.error),
          ),
        ],
        const SizedBox(height: 16),
        MkPressScale(
          onTap: _busy ? () {} : _submit,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: MkColors.primaryInk,
              borderRadius: MkRadii.pillAll,
            ),
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MkColors.pureWhite,
                      ),
                    )
                  : Text(
                      'Authenticate with Token',
                      style: MkTypography.label.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: MkColors.pureWhite,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MfaChallengeSheetBody extends StatefulWidget {
  const _MfaChallengeSheetBody({
    required this.session,
    required this.onSendOtp,
    required this.onCompleteMfa,
    required this.onAuthenticated,
  });

  final MfaChallengeSession session;
  final Future<PhoneOtpChallenge> Function(int? resendToken) onSendOtp;
  final Future<void> Function(
    String verificationId,
    String smsCode,
    dynamic autoCred,
  ) onCompleteMfa;
  final Future<void> Function() onAuthenticated;

  @override
  State<_MfaChallengeSheetBody> createState() => _MfaChallengeSheetBodyState();
}

class _MfaChallengeSheetBodyState extends State<_MfaChallengeSheetBody> {
  final TextEditingController _otpCtrl = TextEditingController();
  PhoneOtpChallenge? _otpChallenge;
  bool _busy = false;
  String? _error;
  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sendCode();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _resendSeconds <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  Future<void> _sendCode({bool isResend = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res =
          await widget.onSendOtp(isResend ? _otpChallenge?.resendToken : null);
      if (!mounted) return;
      if (res.autoVerifiedCredential != null) {
        await widget.onCompleteMfa('', '', res.autoVerifiedCredential);
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop();
        await widget.onAuthenticated();
        return;
      }
      setState(() {
        _otpChallenge = res;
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
    final challenge = _otpChallenge;
    final code = _otpCtrl.text.trim();
    if (challenge == null || code.length < 6) {
      setState(() => _error = 'Enter the 6-digit verification code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onCompleteMfa(challenge.verificationId, code, null);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await widget.onAuthenticated();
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
    final hintPhone = widget.session.hints.isNotEmpty
        ? widget.session.hints.first.phoneNumber
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          hintPhone != null && hintPhone.isNotEmpty
              ? 'Enter the 6-digit SMS security code sent to $hintPhone.'
              : 'Enter the 6-digit SMS security code sent to your enrolled phone.',
          style: MkTypography.body.copyWith(
            fontSize: 13,
            color: MkColors.secondaryInk,
          ),
        ),
        const SizedBox(height: 14),
        _AuthGlassField(
          label: '6-Digit SMS Verification Code',
          hint: '••••••',
          controller: _otpCtrl,
          icon: Icons.security_rounded,
          keyboardType: TextInputType.number,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: (_busy || _resendSeconds > 0)
                ? null
                : () => _sendCode(isResend: true),
            child: Text(
              _resendSeconds > 0
                  ? 'Resend code in ${_resendSeconds}s'
                  : 'Resend SMS code',
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(
            _error!,
            style: MkTypography.caption.copyWith(color: MkColors.error),
          ),
        ],
        const SizedBox(height: 14),
        MkPressScale(
          onTap: _busy ? () {} : _verify,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: MkColors.primaryInk,
              borderRadius: MkRadii.pillAll,
            ),
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MkColors.pureWhite,
                      ),
                    )
                  : Text(
                      'Verify & Sign In',
                      style: MkTypography.label.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: MkColors.pureWhite,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
