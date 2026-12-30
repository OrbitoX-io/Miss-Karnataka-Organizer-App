import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_service.dart';
import '../../../../core/authentication/phone_number_utils.dart';
import '../../../../core/authentication/registration_models.dart';
import '../../../../core/authentication/registration_repository.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_pastel_dialogs.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../payments/presentation/view_models/payments_view_model.dart';
import '../../../authentication/presentation/widgets/otp_pin_input.dart';
import '../../../authentication/presentation/widgets/phone_country_input.dart';
import '../view_models/profile_view_model.dart';

/// Production Personal Details screen bound to [profileViewModelProvider] and
/// [applicationViewModelProvider], with sticky frosted Save Changes bar.
class PersonalDetailsScreen extends ConsumerStatefulWidget {
  const PersonalDetailsScreen({super.key});

  @override
  ConsumerState<PersonalDetailsScreen> createState() =>
      _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends ConsumerState<PersonalDetailsScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          ref.read(authProvider).isAuthenticated &&
          ref.read(profileViewModelProvider) is InitialState) {
        ref.read(profileViewModelProvider.notifier).load();
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final profileState = ref.watch(profileViewModelProvider);
    final profile = profileState.dataOrNull;
    final app = ref.watch(applicationViewModelProvider).dataOrNull?.application;
    final account = profile?.account;

    if (!_initialized && account != null) {
      _nameCtrl.text =
          account.displayName ?? app?.preferredDisplayName ?? app?.fullName ?? '';
      _emailCtrl.text = account.email ?? '';
      _initialized = true;
    }
    final isEmailEditable = account != null && !account.emailVerified;

    final initialChar =
        (_nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : 'MK')
            .characters
            .first
            .toUpperCase();

    return MkScaffold(
      appBar: const MkAppBar(
        title: 'Personal Details',
        subtitle: 'Contestant Profile',
      ),
      safeTop: false,
      body: !auth.isAuthenticated
          ? const MkEmptyState(
              title: 'Profile Unavailable',
              message: 'Sign in to view and edit your personal details.',
            )
          : account == null
              ? switch (profileState) {
                  RecoverableErrorState(:final error) => MkErrorState(
                      title: 'Could Not Load Profile',
                      message: error.message,
                      requestId: error.requestId,
                      onRetry: () =>
                          ref.read(profileViewModelProvider.notifier).load(),
                    ),
                  _ => const MkDashboardSkeleton(),
                }
              : Stack(
              fit: StackFit.expand,
              children: [
                MkPageScroll(
                  bottomPadding: 112,
                  child: Column(
                    children: [
                      Center(
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: MkColors.deepRoyalPlum,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MkColors.champagne,
                              width: 2.5,
                            ),
                            boxShadow: MkShadows.pastelSoft,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initialChar,
                            style: MkTypography.serifDisplayFont(
                              fontSize: 36,
                              color: MkColors.champagne,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      MkGlassTextField(
                        label: 'Display Name',
                        controller: _nameCtrl,
                        hintText: 'Your contestant display name',
                        prefixIcon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 18),
                      MkGlassTextField(
                        label: 'Email Address',
                        controller: isEmailEditable ? _emailCtrl : null,
                        initialValue:
                            isEmailEditable ? null : (account.email ?? 'Not linked'),
                        hintText: 'contestant@example.com',
                        keyboardType: TextInputType.emailAddress,
                        enabled: isEmailEditable,
                        readOnly: !isEmailEditable,
                        helperText: isEmailEditable
                            ? 'Add your email to receive registration, payment receipt, and status emails.'
                            : 'Verified email address.',
                        prefixIcon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 18),
                      MkGlassTextField(
                        label: 'Phone Number',
                        initialValue: account.phoneNumber ?? 'Not linked',
                        enabled: false,
                        readOnly: true,
                        prefixIcon: Icons.phone_outlined,
                      ),
                      if (app != null) ...[
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: MkGlassTextField(
                                label: 'Date of Birth',
                                initialValue: app.dateOfBirth ?? 'Pending',
                                enabled: false,
                                readOnly: true,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: MkGlassTextField(
                                label: 'Contestant ID',
                                initialValue: app.contestantCode ?? 'Draft',
                                enabled: false,
                                readOnly: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ClipRRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          16,
                          24,
                          MediaQuery.paddingOf(context).bottom > 0
                              ? MediaQuery.paddingOf(context).bottom + 12
                              : 24,
                        ),
                        decoration: BoxDecoration(
                          color: MkColors.pureWhite.withValues(alpha: 0.86),
                          border: Border(
                            top: BorderSide(
                              color: MkColors.pureWhite.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                        child: MkPrimaryButton(
                          label: 'Save Changes',
                          isLoading: _saving,
                          onPressed: () async {
                            final trimmed = _nameCtrl.text.trim();
                            if (trimmed.length < 2) {
                              MkPastelToast.show(
                                context,
                                message: 'Enter at least 2 characters.',
                                accent: MkColors.liveCoral,
                              );
                              return;
                            }
                            final rawEmail = _emailCtrl.text.trim();
                            if (isEmailEditable &&
                                rawEmail.isNotEmpty &&
                                (!rawEmail.contains('@') ||
                                    !rawEmail.contains('.'))) {
                              MkPastelToast.show(
                                context,
                                message: 'Enter a valid email address.',
                                accent: MkColors.liveCoral,
                              );
                              return;
                            }
                            setState(() => _saving = true);
                            final emailToSave = isEmailEditable &&
                                    rawEmail.isNotEmpty &&
                                    rawEmail != (account.email ?? '')
                                ? rawEmail
                                : null;
                            final ok = await ref
                                .read(profileViewModelProvider.notifier)
                                .updateProfileDetails(
                                  displayName: trimmed,
                                  email: emailToSave,
                                );
                            if (ok) {
                              ref
                                  .read(authProvider.notifier)
                                  .updateProfileSnapshot(displayName: trimmed);
                            }
                            if (!context.mounted) return;
                            setState(() => _saving = false);
                            if (ok) {
                              MkPastelToast.show(
                                context,
                                message: emailToSave != null
                                    ? 'Profile and contact email saved.'
                                    : 'Display name saved.',
                                icon: Icons.check_circle_rounded,
                                accent: MkColors.success,
                              );
                              MkNavigation.popOrGo(
                                context,
                                fallbackPath: RoutePaths.profile,
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Production Security & App Lock screen backed by [profileViewModelProvider].
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  AuthStatusSnapshot? _authStatus;
  bool _loadingStatus = false;
  List<MfaFactorHint> _mfaFactors = const [];
  bool _mfaBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(authProvider).isAuthenticated) {
        if (ref.read(profileViewModelProvider) is InitialState) {
          ref.read(profileViewModelProvider.notifier).load();
        }
        _refreshAuthStatus();
        _refreshMfaFactors();
      }
    });
  }

  Future<void> _refreshMfaFactors() async {
    if (!ref.read(authGatewayProvider).isFirebaseAvailable) return;
    try {
      final factors =
          await ref.read(authProvider.notifier).getEnrolledMfaFactors();
      if (mounted) setState(() => _mfaFactors = factors);
    } catch (_) {}
  }

  void _openMfaEnrollSheet() {
    final initialPhone = _authStatus?.phoneNumber ??
        ref.read(authProvider).phoneNumber ??
        ref.read(profileViewModelProvider).dataOrNull?.account.phoneNumber;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _SecuritySmsMfaEnrollSheet(
        initialPhone: initialPhone,
        onSendOtp: (e164, resendToken) => ref
            .read(authProvider.notifier)
            .sendMfaEnrollmentOtp(phoneNumber: e164, resendToken: resendToken),
        onEnroll: (challenge, smsCode) async {
          await ref.read(authProvider.notifier).enrollSmsMfa(
                verificationId: challenge.verificationId,
                smsCode: smsCode,
                autoVerifiedCredential: challenge.autoVerifiedCredential,
              );
          await _refreshMfaFactors();
        },
      ),
    );
  }

  Future<void> _disableSmsMfa(MfaFactorHint factor) async {
    final confirmed = await MkPastelDialog.confirm(
      context,
      title: 'Disable SMS Two-Factor Auth?',
      message:
          'Removing ${factor.phoneNumber ?? "your enrolled phone"} will disable SMS verification on future sign-ins.',
      confirmLabel: 'Disable 2FA',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _mfaBusy = true);
    try {
      await ref.read(authProvider.notifier).unenrollMfaFactor(factor.uid);
      await _refreshMfaFactors();
      if (mounted) {
        MkPastelToast.show(
          context,
          message: 'SMS two-factor authentication disabled.',
        );
      }
    } catch (e) {
      if (mounted) {
        MkPastelToast.show(
          context,
          message: e.toString().replaceFirst('Bad state: ', ''),
          accent: MkColors.error,
        );
      }
    } finally {
      if (mounted) setState(() => _mfaBusy = false);
    }
  }

  Future<void> _refreshAuthStatus() async {
    setState(() => _loadingStatus = true);
    try {
      final status =
          await ref.read(registrationRepositoryProvider).getAuthStatus();
      if (!mounted) return;
      ref.read(authProvider.notifier).applyAuthStatus(status);
      setState(() {
        _authStatus = status;
        _loadingStatus = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStatus = false);
    }
  }

  void _openEmailVerifySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _SecurityEmailVerifySheet(
        initialEmail: _authStatus?.email ??
            ref.read(profileViewModelProvider).dataOrNull?.account.email,
        onRequestOtp: (email) => ref
            .read(registrationRepositoryProvider)
            .requestMyEmailOtp(email: email),
        onVerifyOtp: (email, challengeId, code) async {
          final status = await ref
              .read(registrationRepositoryProvider)
              .verifyMyEmailOtp(
                email: email,
                challengeId: challengeId,
                code: code,
              );
          ref.read(authProvider.notifier).applyAuthStatus(status);
          if (mounted) setState(() => _authStatus = status);
          await ref.read(profileViewModelProvider.notifier).load();
        },
      ),
    );
  }

  void _openPhoneVerifySheet({required bool isChange}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _SecurityPhoneVerifySheet(
        isChange: isChange,
        onSendOtp: (e164, resendToken) => ref
            .read(authProvider.notifier)
            .requestPhoneOtpForLinking(
              phoneNumber: e164,
              resendToken: resendToken,
            ),
        onConfirmCredential: (challenge, smsCode) async {
          if (isChange) {
            await ref.read(authProvider.notifier).updateVerifiedPhone(
                  verificationId: challenge.verificationId,
                  smsCode: smsCode,
                );
          } else {
            await ref.read(authProvider.notifier).linkVerifiedPhone(
                  verificationId: challenge.verificationId,
                  smsCode: smsCode,
                );
          }
          final status = await ref
              .read(registrationRepositoryProvider)
              .syncVerifiedPhone();
          ref.read(authProvider.notifier).applyAuthStatus(status);
          if (mounted) setState(() => _authStatus = status);
          await ref.read(profileViewModelProvider.notifier).load();
        },
        onAutoVerified: (cred) async {
          if (isChange) {
            await ref
                .read(authProvider.notifier)
                .updatePhoneCredentialDirect(cred);
          } else {
            await ref
                .read(authProvider.notifier)
                .linkPhoneCredentialDirect(cred);
          }
          final status = await ref
              .read(registrationRepositoryProvider)
              .syncVerifiedPhone();
          ref.read(authProvider.notifier).applyAuthStatus(status);
          if (mounted) setState(() => _authStatus = status);
          await ref.read(profileViewModelProvider.notifier).load();
        },
      ),
    );
  }

  String _providerLabel(String providerId) => switch (providerId) {
        'password' => 'Email & Password',
        'google.com' => 'Google',
        'apple.com' => 'Apple',
        'phone' => 'Phone SMS',
        _ => providerId,
      };

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final profileState = ref.watch(profileViewModelProvider);
    final data = profileState.dataOrNull;
    final notifier = ref.read(profileViewModelProvider.notifier);

    return MkScaffold(
      appBar: const MkAppBar(
        title: 'Security',
        subtitle: 'Authentication & Lock',
      ),
      safeTop: false,
      body: !auth.isAuthenticated
          ? const MkEmptyState(
              title: 'Security Unavailable',
              message: 'Sign in to configure device security.',
            )
          : data == null
              ? switch (profileState) {
                  RecoverableErrorState(:final error) => MkErrorState(
                      title: 'Could Not Load Security',
                      message: error.message,
                      requestId: error.requestId,
                      onRetry: () =>
                          ref.read(profileViewModelProvider.notifier).load(),
                    ),
                  _ => const MkDashboardSkeleton(),
                }
              : MkPageScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkGlassSurface(
                    variant: MkGlassVariant.pastelFrosted,
                    enableBlur: false,
                    borderRadius: BorderRadius.circular(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'ACCOUNT VERIFICATION',
                                style: MkTypography.eyebrow,
                              ),
                            ),
                            if (_loadingStatus)
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.mail_outline_rounded,
                              size: 20,
                              color: MkColors.royalViolet,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Email',
                                    style: MkTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    PhoneNumberUtils.maskEmail(
                                      _authStatus?.email ??
                                          data.account.email ??
                                          'Not added',
                                    ),
                                    style: MkTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            MkStatusBadge(
                              label: (_authStatus?.emailVerified ??
                                      data.account.emailVerified)
                                  ? 'VERIFIED'
                                  : 'UNVERIFIED',
                              tone: (_authStatus?.emailVerified ??
                                      data.account.emailVerified)
                                  ? MkBadgeTone.success
                                  : MkBadgeTone.warning,
                            ),
                          ],
                        ),
                        const Divider(height: 22, color: MkColors.border),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_iphone_rounded,
                              size: 20,
                              color: MkColors.royalViolet,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Phone',
                                    style: MkTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    PhoneNumberUtils.maskPhone(
                                      _authStatus?.phoneNumber ??
                                          data.account.phoneNumber ??
                                          'Not linked',
                                    ),
                                    style: MkTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            MkStatusBadge(
                              label: (_authStatus?.phoneVerified ??
                                      data.account.phoneVerified)
                                  ? 'VERIFIED'
                                  : 'NOT VERIFIED',
                              tone: (_authStatus?.phoneVerified ??
                                      data.account.phoneVerified)
                                  ? MkBadgeTone.success
                                  : MkBadgeTone.warning,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (!(_authStatus?.emailVerified ??
                            data.account.emailVerified)) ...[
                          MkPrimaryButton(
                            label: 'Verify Email',
                            icon: Icons.mark_email_read_outlined,
                            onPressed: _openEmailVerifySheet,
                          ),
                          const SizedBox(height: 10),
                        ],
                        MkSecondaryButton(
                          label: (_authStatus?.phoneVerified ??
                                  data.account.phoneVerified)
                              ? 'Change Phone'
                              : ((_authStatus?.phoneNumber ??
                                          data.account.phoneNumber ??
                                          '')
                                      .isEmpty
                                  ? 'Add Phone Number'
                                  : 'Verify Phone'),
                          icon: Icons.sms_outlined,
                          onPressed: () => _openPhoneVerifySheet(
                            isChange: _authStatus?.phoneVerified ??
                                data.account.phoneVerified,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              'KYC Eligibility',
                              style: MkTypography.caption.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            MkStatusBadge(
                              label: ((_authStatus?.emailVerified ??
                                          data.account.emailVerified) &&
                                      (_authStatus?.phoneVerified ??
                                          data.account.phoneVerified))
                                  ? 'ELIGIBLE'
                                  : 'LOCKED',
                              tone: ((_authStatus?.emailVerified ??
                                          data.account.emailVerified) &&
                                      (_authStatus?.phoneVerified ??
                                          data.account.phoneVerified))
                                  ? MkBadgeTone.success
                                  : MkBadgeTone.warning,
                            ),
                          ],
                        ),
                        if ((_authStatus?.providers ?? auth.providers)
                            .isNotEmpty) ...[
                          const Divider(height: 22, color: MkColors.border),
                          Text(
                            'LINKED SIGN-IN METHODS',
                            style: MkTypography.eyebrow,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (_authStatus?.providers ?? auth.providers)
                                .map(
                                  (p) => MkStatusBadge(
                                    label: _providerLabel(p).toUpperCase(),
                                    tone: MkBadgeTone.plum,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkGlassSurface(
                    variant: MkGlassVariant.pastelFrosted,
                    enableBlur: false,
                    borderRadius: BorderRadius.circular(24),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                MkColors.pearlLavender.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.security_rounded,
                            color: MkColors.softViolet,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Biometric App Lock',
                                style: MkTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                data.biometricSupported
                                    ? 'Require Face ID or fingerprint when reopening the app.'
                                    : 'Biometric authentication is not enrolled on this device.',
                                style: MkTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: data.biometricEnabled,
                          activeThumbColor: MkColors.primaryPlum,
                          onChanged: data.biometricSupported
                              ? notifier.toggleBiometrics
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (ref.read(authGatewayProvider).isFirebaseAvailable) ...[
                    const SizedBox(height: MkSpacing.md),
                    MkGlassSurface(
                      variant: MkGlassVariant.pastelFrosted,
                      borderRadius: BorderRadius.circular(24),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: MkColors.pearlLavender
                                  .withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.sms_outlined,
                              color: MkColors.softViolet,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SMS Two-Factor Auth (MFA)',
                                  style: MkTypography.cardTitle,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _mfaFactors.isNotEmpty
                                      ? 'Active on ${_mfaFactors.first.phoneNumber ?? "enrolled mobile"}'
                                      : 'Optional extra SMS code check when signing in with email, Google, or Apple.',
                                  style: MkTypography.caption,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_mfaFactors.isNotEmpty)
                            TextButton(
                              onPressed: _mfaBusy
                                  ? null
                                  : () => _disableSmsMfa(_mfaFactors.first),
                              child: const Text('Disable'),
                            )
                          else
                            TextButton(
                              onPressed: _mfaBusy ? null : _openMfaEnrollSheet,
                              child: const Text('Enable'),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: MkSpacing.md),
                  MkGlassSurface(
                    variant: MkGlassVariant.pastelFrosted,
                    borderRadius: BorderRadius.circular(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SESSION TRUST', style: MkTypography.eyebrow),
                        const SizedBox(height: 8),
                        Text(
                          'Passwordless & Firebase-verified session',
                          style: MkTypography.cardTitle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Your session uses verified Firebase App Check tokens and encrypted local storage. Identity documents remain strictly in volatile memory.',
                          style: MkTypography.body.copyWith(
                            color: MkColors.secondaryInk,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Production Payment History screen reading [paymentsViewModelProvider],
/// [applicationViewModelProvider], and [homeViewModelProvider].
class PaymentHistoryScreen extends ConsumerWidget {
  const PaymentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payData = ref.watch(paymentsViewModelProvider).dataOrNull;
    final edition = ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;
    final app = ref.watch(applicationViewModelProvider).dataOrNull?.application;

    final status = payData?.status;
    final isFree = (payData?.authoritativeAmountPaise ??
            edition?.activeFeeTotalPaise) ==
        0;
    final hasSubmittedFree = app?.isSubmitted == true && isFree;

    return MkScaffold(
      appBar: const MkAppBar(
        title: 'Payment History',
        subtitle: 'Transactions & Receipts',
      ),
      safeTop: false,
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (status == null && !hasSubmittedFree)
              MkEmptyState(
                title: 'No Completed Transactions',
                message: isFree
                    ? 'This edition has ₹0 waived registration entry.'
                    : 'Your registration payment receipt will appear here once processed.',
                icon: Icons.receipt_long_outlined,
                actionLabel:
                    app?.isPaymentRequired == true ? 'Complete Payment' : null,
                onAction: app?.isPaymentRequired == true
                    ? () => context.push(RoutePaths.payment)
                    : null,
              )
            else ...[
              if (status != null)
                _ReceiptTile(
                  title: edition?.title ?? 'Registration Fee',
                  subtitle:
                      '${status.id} · ${status.providerOrderId}',
                  amount: NumberFormat.currency(
                    locale: 'en_IN',
                    symbol: '₹',
                    decimalDigits: status.amountPaise % 100 == 0 ? 0 : 2,
                  ).format(status.amountPaise / 100.0),
                  status: status.state,
                  isSuccess: status.isCaptured,
                )
              else if (hasSubmittedFree)
                _ReceiptTile(
                  title: '${edition?.title ?? 'Registration'} (Waived)',
                  subtitle: app!.contestantCode ?? app.id,
                  amount: '₹0',
                  status: 'CONFIRMED',
                  isSuccess: true,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.status,
    required this.isSuccess,
  });

  final String title;
  final String subtitle;
  final String amount;
  final String status;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      blurSigma: 14,
      borderRadius: BorderRadius.circular(22),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSuccess ? MkColors.successPale : MkColors.warningPale,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_rounded,
              color: isSuccess ? MkColors.success : MkColors.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: MkTypography.cardTitle),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: MkTypography.cardTitle.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 4),
              MkStatusBadge(
                label: status,
                tone: isSuccess ? MkBadgeTone.success : MkBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Production App Settings screen with language switcher and DPDP account erasure request.
class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          ref.read(authProvider).isAuthenticated &&
          ref.read(profileViewModelProvider) is InitialState) {
        ref.read(profileViewModelProvider.notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);
    final profile = ref.watch(profileViewModelProvider).dataOrNull;

    return MkScaffold(
      appBar: const MkAppBar(
        title: 'Settings',
        subtitle: 'Preferences & Privacy',
      ),
      safeTop: false,
      body: MkPageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MkGlassSurface(
              variant: MkGlassVariant.pastelFrosted,
              enableBlur: true,
              blurSigma: 14,
              borderRadius: BorderRadius.circular(24),
              child: Row(
                children: [
                  const Icon(Icons.translate_rounded, color: MkColors.softViolet),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('App Language', style: MkTypography.cardTitle),
                        Text(
                          language == AppLanguage.kn
                              ? 'ಕನ್ನಡ (Kannada)'
                              : 'English',
                          style: MkTypography.caption,
                        ),
                      ],
                    ),
                  ),
                  SegmentedButton<AppLanguage>(
                    segments: const [
                      ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                      ButtonSegment(
                        value: AppLanguage.kn,
                        label: Text('ಕನ್ನಡ'),
                      ),
                    ],
                    selected: {language},
                    onSelectionChanged: (set) {
                      ref.read(appLanguageProvider.notifier).state = set.first;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: MkSpacing.md),
            MkSecondaryButton(
              label: 'Errors & System Diagnostics',
              icon: Icons.bug_report_outlined,
              onPressed: () => GoRouter.of(context).push(RoutePaths.issues),
            ),
            if (profile != null) ...[
              const SizedBox(height: MkSpacing.lg),
              MkSecondaryButton(
                label: 'Request Account Deletion (DPDP)',
                icon: Icons.delete_outline_rounded,
                onPressed: () async {
                  final confirmed = await MkPastelDialog.confirm(
                    context,
                    title: 'Delete Account?',
                    message:
                        'Submit a DPDP Act account erasure request? Organizers will process permanent deletion of your profile and portfolio.',
                    confirmLabel: 'Submit Request',
                    destructive: true,
                  );
                  if (!confirmed || !context.mounted) return;
                  final ok = await ref
                      .read(profileViewModelProvider.notifier)
                      .submitPrivacyRequest(
                        requestType: 'DELETION',
                        reason: 'Requested from app settings',
                      );
                  if (context.mounted) {
                    MkPastelToast.show(
                      context,
                      message: ok
                          ? 'Account deletion request submitted.'
                          : 'Could not submit request.',
                      accent: ok ? MkColors.success : MkColors.liveCoral,
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SecurityEmailVerifySheet extends StatefulWidget {
  const _SecurityEmailVerifySheet({
    this.initialEmail,
    required this.onRequestOtp,
    required this.onVerifyOtp,
  });

  final String? initialEmail;
  final Future<EmailOtpChallenge> Function(String email) onRequestOtp;
  final Future<void> Function(String email, String challengeId, String code)
      onVerifyOtp;

  @override
  State<_SecurityEmailVerifySheet> createState() =>
      _SecurityEmailVerifySheetState();
}

class _SecurityEmailVerifySheetState extends State<_SecurityEmailVerifySheet> {
  late final TextEditingController _emailCtrl =
      TextEditingController(text: widget.initialEmail ?? '');
  EmailOtpChallenge? _challenge;
  String _otpCode = '';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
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
    if (_otpCode.length != 6 || _challenge == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerifyOtp(
        _challenge!.email,
        _challenge!.challengeId,
        _otpCode,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      MkPastelToast.show(
        context,
        message: 'Email address verified successfully.',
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
                : 'We will send a 6-digit numeric verification code to confirm ownership.',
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
          else
            OtpPinInput(
              enabled: !_busy,
              hasError: _error != null,
              onChanged: (v) => setState(() => _otpCode = v),
              onCompleted: (_) => _verify(),
            ),
          if (_error != null) ...[
            const SizedBox(height: 10),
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
            label: otpSent ? 'Verify & Save Email' : 'Send Email OTP',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : otpSent
                    ? (_otpCode.length == 6 ? _verify : null)
                    : _send,
          ),
        ],
      ),
    );
  }
}

class _SecurityPhoneVerifySheet extends StatefulWidget {
  const _SecurityPhoneVerifySheet({
    required this.isChange,
    required this.onSendOtp,
    required this.onConfirmCredential,
    required this.onAutoVerified,
  });

  final bool isChange;
  final Future<PhoneOtpChallenge> Function(String e164, int? resendToken)
      onSendOtp;
  final Future<void> Function(PhoneOtpChallenge challenge, String smsCode)
      onConfirmCredential;
  final Future<void> Function(dynamic credential) onAutoVerified;

  @override
  State<_SecurityPhoneVerifySheet> createState() =>
      _SecurityPhoneVerifySheetState();
}

class _SecurityPhoneVerifySheetState extends State<_SecurityPhoneVerifySheet> {
  final _phoneCtrl = TextEditingController();
  CountryDialCode _country = CountryDialCode.india;
  PhoneOtpChallenge? _challenge;
  String _otpCode = '';
  bool _busy = false;
  String? _phoneError;
  String? _error;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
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
      final challenge = await widget.onSendOtp(e164, _challenge?.resendToken);
      if (!mounted) return;
      if (challenge.autoVerifiedCredential != null) {
        await widget.onAutoVerified(challenge.autoVerifiedCredential);
        if (!mounted) return;
        Navigator.of(context).pop();
        MkPastelToast.show(
          context,
          message: 'Phone number verified successfully.',
          accent: MkColors.success,
        );
        return;
      }
      setState(() {
        _challenge = challenge;
        _busy = false;
      });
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
    if (_otpCode.length != 6 || _challenge == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onConfirmCredential(_challenge!, _otpCode);
      if (!mounted) return;
      Navigator.of(context).pop();
      MkPastelToast.show(
        context,
        message: widget.isChange
            ? 'Phone number updated and verified.'
            : 'Phone number verified successfully.',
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
          Text(
            widget.isChange ? 'Change Mobile Number' : 'Verify Mobile Number',
            style: MkTypography.cardTitle,
          ),
          const SizedBox(height: 6),
          Text(
            otpSent
                ? 'Enter the 6-digit SMS code sent to ${PhoneNumberUtils.maskPhone(_challenge!.phoneNumber)}.'
                : 'We will send a 6-digit SMS verification code to confirm ownership.',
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
          else
            OtpPinInput(
              enabled: !_busy,
              hasError: _error != null,
              onChanged: (v) => setState(() => _otpCode = v),
              onCompleted: (_) => _verify(),
            ),
          if (_error != null) ...[
            const SizedBox(height: 10),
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
            label: otpSent ? 'Verify & Save Phone' : 'Send Verification Code',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : otpSent
                    ? (_otpCode.length == 6 ? _verify : null)
                    : _send,
          ),
        ],
      ),
    );
  }
}

class _SecuritySmsMfaEnrollSheet extends StatefulWidget {
  const _SecuritySmsMfaEnrollSheet({
    this.initialPhone,
    required this.onSendOtp,
    required this.onEnroll,
  });

  final String? initialPhone;
  final Future<PhoneOtpChallenge> Function(String e164, int? resendToken)
      onSendOtp;
  final Future<void> Function(PhoneOtpChallenge challenge, String smsCode)
      onEnroll;

  @override
  State<_SecuritySmsMfaEnrollSheet> createState() =>
      _SecuritySmsMfaEnrollSheetState();
}

class _SecuritySmsMfaEnrollSheetState extends State<_SecuritySmsMfaEnrollSheet> {
  final _phoneCtrl = TextEditingController();
  CountryDialCode _country = CountryDialCode.india;
  PhoneOtpChallenge? _challenge;
  String _otpCode = '';
  bool _busy = false;
  String? _phoneError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final raw = widget.initialPhone?.trim() ?? '';
    if (raw.isNotEmpty) {
      final local = raw.startsWith('+91') ? raw.substring(3) : raw;
      _phoneCtrl.text = local;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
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
      final challenge = await widget.onSendOtp(e164, _challenge?.resendToken);
      if (!mounted) return;
      if (challenge.autoVerifiedCredential != null) {
        await widget.onEnroll(challenge, '');
        if (!mounted) return;
        Navigator.of(context).pop();
        MkPastelToast.show(
          context,
          message: 'SMS two-factor authentication enabled.',
          accent: MkColors.success,
        );
        return;
      }
      setState(() {
        _challenge = challenge;
        _busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _confirm() async {
    if (_otpCode.length != 6 || _challenge == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onEnroll(_challenge!, _otpCode);
      if (!mounted) return;
      Navigator.of(context).pop();
      MkPastelToast.show(
        context,
        message: 'SMS two-factor authentication enabled.',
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
          Text(
            'Enable SMS Two-Factor Auth',
            style: MkTypography.cardTitle,
          ),
          const SizedBox(height: 6),
          Text(
            otpSent
                ? 'Enter the 6-digit SMS code sent to ${PhoneNumberUtils.maskPhone(_challenge!.phoneNumber)}.'
                : 'Enroll a mobile number to receive a 6-digit verification code on future logins.',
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
          else
            OtpPinInput(
              enabled: !_busy,
              hasError: _error != null,
              onChanged: (v) => setState(() => _otpCode = v),
              onCompleted: (_) => _confirm(),
            ),
          if (_error != null) ...[
            const SizedBox(height: 10),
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
            label: otpSent ? 'Confirm & Enable 2FA' : 'Send SMS Code',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : otpSent
                    ? (_otpCode.length == 6 ? _confirm : null)
                    : _send,
          ),
        ],
      ),
    );
  }
}
