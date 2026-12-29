import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_session.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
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
import '../../../../core/state/async_state.dart';
import '../../../authentication/presentation/widgets/verification_reminder_banner.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../home/presentation/widgets/get_in_touch_card.dart';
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
  void _loadAccountData() {
    ref.read(profileViewModelProvider.notifier).load();
    ref.read(identityProfileViewModelProvider.notifier).load(silent: true);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(authProvider).isAuthenticated) {
        _loadAccountData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (prev, next) {
      if (!next.isAuthenticated) {
        if (prev?.isAuthenticated ?? false) {
          ref.read(profileViewModelProvider.notifier).clear();
          ref
              .read(identityProfileViewModelProvider.notifier)
              .clearSensitiveMemory();
        }
        return;
      }

      final switchedAccount = prev?.email != next.email ||
          prev?.phoneNumber != next.phoneNumber ||
          prev?.provider != next.provider;
      final profileIsInitial = ref.read(profileViewModelProvider) is InitialState;
      if (!(prev?.isAuthenticated ?? false) ||
          switchedAccount ||
          profileIsInitial) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ref.read(authProvider).isAuthenticated) {
            _loadAccountData();
          }
        });
      }
    });

    final auth = ref.watch(authProvider);
    final profileState = ref.watch(profileViewModelProvider);
    final edition =
        ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;

    if (auth.isAuthenticated && profileState is InitialState<ProfileDashboardData>) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            ref.read(authProvider).isAuthenticated &&
            ref.read(profileViewModelProvider) is InitialState<ProfileDashboardData>) {
          _loadAccountData();
        }
      });
    }

    return MkScaffold(
      body: !auth.isAuthenticated
          ? MkPageScroll(
              bottomPadding: MkPageScroll.floatingNavClearance(context),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MkPageHeader(
                      eyebrow: 'CONTESTANT ACCOUNT',
                      title: 'Profile & Settings',
                      subtitle: 'Account & DPDP Privacy',
                    ),
                    const SizedBox(height: MkSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            MkColors.deepRoyalPlum,
                            MkColors.primaryInk,
                          ],
                        ),
                        borderRadius: MkRadii.organicTopLeft,
                        boxShadow: MkShadows.pastelLifted,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ACCOUNT ACCESS',
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagne,
                              letterSpacing: 1.3,
                            ),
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
                    const SizedBox(height: MkSpacing.lg),
                    GetInTouchCard(supportConfig: edition?.supportConfig),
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
                    edition?.supportConfig,
                    profileState.isSubmitting,
                  ),
              },
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProfileDashboardData data,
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
        bottomPadding: MkPageScroll.floatingNavClearance(context),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MkPageHeader(
              eyebrow: 'CONTESTANT ACCOUNT',
              title: 'Profile & Settings',
              subtitle: 'Account & DPDP Privacy',
              trailing: MkCircleIconButton(
                icon: Icons.settings_outlined,
                tooltip: 'App Settings',
                onTap: () => context.push(RoutePaths.appSettings),
              ),
            ),
            const SizedBox(height: MkSpacing.md),
            MkStaggeredEntrance(
              index: 0,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: MkColors.primaryInk,
                  borderRadius: MkRadii.organicTopLeft,
                  boxShadow: MkShadows.pastelLifted,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: MkColors.deepRoyalPlum,
                                border: Border.all(
                                  color: MkColors.champagne,
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                (account.displayName ?? account.email ?? 'MK')
                                    .characters
                                    .first
                                    .toUpperCase(),
                                style: MkTypography.serifDisplayFont(
                                  fontSize: 28,
                                  color: MkColors.champagne,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (app?.isSubmitted == true)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: MkColors.primaryInk,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.verified_rounded,
                                    color: MkColors.champagne,
                                    size: 16,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: MkSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.displayName ??
                                    'Miss Karnataka Contestant',
                                style: MkTypography.serifDisplayFont(
                                  fontSize: 23,
                                  color: MkColors.pureWhite,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                account.phoneNumber ??
                                    account.email ??
                                    account.id,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MkTypography.caption.copyWith(
                                  color: MkColors.inkOnDarkMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  MkStatusBadge(
                                    label: account.accountState,
                                    tone: MkBadgeTone.gold,
                                    compact: true,
                                  ),
                                  if (app?.contestantCode != null &&
                                      app!.contestantCode!.trim().isNotEmpty)
                                    MkStatusBadge(
                                      label: app.contestantCode!.trim(),
                                      tone: MkBadgeTone.plum,
                                      compact: true,
                                    ),
                                ],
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
                    if (app?.instagramHandle != null &&
                        app!.instagramHandle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: MkColors.pureWhite.withValues(alpha: 0.08),
                          borderRadius: MkRadii.pillAll,
                          border: Border.all(
                            color: MkColors.pureWhite.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.alternate_email_rounded,
                              color: MkColors.champagne,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                app.instagramHandle!.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MkTypography.caption.copyWith(
                                  color: MkColors.pureWhite,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (checklist != null) ...[
              const SizedBox(height: MkSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: MkGlassSurface(
                      variant: MkGlassVariant.pastelFrosted,
                      borderRadius: BorderRadius.circular(20),
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PROFILE STRENGTH',
                            style: MkTypography.eyebrow.copyWith(
                              fontSize: 8.5,
                              color: MkColors.softViolet,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                '${(checklist.progress * 100).round()}%',
                                style: MkTypography.serifDisplayFont(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: MkColors.primaryInk,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: MkRadii.pillAll,
                                  child: LinearProgressIndicator(
                                    value: checklist.progress.clamp(0.0, 1.0),
                                    minHeight: 6,
                                    backgroundColor: MkColors.canvas,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      MkColors.softViolet,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MkGlassSurface(
                      variant: MkGlassVariant.pastelFrosted,
                      borderRadius: BorderRadius.circular(20),
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KYC VERIFICATION',
                            style: MkTypography.eyebrow.copyWith(
                              fontSize: 8.5,
                              color: MkColors.softViolet,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            (app?.identityVerificationState ?? 'NOT_STARTED')
                                .replaceAll('_', ' '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.cardTitle.copyWith(
                              fontSize: 13.5,
                              color: MkColors.primaryInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            Text(
              'ACCOUNT & PREFERENCES',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.primaryInk.withValues(alpha: 0.5),
                fontSize: 10.5,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: MkColors.pureWhite,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: MkColors.softViolet.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _AccountMenuTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Personal Details',
                    subtitle: 'Name, Contact & Contestant Info',
                    onTap: () => context.push(RoutePaths.personalDetails),
                  ),
                  const Divider(height: 1, indent: 52),
                  _AccountMenuTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Security',
                    subtitle: 'Biometric Lock & Session Trust',
                    onTap: () => context.push(RoutePaths.securitySettings),
                  ),
                  const Divider(height: 1, indent: 52),
                  _AccountToggleTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Marketing & Event Updates',
                    value: account.latestConsentGranted('MARKETING_OPT_IN'),
                    onChanged: (v) => notifier.updateConsent(
                      consentType: 'MARKETING_OPT_IN',
                      granted: v,
                    ),
                  ),
                  const Divider(height: 1, indent: 52),
                  _AccountToggleTile(
                    icon: Icons.campaign_outlined,
                    title: 'Publicity Release',
                    value: account.latestConsentGranted('PUBLICITY_RELEASE'),
                    onChanged: (v) => notifier.updateConsent(
                      consentType: 'PUBLICITY_RELEASE',
                      granted: v,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const VerificationReminderBanner(),
            Text(
              'IDENTITY VAULT',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.primaryInk.withValues(alpha: 0.5),
                fontSize: 10.5,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            MkStaggeredEntrance(
              index: 1,
              child: GovernmentIdCard(
                profile: idProfile,
                onAddOrEdit: () => context.push(RoutePaths.governmentIdProfile),
                onViewDocument:
                    idProfile.exists && idProfile.currentVersion != null
                        ? () => context.push(RoutePaths.kycView)
                        : null,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'SUPPORT & PRIVACY',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.primaryInk.withValues(alpha: 0.5),
                fontSize: 10.5,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: MkColors.pureWhite,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: MkColors.softViolet.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _AccountMenuTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Payment History',
                    subtitle: 'Transactions & Official Receipts',
                    onTap: () => context.push(RoutePaths.paymentHistory),
                  ),
                  const Divider(height: 1, indent: 52),
                  _AccountMenuTile(
                    icon: Icons.shield_outlined,
                    title: 'DPDP Data Rights',
                    subtitle: data.privacyRequests.isNotEmpty
                        ? '${data.privacyRequests.length} request(s) submitted'
                        : 'Data Access, Correction & Erasure',
                    onTap: () => _showPrivacyRequestSheet(context),
                  ),
                  const Divider(height: 1, indent: 52),
                  _AccountMenuTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Contestant Support',
                    subtitle: (supportConfig?['supportEmail'] ??
                                supportConfig?['email'])
                            ?.toString() ??
                        GetInTouchCard.defaultEmail,
                    onTap: () => MkPastelToast.show(
                      context,
                      message: supportConfig?['hours']?.toString() ??
                          'Helpline ${GetInTouchCard.defaultHelpline} · Mon–Sat, 10:00 AM – 6:30 PM IST',
                      accent: MkColors.softViolet,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GetInTouchCard(supportConfig: supportConfig),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () async {
                final confirmed = await MkPastelDialog.confirm(
                  context,
                  title: 'Log Out?',
                  message:
                      'Are you sure you want to log out? Your application draft stays safe on our servers.',
                  confirmLabel: 'Log Out',
                  destructive: true,
                );
                if (!confirmed || !context.mounted) return;
                await ref
                    .read(notificationsViewModelProvider.notifier)
                    .unregisterPushOnLogout();
                SessionSyncCoordinator.clearUserSessionData(ref);
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go(RoutePaths.home);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: MkColors.liveCoral.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: MkColors.liveCoral.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    'Log Out',
                    style: MkTypography.button.copyWith(
                      color: MkColors.liveCoral,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
        MkGlassTextField(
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
        MkGlassTextField(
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

class _AccountMenuTile extends StatelessWidget {
  const _AccountMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: MkColors.softViolet, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: MkTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: MkTypography.caption),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: MkColors.secondaryInk.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountToggleTile extends StatelessWidget {
  const _AccountToggleTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: MkColors.softViolet, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: MkTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: MkColors.softViolet,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
