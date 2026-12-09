import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_crown_animations.dart';
import '../../../../core/design_system/animations/mk_progress_ring.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/components/mk_timeline_item.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/errors/api_error.dart';
import '../../../../core/state/async_state.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';
import '../view_models/application_view_model.dart';

/// "The Crown Path" — Luxury pageant edition of the contestant journey screen.
class MyJourneyScreen extends ConsumerStatefulWidget {
  const MyJourneyScreen({super.key});

  @override
  ConsumerState<MyJourneyScreen> createState() => _MyJourneyScreenState();
}

class _MyJourneyScreenState extends ConsumerState<MyJourneyScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ringController;
  late final AnimationController _confettiController;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_ringController.isAnimating) {
        _ringController.stop();
      }
      _ringController.value = 0.5;
    } else if (!_ringController.isAnimating) {
      _ringController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ringController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final selectedEdition =
        ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final eventId = selectedEdition?.id;
    if (eventId == null) return;
    await ref.read(applicationViewModelProvider.notifier).loadForEvent(
          eventId,
          isAuthenticated: ref.read(authProvider).isAuthenticated,
          activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final eventId = ref.watch(selectedEditionIdProvider);
    final appState = ref.watch(applicationViewModelProvider);

    return Scaffold(
      backgroundColor: MkColors.deepPlumSurface,
      appBar: const MkAppBar(
        title: 'My Journey',
        subtitle: 'Application & Status',
        showBack: false,
        onDark: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: !auth.isAuthenticated
                ? _buildSignedOutState(context)
                : eventId == null
                    ? _buildNoEditionState()
                    : switch (appState) {
                        InitialState() ||
                        LoadingState() =>
                          const _JourneySkeleton(),
                        RecoverableErrorState(
                          :final error,
                          :final previousData,
                        )
                            when previousData == null =>
                          _buildErrorState(error),
                        _ => _buildBody(
                            context,
                            appState.dataOrNull!,
                            appState.isSubmitting,
                          ),
                      },
          ),
          Positioned.fill(
            child: GoldConfettiOverlay(controller: _confettiController),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedOutState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: MkSpacing.screenPadding,
        child: StaggeredEntrance(
          index: 0,
          child: _CrownGlassCard(
            padding: const EdgeInsets.all(MkSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MkColors.champagneGold.withValues(alpha: 0.14),
                    border: Border.all(color: MkColors.goldBorder),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_outlined,
                    size: 32,
                    color: MkColors.champagneGold,
                  ),
                ),
                const SizedBox(height: MkSpacing.lg),
                Text(
                  'YOUR CROWN AWAITS',
                  style: MkTypography.editorialEyebrow,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MkSpacing.xs),
                Text(
                  'Step Into the Spotlight',
                  style: MkTypography.displayName,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MkSpacing.sm),
                Text(
                  'Sign in with your account to verify eligibility, craft your contestant profile, upload your portfolio, and follow every organizer review milestone.',
                  textAlign: TextAlign.center,
                  style: MkTypography.body.copyWith(
                    color: MkColors.inkOnDarkMuted,
                  ),
                ),
                const SizedBox(height: MkSpacing.xl),
                GoldShimmer(
                  child: MkPrimaryButton(
                    label: 'Sign In / Register',
                    onDark: true,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => context.push(RoutePaths.auth),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoEditionState() {
    return Center(
      child: SingleChildScrollView(
        padding: MkSpacing.screenPadding,
        child: _CrownGlassCard(
          padding: const EdgeInsets.all(MkSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.event_outlined,
                size: 36,
                color: MkColors.champagneGold,
              ),
              const SizedBox(height: MkSpacing.md),
              Text(
                'NO EDITION SELECTED',
                style: MkTypography.editorialEyebrow,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: MkSpacing.xs),
              Text(
                'Select an Active Edition',
                style: MkTypography.sectionTitle.copyWith(color: MkColors.ivory),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: MkSpacing.xs),
              Text(
                'Return to Home to select an active Miss Karnataka edition.',
                textAlign: TextAlign.center,
                style: MkTypography.body.copyWith(
                  color: MkColors.inkOnDarkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ApiError error) {
    return Center(
      child: SingleChildScrollView(
        padding: MkSpacing.screenPadding,
        child: _CrownGlassCard(
          padding: const EdgeInsets.all(MkSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: MkColors.crimsonSoft,
              ),
              const SizedBox(height: MkSpacing.md),
              Text(
                'Could Not Load Journey',
                style: MkTypography.sectionTitle.copyWith(color: MkColors.ivory),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: MkSpacing.xs),
              Text(
                error.message,
                textAlign: TextAlign.center,
                style: MkTypography.body.copyWith(
                  color: MkColors.inkOnDarkMuted,
                ),
              ),
              if (error.requestId != null && error.requestId!.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.xs),
                Text(
                  'Reference: ${error.requestId}',
                  style: MkTypography.caption.copyWith(
                    color: MkColors.champagneGold,
                  ),
                ),
              ],
              const SizedBox(height: MkSpacing.lg),
              MkPrimaryButton(
                label: 'Try Again',
                onDark: true,
                expanded: false,
                onPressed: _refresh,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ApplicationDashboardData data,
    bool isSubmitting,
  ) {
    final app = data.application;
    final journey = data.journey;
    final selectedEdition =
        ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;
    final activeFeeTotalPaise =
        data.activeFeeTotalPaise ?? selectedEdition?.activeFeeTotalPaise;
    final isFreeEdition = activeFeeTotalPaise == 0;
    final checklist = ApplicationChecklistSummary.build(
      app,
      data.rules,
      activeFeeTotalPaise: activeFeeTotalPaise,
    );

    if (app == null) {
      return _buildEligibilityHero(context, data.rules);
    }

    final reuploadAssets = app.assets.where((a) => a.needsReupload).toList();

    return RefreshIndicator(
      color: MkColors.champagneGold,
      backgroundColor: MkColors.deepPlum,
      onRefresh: _refresh,
      child: ListView(
        padding: MkSpacing.screenPadding,
        children: [
          StaggeredEntrance(
            index: 0,
            child: _HeroProgressCard(
              app: app,
              checklist: checklist,
              ringAnimation: _ringController,
              toneForAppState: _toneForAppState,
            ),
          ),
          const SizedBox(height: MkSpacing.lg),

          if (reuploadAssets.isNotEmpty) ...[
            StaggeredEntrance(
              index: 1,
              child: _ReuploadWarningCard(assets: reuploadAssets),
            ),
            const SizedBox(height: MkSpacing.lg),
          ],

          // Checklist Header
          StaggeredEntrance(
            index: 2,
            child: _SectionHeader(
              title: 'THE CROWN CHECKLIST',
              trailing: '${checklist.completedCount} of ${checklist.totalCount}',
            ),
          ),
          const SizedBox(height: MkSpacing.sm),

          // Actionable 5-step Checklist with DrawCheck & haptic response
          ...List.generate(checklist.steps.length, (i) {
            final step = checklist.steps[i];
            final isActiveStep =
                !step.completed && checklist.currentStep?.id == step.id;
            return StaggeredEntrance(
              index: i + 3,
              child: Padding(
                padding: const EdgeInsets.only(bottom: MkSpacing.sm),
                child: _ChecklistStepTile(
                  step: step,
                  stepNumber: i + 1,
                  isActive: isActiveStep,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _openStep(context, step.id);
                  },
                ),
              ),
            );
          }),

          // Primary CTA
          if (app.isEditable) ...[
            const SizedBox(height: MkSpacing.md),
            StaggeredEntrance(
              index: checklist.steps.length + 3,
              child: checklist.readyToSubmit
                  ? GoldShimmer(
                      child: MkPrimaryButton(
                        label: isFreeEdition
                            ? 'Submit Application (Free)'
                            : 'Lock Application & Proceed to Payment',
                        onDark: true,
                        icon: isFreeEdition
                            ? Icons.auto_awesome_rounded
                            : Icons.lock_outline_rounded,
                        isLoading: isSubmitting,
                        onPressed: () => _confirmLockForPayment(
                          context,
                          data.eventId,
                          app.id,
                          isFreeEdition: isFreeEdition,
                        ),
                      ),
                    )
                  : MkPrimaryButton(
                      label: 'Complete Application Wizard',
                      onDark: true,
                      icon: Icons.arrow_forward_rounded,
                      isLoading: isSubmitting,
                      onPressed: () => context.push(RoutePaths.registration),
                    ),
            ),
          ] else if (app.isManualEligibilityReview) ...[
            const SizedBox(height: MkSpacing.md),
            StaggeredEntrance(
              index: checklist.steps.length + 3,
              child: _CrownGlassCard(
                borderColor: MkColors.warning.withValues(alpha: 0.5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      color: MkColors.champagneGold,
                      size: 20,
                    ),
                    const SizedBox(width: MkSpacing.sm),
                    Expanded(
                      child: Text(
                        'Your eligibility details are currently under manual organizer review. You will be notified once verified.',
                        style: MkTypography.body.copyWith(
                          color: MkColors.ivory,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (app.isPaymentRequired) ...[
            const SizedBox(height: MkSpacing.md),
            StaggeredEntrance(
              index: checklist.steps.length + 3,
              child: GoldShimmer(
                child: MkPrimaryButton(
                  label: isFreeEdition
                      ? 'Submit Application (Free)'
                      : 'Pay Registration Fee (INR)',
                  onDark: true,
                  icon: isFreeEdition
                      ? Icons.check_circle_outline_rounded
                      : Icons.payments_outlined,
                  isLoading: isSubmitting,
                  onPressed: () {
                    if (isFreeEdition) {
                      _submitFreeApplication(context, data.eventId, app.id);
                    } else {
                      context.push(RoutePaths.payment);
                    }
                  },
                ),
              ),
            ),
          ],

          // Organizer Review Pipeline Tracker
          if (app.isSubmitted ||
              app.reviewState != 'NOT_STARTED' ||
              app.identityVerificationState != 'NOT_STARTED') ...[
            const SizedBox(height: MkSpacing.xxl),
            const _SectionHeader(title: 'ORGANIZER REVIEW PROGRESS'),
            const SizedBox(height: MkSpacing.sm),
            _ReviewPipelineCard(
              pipeline: ReviewPipelineSummary.build(app),
              colorForStatus: _colorForReviewStatus,
              statusLabel: _stageStatusLabel,
              badgeText: _stageBadgeText,
            ),
          ],

          // Milestone Timeline from Server
          if (journey != null && journey.timeline.isNotEmpty) ...[
            const SizedBox(height: MkSpacing.xxl),
            const _SectionHeader(title: 'SUBMISSION & REVIEW TIMELINE'),
            const SizedBox(height: MkSpacing.sm),
            _TimelineCard(
              events: HumanizedTimelineEvent.normalize(journey.timeline),
              colorForStatus: _colorForReviewStatus,
            ),
          ],

          if (app.applicationState != 'WITHDRAWN' &&
              app.applicationState != 'WITHDRAWAL_REQUESTED') ...[
            const SizedBox(height: MkSpacing.xl),
            Center(
              child: TextButton(
                onPressed: () =>
                    _showWithdrawDialog(context, data.eventId, app.id),
                child: Text(
                  'Request Application Withdrawal',
                  style: MkTypography.label.copyWith(
                    color: MkColors.crimsonSoft,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: MkSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildEligibilityHero(BuildContext context, EligibilityRules? rules) {
    return ListView(
      padding: MkSpacing.screenPadding,
      children: [
        StaggeredEntrance(
          index: 0,
          child: _CrownGlassCard(
            padding: const EdgeInsets.all(MkSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'START YOUR APPLICATION',
                  style: MkTypography.editorialEyebrow,
                ),
                const SizedBox(height: MkSpacing.xs),
                Text(
                  'Edition Eligibility Check',
                  style: MkTypography.displayName,
                ),
                const SizedBox(height: MkSpacing.sm),
                Text(
                  'Your eligibility is verified against the active edition rules published by Miss Karnataka organizers before your draft opens.',
                  style: MkTypography.body.copyWith(
                    color: MkColors.inkOnDarkMuted,
                  ),
                ),
                if (rules != null) ...[
                  const SizedBox(height: MkSpacing.lg),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _GoldPill('Age ${rules.ageMinYears}–${rules.ageMaxYears} yrs'),
                      _GoldPill('Min ${rules.minHeightCm} cm'),
                      _GoldPill(rules.maritalStatusRule),
                    ],
                  ),
                ],
                const SizedBox(height: MkSpacing.xl),
                GoldShimmer(
                  child: MkPrimaryButton(
                    label: 'Check Eligibility & Begin',
                    onDark: true,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => context.push(RoutePaths.eligibility),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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

  Future<void> _submitFreeApplication(
    BuildContext context,
    String eventId,
    String applicationId,
  ) =>
      _executeSubmission(context, eventId, applicationId);

  Future<void> _confirmLockForPayment(
    BuildContext context,
    String eventId,
    String applicationId, {
    bool isFreeEdition = false,
  }) async {
    final confirmed = await MkDialogs.confirm(
      context,
      title: isFreeEdition
          ? 'Submit Application (Free)?'
          : 'Lock Application for Payment?',
      message: isFreeEdition
          ? 'Registration fee is waived (₹0) for this edition. Submitting will lock your draft and immediately issue your Contestant Code. Ready to submit?'
          : 'Once locked, your draft fields cannot be edited unless an organizer requests a replacement. Ready to proceed to Razorpay checkout?',
      confirmLabel: isFreeEdition ? 'Submit Now' : 'Lock & Continue',
    );
    if (!confirmed || !context.mounted) return;
    await _executeSubmission(context, eventId, applicationId);
  }

  Future<void> _executeSubmission(
    BuildContext context,
    String eventId,
    String applicationId,
  ) async {
    final ok = await ref
        .read(applicationViewModelProvider.notifier)
        .submitForPayment(eventId: eventId, applicationId: applicationId);
    if (!context.mounted) return;
    if (ok) {
      final appState = ref
          .read(applicationViewModelProvider)
          .dataOrNull
          ?.application
          ?.applicationState;
      if (appState == 'SUBMITTED') {
        if (!MediaQuery.disableAnimationsOf(context)) {
          _confettiController.forward(from: 0);
        }
        MkDialogs.showSnackBar(
          context,
          'Application submitted! Registration fee was waived for this edition.',
        );
      } else {
        context.push(RoutePaths.payment);
      }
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
    reasonCtrl.dispose();
  }

  MkBadgeTone _toneForAppState(String state) {
    return switch (state) {
      'SUBMITTED' => MkBadgeTone.success,
      'PAYMENT_REQUIRED' => MkBadgeTone.gold,
      'ELIGIBILITY_REVIEW_REQUIRED' ||
      'WITHDRAWAL_REQUESTED' =>
        MkBadgeTone.warning,
      'WITHDRAWN' => MkBadgeTone.error,
      _ => MkBadgeTone.plum,
    };
  }

  Color _colorForReviewStatus(ReviewStageStatus status) {
    return switch (status) {
      ReviewStageStatus.completed => MkColors.success,
      ReviewStageStatus.inProgress => MkColors.champagneGold,
      ReviewStageStatus.actionRequired => MkColors.warning,
      ReviewStageStatus.rejected => MkColors.error,
      ReviewStageStatus.pending => MkColors.deepPlumBorder,
    };
  }

  String _stageStatusLabel(ReviewStageStatus status) {
    return switch (status) {
      ReviewStageStatus.completed => 'Completed',
      ReviewStageStatus.inProgress => 'In Progress',
      ReviewStageStatus.actionRequired => 'Action Required',
      ReviewStageStatus.rejected => 'Attention / Closed',
      ReviewStageStatus.pending => 'Upcoming',
    };
  }

  String _stageBadgeText(ReviewStageStatus status) {
    return switch (status) {
      ReviewStageStatus.completed => 'DONE',
      ReviewStageStatus.inProgress => 'ACTIVE',
      ReviewStageStatus.actionRequired => 'ACTION',
      ReviewStageStatus.rejected => 'CLOSED',
      ReviewStageStatus.pending => 'QUEUED',
    };
  }
}

class _CrownGlassCard extends StatelessWidget {
  const _CrownGlassCard({
    required this.child,
    this.padding = MkSpacing.cardPadding,
    this.borderColor = MkColors.goldBorder,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: MkRadii.xlAll,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: MkRadii.xlAll,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                MkColors.deepPlumElevated.withValues(alpha: 0.72),
                MkColors.deepPlum.withValues(alpha: 0.84),
              ],
            ),
            border: Border.all(color: borderColor, width: 1.1),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _HeroProgressCard extends StatelessWidget {
  const _HeroProgressCard({
    required this.app,
    required this.checklist,
    required this.ringAnimation,
    required this.toneForAppState,
  });

  final ApplicationModel app;
  final ApplicationChecklistSummary checklist;
  final Animation<double> ringAnimation;
  final MkBadgeTone Function(String state) toneForAppState;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return _CrownGlassCard(
      padding: const EdgeInsets.all(MkSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: ringAnimation,
                  builder: (context, child) {
                    final glowAlpha = reduceMotion
                        ? 0.22
                        : 0.14 + (ringAnimation.value * 0.16);
                    return Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: MkColors.champagneGold.withValues(
                              alpha: glowAlpha,
                            ),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: MkProgressRing(
                    progress: checklist.progress,
                    size: 92,
                    strokeWidth: 7.5,
                    onDark: true,
                    trackColor: MkColors.deepPlumBorder.withValues(alpha: 0.55),
                    progressColor: MkColors.champagneGold,
                    centerCaption:
                        '${checklist.completedCount}/${checklist.totalCount}',
                  ),
                ),
              ),
              const SizedBox(width: MkSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.contestantCode ?? 'DRAFT APPLICATION',
                      style: MkTypography.editorialEyebrow,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      app.fullName ?? 'Contestant Draft',
                      style: MkTypography.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    _AnimatedStatusChip(
                      label: app.applicationState.replaceAll('_', ' '),
                      tone: toneForAppState(app.applicationState),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      checklist.currentStep != null
                          ? 'Step ${checklist.activeStepNumber} of ${checklist.totalCount}: ${checklist.currentStep!.title}'
                          : 'All ${checklist.totalCount} steps completed',
                      style: MkTypography.caption.copyWith(
                        color: MkColors.champagneGold,
                        fontWeight: FontWeight.w600,
                      ),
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
              _DarkChip(label: 'Eligibility: ${app.eligibilityState}'),
              _DarkChip(label: 'ID: ${app.identityVerificationState}'),
              _DarkChip(label: 'Review: ${app.reviewState}'),
              if (app.currentSelectionResult != null)
                _DarkChip(label: 'Stage: ${app.currentSelectionResult}'),
              if (app.finalOutcome != null && app.finalOutcome != 'NONE')
                _DarkChip(label: 'Outcome: ${app.finalOutcome}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnimatedStatusChip extends StatelessWidget {
  const _AnimatedStatusChip({
    required this.label,
    required this.tone,
  });

  final String label;
  final MkBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      child: MkStatusBadge(
        key: ValueKey<String>(label),
        label: label,
        tone: tone,
        compact: true,
      ),
    );
  }
}

class _ChecklistStepTile extends StatelessWidget {
  const _ChecklistStepTile({
    required this.step,
    required this.stepNumber,
    required this.isActive,
    required this.onTap,
  });

  final ChecklistStep step;
  final int stepNumber;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = isActive
        ? MkColors.champagneGold.withValues(alpha: 0.7)
        : (step.completed
            ? MkColors.success.withValues(alpha: 0.45)
            : MkColors.goldBorder);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: MkRadii.lgAll,
        splashColor: MkColors.champagneGold.withValues(alpha: 0.14),
        child: Container(
          padding: MkSpacing.compactCardPadding,
          decoration: BoxDecoration(
            borderRadius: MkRadii.lgAll,
            color: isActive
                ? MkColors.deepPlumElevated.withValues(alpha: 0.9)
                : MkColors.deepPlum.withValues(alpha: 0.7),
            border: Border.all(
              color: borderColor,
              width: isActive ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              DrawCheck(checked: step.completed),
              const SizedBox(width: MkSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'STEP $stepNumber',
                          style: MkTypography.editorialEyebrow.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 1.8,
                            color: step.completed
                                ? MkColors.success
                                : MkColors.champagneGold,
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: MkColors.champagneGold.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: MkRadii.pillAll,
                            ),
                            child: Text(
                              'UP NEXT',
                              style: MkTypography.caption.copyWith(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: MkColors.champagneGold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.title,
                      style: MkTypography.cardTitle.copyWith(
                        color: MkColors.ivory,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.subtitle,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.inkOnDarkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MkSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                color:
                    isActive ? MkColors.champagneGold : MkColors.inkOnDarkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReuploadWarningCard extends StatelessWidget {
  const _ReuploadWarningCard({required this.assets});

  final List<ApplicationAssetModel> assets;

  @override
  Widget build(BuildContext context) {
    final hasId =
        assets.any((a) => a.slot == AssetSlotType.identityDocument);
    return _CrownGlassCard(
      borderColor: MkColors.warning.withValues(alpha: 0.65),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: MkColors.champagneGold,
              ),
              const SizedBox(width: MkSpacing.xs),
              Expanded(
                child: Text(
                  'Organizer Requested Media Replacement',
                  style: MkTypography.cardTitle.copyWith(
                    color: MkColors.champagneGlow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: MkSpacing.xs),
          ...assets.map(
            (a) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '• ${a.slot.label}: ${a.reviewFeedback ?? 'Please upload a clearer replacement.'}',
                style: MkTypography.body.copyWith(
                  color: MkColors.ivory,
                ),
              ),
            ),
          ),
          const SizedBox(height: MkSpacing.md),
          MkSecondaryButton(
            label: hasId
                ? 'Open My KYC Vault'
                : 'Open Portfolio Studio',
            onDark: true,
            onPressed: () {
              context.push(hasId ? RoutePaths.documents : RoutePaths.portfolio);
            },
          ),
        ],
      ),
    );
  }
}

class _ReviewPipelineCard extends StatelessWidget {
  const _ReviewPipelineCard({
    required this.pipeline,
    required this.colorForStatus,
    required this.statusLabel,
    required this.badgeText,
  });

  final ReviewPipelineSummary pipeline;
  final Color Function(ReviewStageStatus) colorForStatus;
  final String Function(ReviewStageStatus) statusLabel;
  final String Function(ReviewStageStatus) badgeText;

  @override
  Widget build(BuildContext context) {
    return _CrownGlassCard(
      child: Column(
        children: List.generate(pipeline.steps.length, (i) {
          final stage = pipeline.steps[i];
          return MkTimelineItem(
            title: stage.title,
            subtitle: stage.subtitle,
            timestamp: statusLabel(stage.status),
            badgeText: badgeText(stage.status),
            dotColor: colorForStatus(stage.status),
            isHighlighted: stage.status == ReviewStageStatus.inProgress,
            isLast: i == pipeline.steps.length - 1,
            onDark: true,
          );
        }),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.events,
    required this.colorForStatus,
  });

  final List<HumanizedTimelineEvent> events;
  final Color Function(ReviewStageStatus) colorForStatus;

  @override
  Widget build(BuildContext context) {
    return _CrownGlassCard(
      child: Column(
        children: List.generate(events.length, (i) {
          final t = events[i];
          return MkTimelineItem(
            title: t.title,
            subtitle: t.subtitle,
            timestamp: DateFormat('d MMM y • h:mm a').format(
              t.createdAt.toLocal(),
            ),
            badgeText: t.badgeLabel,
            dotColor: colorForStatus(t.status),
            isHighlighted: i == 0,
            isLast: i == events.length - 1,
            onDark: true,
          );
        }),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.trailing,
  });

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: MkTypography.editorialEyebrow),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: MkTypography.caption.copyWith(
              color: MkColors.inkOnDarkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class _GoldPill extends StatelessWidget {
  const _GoldPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: MkColors.champagneGold.withValues(alpha: 0.14),
        borderRadius: MkRadii.pillAll,
        border: Border.all(color: MkColors.goldBorder),
      ),
      child: Text(
        label.replaceAll('_', ' '),
        style: MkTypography.caption.copyWith(
          color: MkColors.champagneGlow,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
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
        color: MkColors.glassOverlay,
        borderRadius: MkRadii.pillAll,
        border: Border.all(color: MkColors.goldBorder),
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

class _JourneySkeleton extends StatelessWidget {
  const _JourneySkeleton();

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final content = ListView(
      padding: MkSpacing.screenPadding,
      children: [
        Container(
          height: 176,
          decoration: BoxDecoration(
            color: MkColors.deepPlumElevated,
            borderRadius: MkRadii.xlAll,
          ),
        ),
        const SizedBox(height: MkSpacing.lg),
        Container(
          width: 160,
          height: 14,
          decoration: BoxDecoration(
            color: MkColors.deepPlumElevated,
            borderRadius: MkRadii.smAll,
          ),
        ),
        const SizedBox(height: MkSpacing.sm),
        ...List.generate(
          5,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: MkSpacing.sm),
            child: Container(
              height: 76,
              decoration: BoxDecoration(
                color: MkColors.deepPlumElevated,
                borderRadius: MkRadii.lgAll,
              ),
            ),
          ),
        ),
      ],
    );

    if (reduceMotion) {
      return content;
    }

    return Shimmer.fromColors(
      baseColor: MkColors.deepPlum,
      highlightColor: MkColors.deepPlumElevated,
      child: content,
    );
  }
}
