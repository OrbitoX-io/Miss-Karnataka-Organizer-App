import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_progress_ring.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/components/mk_timeline_item.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../data/models/application_models.dart';
import '../view_models/application_view_model.dart';

class MyJourneyScreen extends ConsumerStatefulWidget {
  const MyJourneyScreen({super.key});

  @override
  ConsumerState<MyJourneyScreen> createState() => _MyJourneyScreenState();
}

class _MyJourneyScreenState extends ConsumerState<MyJourneyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final eventId = ref.read(selectedEditionIdProvider);
    if (eventId == null) return;
    await ref.read(applicationViewModelProvider.notifier).loadForEvent(
          eventId,
          isAuthenticated: ref.read(authProvider).isAuthenticated,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final eventId = ref.watch(selectedEditionIdProvider);
    final appState = ref.watch(applicationViewModelProvider);

    return Scaffold(
      appBar: const MkAppBar(
        title: 'My Journey',
        subtitle: 'Application & Status',
        showBack: false,
      ),
      body: !auth.isAuthenticated
          ? MkEmptyState(
              title: 'Sign In to Begin',
              message:
                  'Sign in with your Firebase account to evaluate eligibility, save drafts, upload your portfolio, and track review status.',
              icon: Icons.auto_awesome_outlined,
              actionLabel: 'Sign In / Register',
              onAction: () => context.push(RoutePaths.auth),
            )
          : eventId == null
              ? const MkEmptyState(
                  title: 'No Edition Selected',
                  message: 'Return to Home to select an active Miss Karnataka edition.',
                )
              : switch (appState) {
                  InitialState() || LoadingState() => const MkDashboardSkeleton(),
                  RecoverableErrorState(:final error, :final previousData)
                      when previousData == null =>
                    MkErrorState(
                      title: 'Could Not Load Journey',
                      message: error.message,
                      requestId: error.requestId,
                      onRetry: _refresh,
                    ),
                  _ => _buildBody(context, appState.dataOrNull!, appState.isSubmitting),
                },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ApplicationDashboardData data,
    bool isSubmitting,
  ) {
    final app = data.application;
    final journey = data.journey;
    final checklist = data.checklist;

    if (app == null) {
      return ListView(
        padding: MkSpacing.screenPadding,
        children: [
          MkRoyalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'START YOUR APPLICATION',
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.champagneGold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Step 1: Edition Eligibility Check',
                  style: MkTypography.pageTitle.copyWith(color: MkColors.ivory),
                ),
                const SizedBox(height: MkSpacing.xs),
                Text(
                  'Your eligibility is verified against the active edition rules published by Miss Karnataka organizers before your draft opens.',
                  style: MkTypography.body.copyWith(
                    color: MkColors.inkOnDarkMuted,
                  ),
                ),
                if (data.rules != null) ...[
                  const SizedBox(height: MkSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MkStatusBadge(
                        label:
                            'Age ${data.rules!.ageMinYears}–${data.rules!.ageMaxYears} yrs',
                        tone: MkBadgeTone.gold,
                        compact: true,
                      ),
                      MkStatusBadge(
                        label: 'Min ${data.rules!.minHeightCm} cm',
                        tone: MkBadgeTone.gold,
                        compact: true,
                      ),
                      MkStatusBadge(
                        label: data.rules!.maritalStatusRule,
                        tone: MkBadgeTone.gold,
                        compact: true,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: MkSpacing.lg),
                MkPrimaryButton(
                  label: 'Check Eligibility & Begin',
                  onDark: true,
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => context.push(RoutePaths.eligibility),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final reuploadAssets =
        app.assets.where((a) => a.needsReupload).toList();

    return RefreshIndicator(
      color: MkColors.deepPlum,
      onRefresh: _refresh,
      child: ListView(
        padding: MkSpacing.screenPadding,
        children: [
          // Hero Application Tracking Card
          MkRoyalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MkProgressRing(
                      progress: checklist.progress,
                      size: 86,
                      strokeWidth: 7,
                      onDark: true,
                      centerCaption:
                          '${checklist.completedCount}/${checklist.totalCount}',
                    ),
                    const SizedBox(width: MkSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.contestantCode ?? 'DRAFT APPLICATION',
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagneGold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            app.fullName ?? 'Contestant Draft',
                            style: MkTypography.sectionTitle.copyWith(
                              color: MkColors.ivory,
                            ),
                          ),
                          const SizedBox(height: 6),
                          MkStatusBadge(
                            label: app.applicationState.replaceAll('_', ' '),
                            tone: _toneForAppState(app.applicationState),
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MkSpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _DarkChip(
                      label: 'Eligibility: ${app.eligibilityState}',
                    ),
                    _DarkChip(
                      label: 'ID: ${app.identityVerificationState}',
                    ),
                    _DarkChip(
                      label: 'Review: ${app.reviewState}',
                    ),
                    if (app.currentSelectionResult != null)
                      _DarkChip(
                        label: 'Stage: ${app.currentSelectionResult}',
                      ),
                    if (app.finalOutcome != null && app.finalOutcome != 'NONE')
                      _DarkChip(
                        label: 'Outcome: ${app.finalOutcome}',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: MkSpacing.md),

          if (reuploadAssets.isNotEmpty) ...[
            MkCard(
              backgroundColor: MkColors.warningPale,
              borderColor: MkColors.warning.withValues(alpha: 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: MkColors.warning,
                      ),
                      const SizedBox(width: MkSpacing.xs),
                      Text(
                        'Organizer Requested Media Replacement',
                        style: MkTypography.cardTitle.copyWith(
                          color: MkColors.warning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: MkSpacing.xs),
                  ...reuploadAssets.map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• ${a.slot.label}: ${a.reviewFeedback ?? 'Please upload a clearer replacement.'}',
                        style: MkTypography.body,
                      ),
                    ),
                  ),
                  const SizedBox(height: MkSpacing.sm),
                  MkSecondaryButton(
                    label: reuploadAssets.any(
                      (a) => a.slot == AssetSlotType.identityDocument,
                    )
                        ? 'Open Identity Document Vault'
                        : 'Open Portfolio Studio',
                    onPressed: () {
                      final hasId = reuploadAssets.any(
                        (a) => a.slot == AssetSlotType.identityDocument,
                      );
                      context.push(
                        hasId ? RoutePaths.documents : RoutePaths.portfolio,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: MkSpacing.md),
          ],

          // Actionable 5-step Checklist
          Text('APPLICATION CHECKLIST', style: MkTypography.eyebrow),
          const SizedBox(height: MkSpacing.xs),
          ...checklist.steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: MkSpacing.xs),
              child: MkCard(
                padding: MkSpacing.compactCardPadding,
                onTap: () => _openStep(context, step.id),
                child: Row(
                  children: [
                    MkAnimatedCheck(
                      checked: step.completed,
                      activeColor: MkColors.success,
                      inactiveColor: MkColors.borderStrong,
                    ),
                    const SizedBox(width: MkSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(step.title, style: MkTypography.cardTitle),
                          Text(
                            step.subtitle,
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
            ),
          ),

          if (app.isEditable) ...[
            const SizedBox(height: MkSpacing.md),
            MkPrimaryButton(
              label: checklist.readyToSubmit
                  ? 'Lock Application & Proceed to Payment'
                  : 'Complete Application Wizard',
              isLoading: isSubmitting,
              onPressed: () {
                if (!checklist.readyToSubmit) {
                  context.push(RoutePaths.registration);
                } else {
                  _confirmLockForPayment(context, data.eventId, app.id);
                }
              },
            ),
          ] else if (app.isPaymentRequired) ...[
            const SizedBox(height: MkSpacing.md),
            MkPrimaryButton(
              label: 'Pay Registration Fee (INR)',
              icon: Icons.payments_outlined,
              onPressed: () => context.push(RoutePaths.payment),
            ),
          ],

          // Milestone Timeline from Server
          if (journey != null && journey.timeline.isNotEmpty) ...[
            const SizedBox(height: MkSpacing.xl),
            Text('SUBMISSION & REVIEW TIMELINE', style: MkTypography.eyebrow),
            const SizedBox(height: MkSpacing.sm),
            MkCard(
              child: Column(
                children: List.generate(journey.timeline.length, (i) {
                  final t = journey.timeline[i];
                  return MkTimelineItem(
                    title: t.toState.replaceAll('_', ' '),
                    subtitle: t.publicMessage ??
                        '${t.dimension} updated to ${t.toState}',
                    timestamp: DateFormat('d MMM y • h:mm a')
                        .format(t.createdAt.toLocal()),
                    badgeText: t.dimension,
                    isHighlighted: i == 0,
                    isLast: i == journey.timeline.length - 1,
                  );
                }),
              ),
            ),
          ],

          if (app.applicationState != 'WITHDRAWN' &&
              app.applicationState != 'WITHDRAWAL_REQUESTED') ...[
            const SizedBox(height: MkSpacing.xl),
            Center(
              child: TextButton(
                onPressed: () => _showWithdrawDialog(context, data.eventId, app.id),
                child: Text(
                  'Request Application Withdrawal',
                  style: MkTypography.label.copyWith(color: MkColors.error),
                ),
              ),
            ),
          ],
          const SizedBox(height: MkSpacing.xl),
        ],
      ),
    );
  }

  void _openStep(BuildContext context, String stepId) {
    switch (stepId) {
      case 'eligibility':
        context.push(RoutePaths.eligibility);
      case 'profile':
        context.push(RoutePaths.registration);
      case 'portfolio':
        context.push(RoutePaths.portfolio);
      case 'documents':
        context.push(RoutePaths.documents);
      case 'payment':
        context.push(RoutePaths.payment);
    }
  }

  Future<void> _confirmLockForPayment(
    BuildContext context,
    String eventId,
    String applicationId,
  ) async {
    final confirmed = await MkDialogs.confirm(
      context,
      title: 'Lock Application for Payment?',
      message:
          'Once locked, your draft fields cannot be edited unless an organizer requests a replacement. Ready to proceed to Razorpay checkout?',
      confirmLabel: 'Lock & Continue',
    );
    if (!confirmed || !context.mounted) return;
    final ok = await ref
        .read(applicationViewModelProvider.notifier)
        .submitForPayment(eventId: eventId, applicationId: applicationId);
    if (!context.mounted) return;
    if (ok) {
      context.push(RoutePaths.payment);
    } else {
      final err = ref.read(applicationViewModelProvider);
      if (err is RecoverableErrorState<ApplicationDashboardData>) {
        MkDialogs.showSnackBar(context, err.error.message, isError: true);
      }
    }
  }

  Future<void> _showWithdrawDialog(
    BuildContext context,
    String eventId,
    String applicationId,
  ) async {
    final reasonCtrl = TextEditingController();
    await MkDialogs.showSheet<void>(
      context,
      eyebrow: 'APPLICATION WITHDRAWAL',
      title: 'Withdraw from Edition',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pre-payment drafts are withdrawn immediately. Paid applications require organizer review.',
            style: MkTypography.body.copyWith(color: MkColors.inkSecondary),
          ),
          const SizedBox(height: MkSpacing.md),
          MkTextField(
            label: 'Reason (optional)',
            controller: reasonCtrl,
            maxLines: 2,
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Confirm Withdrawal',
            onPressed: () async {
              final ok = await ref
                  .read(applicationViewModelProvider.notifier)
                  .requestWithdrawal(
                    eventId: eventId,
                    applicationId: applicationId,
                    reason: reasonCtrl.text,
                  );
              if (context.mounted) {
                Navigator.of(context).pop();
                MkDialogs.showSnackBar(
                  context,
                  ok
                      ? 'Withdrawal processed.'
                      : 'Could not submit withdrawal request.',
                  isError: !ok,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  MkBadgeTone _toneForAppState(String state) {
    return switch (state) {
      'SUBMITTED' => MkBadgeTone.success,
      'PAYMENT_REQUIRED' => MkBadgeTone.gold,
      'ELIGIBILITY_REVIEW_REQUIRED' || 'WITHDRAWAL_REQUESTED' => MkBadgeTone.warning,
      'WITHDRAWN' => MkBadgeTone.error,
      _ => MkBadgeTone.plum,
    };
  }
}

class _DarkChip extends StatelessWidget {
  const _DarkChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: MkColors.deepPlumElevated.withValues(alpha: 0.75),
        borderRadius: MkRadii.pillAll,
        border: Border.all(color: MkColors.deepPlumBorder),
      ),
      child: Text(
        label.replaceAll('_', ' '),
        style: MkTypography.caption.copyWith(
          color: MkColors.ivory,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
