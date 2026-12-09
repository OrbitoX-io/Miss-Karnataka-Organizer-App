import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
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
    final profileState = ref.watch(profileViewModelProvider);
    final language = ref.watch(appLanguageProvider);
    final edition = ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;

    return Scaffold(
      appBar: const MkAppBar(
        title: 'Profile & Settings',
        subtitle: 'Account & DPDP Privacy',
        showBack: false,
      ),
      body: switch (profileState) {
        InitialState() || LoadingState() => const MkDashboardSkeleton(),
        RecoverableErrorState(:final error, :final previousData)
            when previousData == null =>
          MkErrorState(
            title: 'Could Not Load Profile',
            message: error.message,
            requestId: error.requestId,
            onRetry: () => ref.read(profileViewModelProvider.notifier).load(),
          ),
        _ => _buildContent(
            context,
            profileState.dataOrNull!,
            language,
            edition?.supportConfig,
            profileState.isSubmitting,
          ),
      },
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
      color: MkColors.deepPlum,
      onRefresh: () async {
        await notifier.load();
        await ref
            .read(identityProfileViewModelProvider.notifier)
            .load(silent: true);
      },
      child: ListView(
        padding: MkSpacing.screenPadding,
        children: [
          MkRoyalCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: MkColors.deepPlumElevated,
                  child: Text(
                    (account.displayName ?? account.email ?? 'MK')
                        .characters
                        .first
                        .toUpperCase(),
                    style: MkTypography.sectionTitle.copyWith(
                      color: MkColors.champagneGold,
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
                      const SizedBox(height: 6),
                      MkStatusBadge(
                        label: account.accountState,
                        tone: MkBadgeTone.gold,
                        compact: true,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _editDisplayName(context, account.displayName),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: MkColors.champagneGold,
                  ),
                ),
              ],
            ),
          ),
          if (app != null && checklist != null) ...[
            const SizedBox(height: MkSpacing.md),
            MkCard(
              onTap: () => context.go(RoutePaths.journey),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('APPLICATION TRACKER', style: MkTypography.eyebrow),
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
                    color: MkColors.inkMuted,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: MkSpacing.lg),

          Text('MY KYC · IDENTITY VERIFICATION', style: MkTypography.eyebrow),
          const SizedBox(height: MkSpacing.xs),
          GovernmentIdCard(
            profile: idProfile,
            onAddOrEdit: () => context.push(RoutePaths.governmentIdProfile),
            onViewDocument: idProfile.exists && idProfile.currentVersion != null
                ? () => _previewIdentityDocument(
                      context,
                      idProfile.currentVersion!.id,
                      idProfile.currentVersion!.hasBackSide,
                    )
                : null,
          ),
          const SizedBox(height: MkSpacing.lg),

          Text('CONSENTS & PRIVACY', style: MkTypography.eyebrow),
          const SizedBox(height: MkSpacing.xs),
          MkCard(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: MkColors.deepPlum,
                  title: const Text('Marketing & Event Updates'),
                  subtitle: const Text('Receive curated pageant highlights'),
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
                  activeThumbColor: MkColors.deepPlum,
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
              ],
            ),
          ),
          const SizedBox(height: MkSpacing.md),

          Text('SECURITY & PREFERENCES', style: MkTypography.eyebrow),
          const SizedBox(height: MkSpacing.xs),
          MkCard(
            child: Column(
              children: [
                if (data.biometricSupported) ...[
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MkColors.deepPlum,
                    title: const Text('Biometric App Lock'),
                    subtitle: const Text(
                      'Require Face ID / Fingerprint when reopening',
                    ),
                    value: data.biometricEnabled,
                    onChanged: notifier.toggleBiometrics,
                  ),
                  const Divider(),
                ],
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.translate_rounded,
                    color: MkColors.deepPlum,
                  ),
                  title: const Text('App Language'),
                  subtitle: Text(
                    language == AppLanguage.kn
                        ? 'ಕನ್ನಡ (Kannada)'
                        : 'English',
                  ),
                  trailing: SegmentedButton<AppLanguage>(
                    segments: const [
                      ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                      ButtonSegment(value: AppLanguage.kn, label: Text('ಕನ್ನಡ')),
                    ],
                    selected: {language},
                    onSelectionChanged: (set) {
                      ref.read(appLanguageProvider.notifier).state = set.first;
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MkSpacing.md),

          Text('DPDP DATA RIGHTS', style: MkTypography.eyebrow),
          const SizedBox(height: MkSpacing.xs),
          MkCard(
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
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r.requestType} • ${DateFormat('d MMM y').format(r.createdAt.toLocal())}',
                                  style: MkTypography.body.copyWith(fontSize: 13),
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
          const SizedBox(height: MkSpacing.md),

          MkCard(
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
                Text(
                  supportConfig?['hours']?.toString() ??
                      'Monday – Saturday • 10:00 AM – 6:30 PM IST',
                  style: MkTypography.caption,
                ),
              ],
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
              ref.read(identityProfileViewModelProvider.notifier).clearSensitiveMemory();
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go(RoutePaths.home);
            },
          ),
          const SizedBox(height: MkSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _previewIdentityDocument(
    BuildContext context,
    String versionId,
    bool hasBackSide,
  ) async {
    final notifier = ref.read(identityProfileViewModelProvider.notifier);
    final bytes = await notifier.loadPreviewBytes(versionId: versionId, side: 'FRONT');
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
        backgroundColor: MkColors.pearlWhite,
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
              Image.memory(bytes, fit: BoxFit.contain),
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
    final ctrl = TextEditingController(text: current ?? '');
    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'PROFILE',
      title: 'Update Display Name',
      child: Column(
        children: [
          MkTextField(label: 'Display Name', controller: ctrl),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Save Name',
            onPressed: () async {
              if (ctrl.text.trim().length < 2) return;
              final ok = await ref
                  .read(profileViewModelProvider.notifier)
                  .updateDisplayName(ctrl.text.trim());
              if (context.mounted) {
                Navigator.of(context).pop();
                if (ok) {
                  ref
                      .read(authProvider.notifier)
                      .updateProfileSnapshot(displayName: ctrl.text.trim());
                  MkDialogs.showSnackBar(context, 'Display name updated.');
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showPrivacyRequestSheet(BuildContext context) async {
    var selectedType = 'ACCESS';
    final reasonCtrl = TextEditingController();

    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'DPDP PRIVACY',
      title: 'Submit Privacy Request',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedType,
                items: const [
                  DropdownMenuItem(value: 'ACCESS', child: Text('Data Access Export')),
                  DropdownMenuItem(value: 'CORRECTION', child: Text('Data Correction')),
                  DropdownMenuItem(value: 'DELETION', child: Text('Account Erasure')),
                ],
                onChanged: (v) {
                  if (v != null) setSheetState(() => selectedType = v);
                },
              ),
              const SizedBox(height: MkSpacing.md),
              MkTextField(
                label: 'Details / Reason',
                controller: reasonCtrl,
                maxLines: 3,
              ),
              const SizedBox(height: MkSpacing.md),
              MkPrimaryButton(
                label: 'Submit Request',
                onPressed: () async {
                  final ok = await ref
                      .read(profileViewModelProvider.notifier)
                      .submitPrivacyRequest(
                        requestType: selectedType,
                        reason: reasonCtrl.text,
                      );
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    MkDialogs.showSnackBar(
                      context,
                      ok
                          ? 'Privacy request submitted.'
                          : 'Failed to submit privacy request.',
                      isError: !ok,
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
