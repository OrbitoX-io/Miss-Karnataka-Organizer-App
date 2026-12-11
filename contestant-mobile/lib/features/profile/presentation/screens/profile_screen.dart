import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../identity_profile/data/models/identity_profile_models.dart';
import '../../../identity_profile/presentation/view_models/identity_profile_view_model.dart';
import '../../../identity_profile/presentation/widgets/government_id_card.dart';
import '../../../notifications/presentation/view_models/notifications_view_model.dart';
import '../view_models/profile_view_model.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authProvider).isAuthenticated) {
        ref.read(profileViewModelProvider.notifier).load();
        ref.read(identityProfileViewModelProvider.notifier).load(silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final profileState = ref.watch(profileViewModelProvider);
    final language = ref.watch(appLanguageProvider);
    final edition =
        ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: !auth.isAuthenticated
            ? MkPageScroll(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MkPageHeader(
                      eyebrow: 'CONTESTANT ACCOUNT',
                      title: 'Profile & Settings',
                      subtitle: 'Account & DPDP Privacy',
                    ),
                    const SizedBox(height: MkSpacing.lg),
                    MkRoyalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ACCOUNT ACCESS',
                            style: MkTypography.eyebrowGold,
                          ),
                          const SizedBox(height: MkSpacing.xs),
                          Text(
                            'Sign in to manage your contestant profile',
                            style: MkTypography.serifSubtitle.copyWith(
                              color: MkColors.ivory,
                            ),
                          ),
                          const SizedBox(height: MkSpacing.xs),
                          Text(
                            'Access KYC verification, consents, biometric lock, language settings, and DPDP data rights.',
                            style: MkTypography.body.copyWith(
                              color: MkColors.inkOnDarkMuted,
                            ),
                          ),
                          const SizedBox(height: MkSpacing.md),
                          MkPrimaryButton(
                            label: 'Sign In / Register',
                            onDark: true,
                            icon: Icons.arrow_forward_rounded,
                            onPressed: () => context.push(RoutePaths.auth),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : switch (profileState) {
                InitialState() || LoadingState() => const MkDashboardSkeleton(),
                RecoverableErrorState(:final error, :final previousData)
                    when previousData == null =>
                  MkErrorState(
                    title: 'Could Not Load Profile',
                    message: error.message,
                    requestId: error.requestId,
                    onRetry: () =>
                        ref.read(profileViewModelProvider.notifier).load(),
                  ),
                _ => _buildContent(
                    context,
                    profileState.dataOrNull!,
                    language,
                    edition?.supportConfig,
                    profileState.isSubmitting,
                  ),
              },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProfileDashboardData data,
    AppLanguage language,
    Map<String, dynamic>? supportConfig,
    bool isSubmitting,
  ) {
    final account = data.account;
    final notifier = ref.read(profileViewModelProvider.notifier);
    final appData = ref.watch(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    final checklist = appData?.checklist;
    final idProfile = ref.watch(identityProfileViewModelProvider).dataOrNull ??
        GovernmentIdProfile.empty();

    return RefreshIndicator(
      color: MkColors.primaryPlum,
      onRefresh: () async {
        await notifier.load();
        await ref
            .read(identityProfileViewModelProvider.notifier)
            .load(silent: true);
      },
      child: MkPageScroll(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MkPageHeader(
              eyebrow: 'CONTESTANT ACCOUNT',
              title: 'Profile & Settings',
              subtitle: 'Account & DPDP Privacy',
            ),
            const SizedBox(height: MkSpacing.md),
            MkStaggeredEntrance(
              index: 0,
              child: MkRoyalCard(
                showDecorativeRings: false,
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: MkColors.deepPlumElevated,
                        border: Border.all(
                          color: MkColors.mutedGold.withValues(alpha: 0.4),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        (account.displayName ?? account.email ?? 'MK')
                            .characters
                            .first
                            .toUpperCase(),
                        style: MkTypography.sectionTitle.copyWith(
                          color: MkColors.softGold,
                        ),
                      ),
                    ),
                    const SizedBox(width: MkSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.displayName ?? 'Miss Karnataka Contestant',
                            style: MkTypography.sectionTitle.copyWith(
                              color: MkColors.ivory,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            account.phoneNumber ?? account.email ?? account.id,
                            style: MkTypography.caption.copyWith(
                              color: MkColors.inkOnDarkMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          MkStatusBadge(
                            label: account.accountState,
                            tone: MkBadgeTone.gold,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                    MkCircleIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit display name',
                      onDark: true,
                      onTap: () =>
                          _editDisplayName(context, account.displayName),
                    ),
                  ],
                ),
              ),
            ),
            if (app != null && checklist != null) ...[
              const SizedBox(height: MkSpacing.md),
              MkStaggeredEntrance(
                index: 1,
                child: MkCard(
                  onTap: () => context.go(RoutePaths.journey),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: MkColors.softPlum,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          color: MkColors.primaryPlum,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: MkSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'APPLICATION TRACKER',
                              style: MkTypography.eyebrow,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              checklist.currentStep != null
                                  ? 'Step ${checklist.activeStepNumber} of ${checklist.totalCount} • ${checklist.currentStep!.title}'
                                  : 'All ${checklist.totalCount} steps complete • ${app.contestantCode ?? app.applicationState}',
                              style: MkTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Status: ${app.applicationState.replaceAll('_', ' ')} • KYC: ${app.identityVerificationState.replaceAll('_', ' ')}',
                              style: MkTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: MkColors.secondaryInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: MkSpacing.lg),
            const MkSectionHeader(
              eyebrow: 'IDENTITY VAULT',
              title: 'My KYC · Identity Verification',
            ),
            const SizedBox(height: MkSpacing.xs),
            MkStaggeredEntrance(
              index: 2,
              child: GovernmentIdCard(
                profile: idProfile,
                onAddOrEdit: () => context.push(RoutePaths.governmentIdProfile),
                onViewDocument:
                    idProfile.exists && idProfile.currentVersion != null
                        ? () => _previewIdentityDocument(
                              context,
                              idProfile.currentVersion!.id,
                              idProfile.currentVersion!.hasBackSide,
                            )
                        : null,
              ),
            ),
            const SizedBox(height: MkSpacing.lg),
            const MkSectionHeader(
              eyebrow: 'PRIVACY & SECURITY',
              title: 'Preferences & Privacy',
            ),
            const SizedBox(height: MkSpacing.xs),
            MkStaggeredEntrance(
              index: 3,
              child: MkCard(
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: MkColors.primaryPlum,
                      title: const Text('Marketing & Event Updates'),
                      subtitle:
                          const Text('Receive curated pageant highlights'),
                      value: account.latestConsentGranted('MARKETING_OPT_IN'),
                      onChanged: isSubmitting
                          ? null
                          : (v) => notifier.updateConsent(
                                consentType: 'MARKETING_OPT_IN',
                                granted: v,
                              ),
                    ),
                    const Divider(),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: MkColors.primaryPlum,
                      title: const Text('Publicity Release'),
                      subtitle: const Text(
                        'Allow official winner/finalist editorial showcase',
                      ),
                      value: account.latestConsentGranted('PUBLICITY_RELEASE'),
                      onChanged: isSubmitting
                          ? null
                          : (v) => notifier.updateConsent(
                                consentType: 'PUBLICITY_RELEASE',
                                granted: v,
                              ),
                    ),
                    if (data.biometricSupported) ...[
                      const Divider(),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: MkColors.primaryPlum,
                        title: const Text('Biometric App Lock'),
                        subtitle: const Text(
                          'Require Face ID / Fingerprint when reopening',
                        ),
                        value: data.biometricEnabled,
                        onChanged: notifier.toggleBiometrics,
                      ),
                    ],
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: MkColors.softPlum,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.translate_rounded,
                              color: MkColors.primaryPlum,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: MkSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'App Language',
                                  style: MkTypography.bodyMedium,
                                ),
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
                              ButtonSegment(
                                value: AppLanguage.en,
                                label: Text('EN'),
                              ),
                              ButtonSegment(
                                value: AppLanguage.kn,
                                label: Text('ಕನ್ನಡ'),
                              ),
                            ],
                            selected: {language},
                            onSelectionChanged: (set) {
                              ref.read(appLanguageProvider.notifier).state =
                                  set.first;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: MkSpacing.lg),
            const MkSectionHeader(
              eyebrow: 'DATA RIGHTS',
              title: 'DPDP Data Rights',
            ),
            const SizedBox(height: MkSpacing.xs),
            MkStaggeredEntrance(
              index: 4,
              child: MkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Submit a DPDP Act access, correction, or account deletion request.',
                      style: MkTypography.caption,
                    ),
                    const SizedBox(height: MkSpacing.sm),
                    MkSecondaryButton(
                      label: 'New Privacy Request',
                      icon: Icons.privacy_tip_outlined,
                      onPressed: () => _showPrivacyRequestSheet(context),
                    ),
                    if (data.privacyRequests.isNotEmpty) ...[
                      const Divider(height: MkSpacing.lg),
                      ...data.privacyRequests.take(3).map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${r.requestType} • ${DateFormat('d MMM y').format(r.createdAt.toLocal())}',
                                      style: MkTypography.body.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  MkStatusBadge(
                                    label: r.state,
                                    tone: MkBadgeTone.plum,
                                    compact: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: MkSpacing.md),
            MkStaggeredEntrance(
              index: 5,
              child: MkCard(
                backgroundColor: MkColors.softSurface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CONTESTANT SUPPORT', style: MkTypography.eyebrow),
                    const SizedBox(height: 6),
                    Text(
                      supportConfig?['email']?.toString() ??
                          'support@misskarnataka.in',
                      style: MkTypography.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      supportConfig?['hours']?.toString() ??
                          'Monday – Saturday • 10:00 AM – 6:30 PM IST',
                      style: MkTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: MkSpacing.lg),
            MkSecondaryButton(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              onPressed: () async {
                final confirmed = await MkDialogs.confirm(
                  context,
                  title: 'Sign Out?',
                  message:
                      'Your saved draft remains safely on Miss Karnataka servers.',
                  confirmLabel: 'Sign Out',
                  destructive: true,
                );
                if (!confirmed || !context.mounted) return;
                await ref
                    .read(notificationsViewModelProvider.notifier)
                    .unregisterPushOnLogout();
                ref.read(applicationViewModelProvider.notifier).clear();
                ref
                    .read(identityProfileViewModelProvider.notifier)
                    .clearSensitiveMemory();
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go(RoutePaths.home);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _previewIdentityDocument(
    BuildContext context,
    String versionId,
    bool hasBackSide,
  ) async {
    final notifier = ref.read(identityProfileViewModelProvider.notifier);
    final bytes =
        await notifier.loadPreviewBytes(versionId: versionId, side: 'FRONT');
    if (!context.mounted) return;
    if (bytes == null) {
      MkDialogs.showSnackBar(
        context,
        'Unable to load encrypted Government ID preview.',
        isError: true,
      );
      return;
    }
    final isPdf = bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Government ID Proof'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPdf)
              Text(
                'PDF document verified (${(bytes.length / 1024).round()} KB). Held strictly in volatile memory.',
                style: MkTypography.body,
              )
            else
              ClipRRect(
                borderRadius: MkRadii.mdAll,
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            if (hasBackSide) ...[
              const SizedBox(height: 8),
              Text(
                'Back side also stored encrypted.',
                style: MkTypography.caption,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _editDisplayName(BuildContext context, String? current) async {
    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'PROFILE',
      title: 'Update Display Name',
      child: _EditDisplayNameForm(
        initialName: current ?? '',
        onSave: (name) async {
          final ok = await ref
              .read(profileViewModelProvider.notifier)
              .updateDisplayName(name);
          if (ok) {
            ref
                .read(authProvider.notifier)
                .updateProfileSnapshot(displayName: name);
          }
          return ok;
        },
      ),
    );
  }

  Future<void> _showPrivacyRequestSheet(BuildContext context) async {
    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'DPDP PRIVACY',
      title: 'Submit Privacy Request',
      child: _PrivacyRequestForm(
        onSubmit: (requestType, reason) => ref
            .read(profileViewModelProvider.notifier)
            .submitPrivacyRequest(requestType: requestType, reason: reason),
      ),
    );
  }
}

class _EditDisplayNameForm extends StatefulWidget {
  const _EditDisplayNameForm({
    required this.initialName,
    required this.onSave,
  });

  final String initialName;
  final Future<bool> Function(String name) onSave;

  @override
  State<_EditDisplayNameForm> createState() => _EditDisplayNameFormState();
}

class _EditDisplayNameFormState extends State<_EditDisplayNameForm> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialName);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final trimmed = _ctrl.text.trim();
    if (trimmed.length < 2) {
      setState(() => _error = 'Please enter at least 2 characters.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.onSave(trimmed);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (ok) {
      MkDialogs.showSnackBar(context, 'Display name updated.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MkTextField(
          label: 'Display Name',
          controller: _ctrl,
          errorText: _error,
          prefixIcon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: MkSpacing.md),
        MkPrimaryButton(
          label: 'Save Name',
          isLoading: _saving,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _PrivacyRequestForm extends StatefulWidget {
  const _PrivacyRequestForm({required this.onSubmit});

  final Future<bool> Function(String requestType, String reason) onSubmit;

  @override
  State<_PrivacyRequestForm> createState() => _PrivacyRequestFormState();
}

class _PrivacyRequestFormState extends State<_PrivacyRequestForm> {
  final TextEditingController _reasonCtrl = TextEditingController();
  String _selectedType = 'ACCESS';
  bool _submitting = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final ok = await widget.onSubmit(_selectedType, _reasonCtrl.text.trim());
    if (!mounted) return;
    Navigator.of(context).pop();
    MkDialogs.showSnackBar(
      context,
      ok ? 'Privacy request submitted.' : 'Failed to submit privacy request.',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MkDropdownField<String>(
          label: 'Request Type',
          value: _selectedType,
          items: const [
            DropdownMenuItem(
                value: 'ACCESS', child: Text('Data Access Export')),
            DropdownMenuItem(
              value: 'CORRECTION',
              child: Text('Data Correction'),
            ),
            DropdownMenuItem(value: 'DELETION', child: Text('Account Erasure')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _selectedType = v);
          },
        ),
        const SizedBox(height: MkSpacing.md),
        MkTextField(
          label: 'Details / Reason',
          controller: _reasonCtrl,
          maxLines: 3,
        ),
        const SizedBox(height: MkSpacing.md),
        MkPrimaryButton(
          label: 'Submit Request',
          isLoading: _submitting,
          onPressed: _submit,
        ),
      ],
    );
  }
}
