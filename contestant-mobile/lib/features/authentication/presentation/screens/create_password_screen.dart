import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/registration_models.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_pastel_dialogs.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../view_models/registration_view_model.dart';
import '../widgets/password_strength_meter.dart';

/// Path A — Screen A4: Create Password.
/// Shown strictly after Email OTP is verified and Phone is verified or deferred.
class CreatePasswordScreen extends ConsumerStatefulWidget {
  const CreatePasswordScreen({super.key});

  @override
  ConsumerState<CreatePasswordScreen> createState() =>
      _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends ConsumerState<CreatePasswordScreen> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final pwd = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;
    final policy = PasswordPolicyResult.evaluate(pwd);

    setState(() {
      _passwordError =
          policy.meetsPolicy ? null : 'Password must be at least 8 characters.';
      _confirmError = confirm != pwd ? 'Passwords do not match.' : null;
    });

    if (_passwordError != null || _confirmError != null) {
      HapticFeedback.heavyImpact();
      return;
    }

    HapticFeedback.mediumImpact();
    final notifier = ref.read(registrationViewModelProvider.notifier);
    final ok = await notifier.completeRegistration(password: pwd);
    if (!mounted) return;
    if (!ok) return;

    final warning = ref.read(registrationViewModelProvider).phoneLinkWarning;
    await SessionSyncCoordinator.syncAuthenticatedSession(
      ref,
      isMounted: () => mounted,
      registerPush: false,
    );
    if (!mounted) return;

    notifier.reset();
    if (warning != null && warning.isNotEmpty) {
      MkPastelToast.show(
        context,
        message: warning,
        accent: MkColors.warning,
      );
    } else {
      MkPastelToast.show(
        context,
        message: 'Welcome to Miss Karnataka! Your account is ready.',
        icon: Icons.check_circle_rounded,
        accent: MkColors.success,
      );
    }
    context.go(RoutePaths.home);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registrationViewModelProvider);

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'Create Password',
        subtitle: 'Step 3 of 3 · Account Security',
      ),
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'STEP 3 · SET PASSWORD',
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
              'Your email is verified. Choose a password with at least 8 characters to finish creating your contestant account.',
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
                  MkGlassTextField(
                    label: 'Create Password',
                    hintText: 'At least 8 characters',
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    prefixIcon: Icons.lock_outline_rounded,
                    errorText: _passwordError,
                    onChanged: (_) => setState(() {}),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: MkColors.secondaryInk,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  const SizedBox(height: 14),
                  PasswordStrengthMeter(password: _passwordCtrl.text),
                  const SizedBox(height: 18),
                  MkGlassTextField(
                    label: 'Confirm Password',
                    hintText: 'Re-enter your password',
                    controller: _confirmCtrl,
                    obscureText: _obscureConfirm,
                    prefixIcon: Icons.lock_reset_rounded,
                    errorText: _confirmError,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: MkColors.secondaryInk,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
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
                ],
              ),
            ),
            const SizedBox(height: MkSpacing.lg),
            MkPrimaryButton(
              label: 'Create Account',
              icon: Icons.check_circle_outline_rounded,
              isLoading: state.isBusy,
              onPressed: state.isBusy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
