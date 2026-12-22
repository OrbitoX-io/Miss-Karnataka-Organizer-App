import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/authentication/registration_repository.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../view_models/registration_view_model.dart';
import '../widgets/phone_country_input.dart';

/// Path A — Screen A1: Create Your Account (Name + Email + Phone).
/// Sends mandatory numeric email OTP only after all inputs validate.
class EmailRegistrationScreen extends ConsumerStatefulWidget {
  const EmailRegistrationScreen({super.key});

  @override
  ConsumerState<EmailRegistrationScreen> createState() =>
      _EmailRegistrationScreenState();
}

class _EmailRegistrationScreenState
    extends ConsumerState<EmailRegistrationScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  CountryDialCode _country = CountryDialCode.india;
  bool _acceptTerms = true;
  bool _socialBusy = false;
  String? _socialError;
  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _termsError;

  @override
  void initState() {
    super.initState();
    final current = ref.read(registrationViewModelProvider);
    _nameCtrl.text = current.fullName;
    _emailCtrl.text = current.email;
    _phoneCtrl.text = current.rawPhone;
    _country = current.country;
    _acceptTerms = current.acceptTerms;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phoneErr = PhoneNumberUtils.validate(
      rawInput: _phoneCtrl.text,
      country: _country,
    );

    setState(() {
      _nameError = name.length < 2 ? 'Enter your full name.' : null;
      _emailError = (email.isEmpty ||
              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email))
          ? 'Enter a valid email address.'
          : null;
      _phoneError = phoneErr;
      _termsError = _acceptTerms
          ? null
          : 'Please accept the Terms & Privacy Policy to continue.';
    });

    return _nameError == null &&
        _emailError == null &&
        _phoneError == null &&
        _termsError == null;
  }

  Future<void> _handleSocialSignUp({required bool isApple}) async {
    if (_socialBusy || ref.read(registrationViewModelProvider).isBusy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _socialBusy = true;
      _socialError = null;
    });
    HapticFeedback.mediumImpact();
    try {
      if (isApple) {
        await ref.read(authProvider.notifier).signInWithApple();
      } else {
        await ref.read(authProvider.notifier).signInWithGoogle();
      }

      bool phoneVerified = false;
      try {
        final status =
            await ref.read(registrationRepositoryProvider).getAuthStatus();
        ref.read(authProvider.notifier).applyAuthStatus(status);
        phoneVerified = status.phoneVerified;
      } catch (_) {}

      if (!mounted) return;
      if (phoneVerified) {
        await SessionSyncCoordinator.syncAuthenticatedSession(
          ref,
          isMounted: () => mounted,
          registerPush: false,
        );
        if (mounted) context.go(RoutePaths.home);
      } else {
        context.go(RoutePaths.socialOnboarding);
      }
    } catch (err) {
      if (mounted) {
        final msg = err.toString().replaceFirst('Bad state: ', '');
        if (!msg.toLowerCase().contains('cancelled')) {
          setState(() => _socialError = msg);
        }
      }
    } finally {
      if (mounted) setState(() => _socialBusy = false);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final ok = await ref
        .read(registrationViewModelProvider.notifier)
        .submitDetailsAndRequestEmailOtp(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          rawPhone: _phoneCtrl.text.trim(),
          country: _country,
          acceptTerms: _acceptTerms,
        );
    if (!mounted) return;
    if (ok) {
      context.push(RoutePaths.registerVerify);
    }
  }

  @override
  Widget build(BuildContext context) {
    final regState = ref.watch(registrationViewModelProvider);

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'Create Account',
        subtitle: 'Step 1 of 3 · Contact Details',
      ),
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'STEP 1 · EMAIL REGISTRATION',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.royalViolet,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tell us about you',
              style: MkTypography.heroDisplay.copyWith(
                fontSize: 30,
                color: MkColors.primaryInk,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We will verify your email address with a 6-digit code. You can verify your phone number right after or complete it later in Account & Security.',
              style: MkTypography.body.copyWith(
                color: MkColors.secondaryInk,
                height: 1.45,
              ),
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
                  MkGlassTextField(
                    label: 'Full Name',
                    hintText: 'Ananya Rao',
                    controller: _nameCtrl,
                    prefixIcon: Icons.person_outline_rounded,
                    errorText: _nameError,
                  ),
                  const SizedBox(height: 18),
                  MkGlassTextField(
                    label: 'Email Address',
                    hintText: 'ananya@example.com',
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.mail_outline_rounded,
                    errorText: _emailError,
                    // helperText: 'Required — we will send a 6-digit OTP here.',
                  ),
                  const SizedBox(height: 18),
                  PhoneCountryInput(
                    controller: _phoneCtrl,
                    selectedCountry: _country,
                    onCountryChanged: (c) => setState(() => _country = c),
                    errorText: _phoneError,
                    helperText:
                        'Optional to verify now — you can also verify later.',
                    onSubmitted: _submit,
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() {
                      _acceptTerms = !_acceptTerms;
                      if (_acceptTerms) _termsError = null;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: _acceptTerms,
                            activeColor: MkColors.royalViolet,
                            onChanged: (v) => setState(() {
                              _acceptTerms = v ?? false;
                              if (_acceptTerms) _termsError = null;
                            }),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                'I agree to the Miss Karnataka Terms of Service and Privacy Policy, including receiving email/SMS verification codes.',
                                style: MkTypography.caption.copyWith(
                                  color: MkColors.secondaryInk,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_termsError != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, top: 4),
                      child: Text(
                        _termsError!,
                        style: MkTypography.caption.copyWith(
                          color: MkColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (regState.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      regState.errorMessage!,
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
              label: 'Continue',
              icon: Icons.arrow_forward_rounded,
              isLoading: regState.isBusy,
              onPressed: regState.isBusy || _socialBusy ? null : _submit,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(child: Divider(color: MkColors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'OR SIGN UP WITH',
                    style: MkTypography.label.copyWith(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: MkColors.secondaryInk.withValues(alpha: 0.72),
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: MkColors.border)),
              ],
            ),
            const SizedBox(height: 16),
            if (_socialError != null) ...[
              Text(
                _socialError!,
                style: MkTypography.caption.copyWith(
                  color: MkColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
            ],
            MkSecondaryButton(
              label: 'Continue with Google',
              icon: Icons.g_mobiledata_rounded,
              onPressed: regState.isBusy || _socialBusy
                  ? null
                  : () => _handleSocialSignUp(isApple: false),
            ),
            if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) ...[
              const SizedBox(height: 10),
              MkPrimaryButton(
                label: 'Continue with Apple',
                icon: Icons.apple_rounded,
                isLoading: _socialBusy,
                onPressed: regState.isBusy || _socialBusy
                    ? null
                    : () => _handleSocialSignUp(isApple: true),
              ),
            ],
            const SizedBox(height: MkSpacing.sm),
            Center(
              child: TextButton(
                onPressed: () => context.go(RoutePaths.auth),
                child: Text(
                  'Already have an account? Sign In',
                  style: MkTypography.label.copyWith(
                    color: MkColors.royalViolet,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
