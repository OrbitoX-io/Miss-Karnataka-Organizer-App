import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_session.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/state/async_state.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../identity_profile/data/models/identity_profile_models.dart';
import '../../../identity_profile/presentation/view_models/identity_profile_view_model.dart';
import '../../../notifications/presentation/view_models/notifications_view_model.dart';
import '../../../payments/presentation/view_models/payments_view_model.dart';
import '../../domain/eligibility_rules_domain.dart';
import '../view_models/application_view_model.dart';
import '../widgets/journey_activity_section.dart';
import '../widgets/journey_empty_states.dart';
import '../widgets/journey_explore_section.dart';
import '../widgets/journey_header.dart';
import '../widgets/journey_reupload_panel.dart';
import '../widgets/journey_review_pipeline_section.dart';
import '../widgets/journey_summary_card.dart';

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
    final selectedEdition =
        ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final eventId = selectedEdition?.id;
    final isAuthenticated = ref.read(authProvider).isAuthenticated;
    if (eventId == null) return;

    await Future.wait([
      ref.read(applicationViewModelProvider.notifier).loadForEvent(
            eventId,
            isAuthenticated: isAuthenticated,
            activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
          ),
      if (isAuthenticated)
        ref.read(identityProfileViewModelProvider.notifier).load(silent: true),
    ]);

    final journey = ref.read(applicationViewModelProvider).dataOrNull?.journey;
    await ref
        .read(notificationsViewModelProvider.notifier)
        .syncFromJourney(journey);
  }

  void _listenMilestoneTransitions() {
    ref.listen<ViewState<ApplicationDashboardData>>(
      applicationViewModelProvider,
      (prev, next) {
        final prevApp = prev?.dataOrNull?.application;
        final nextApp = next.dataOrNull?.application;
        if (prevApp == null || nextApp == null || prevApp.id != nextApp.id) {
          return;
        }
        const positiveSelection = {'SHORTLISTED', 'SELECTED', 'FINALIST', 'WINNER'};
        final nextOutcome =
            (nextApp.finalOutcome ?? nextApp.currentSelectionResult ?? '')
                .toUpperCase();
        final prevOutcome =
            (prevApp.finalOutcome ?? prevApp.currentSelectionResult ?? '')
                .toUpperCase();

        String? title;
        String? badge;
        String? message;
        IconData icon = Icons.emoji_events_rounded;
        Color accent = MkColors.champagne;

        if (!positiveSelection.contains(prevOutcome) &&
            positiveSelection.contains(nextOutcome)) {
          title = 'Congratulations!';
          badge = nextOutcome.replaceAll('_', ' ');
          message =
              'Your Miss Karnataka selection status has been updated to ${nextOutcome.replaceAll('_', ' ').toLowerCase()}.';
          icon = Icons.workspace_premium_rounded;
          accent = MkColors.champagne;
        } else if (prevApp.reviewState != 'VERIFIED' &&
            prevApp.reviewState != 'APPROVED' &&
            (nextApp.reviewState == 'VERIFIED' ||
                nextApp.reviewState == 'APPROVED')) {
          title = 'Application Verified!';
          badge = nextApp.contestantCode != null &&
                  nextApp.contestantCode!.isNotEmpty
              ? 'ENTRY · ${nextApp.contestantCode}'
              : 'ORGANIZER APPROVED';
          message =
              'All verification checks are complete and your application is officially approved for selection.';
          icon = Icons.verified_rounded;
          accent = MkColors.success;
        } else if (prevApp.identityVerificationState != 'VERIFIED' &&
            nextApp.identityVerificationState == 'VERIFIED') {
          title = 'KYC Verified!';
          badge = 'IDENTITY APPROVED';
          message =
              'Your identity verification has been approved by Miss Karnataka organizers.';
          icon = Icons.verified_user_rounded;
          accent = MkColors.success;
        }

        if (title != null && message != null && mounted) {
          final capturedTitle = title;
          final capturedBadge = badge;
          final capturedMessage = message;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            MkDialogs.celebrate(
              context,
              title: capturedTitle,
              badgeLabel: capturedBadge,
              message: capturedMessage,
              icon: icon,
              accentColor: accent,
              buttonLabel: 'Wonderful!',
            );
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _listenMilestoneTransitions();

    ref.listen<AuthSession>(authProvider, (prev, next) {
      final becameAuth = next.isAuthenticated && prev?.isAuthenticated != true;
      final switchedAccount =
          SessionSyncCoordinator.didSwitchAccount(prev, next);
      if (becameAuth || switchedAccount) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_refresh());
          }
        });
      }
    });

    ref.listen<String?>(selectedEditionIdProvider, (prevEventId, nextEventId) {
      if (nextEventId != null &&
          nextEventId != prevEventId &&
          ref.read(authProvider).isAuthenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_refresh());
          }
        });
      }
    });
    final auth = ref.watch(authProvider);
    final selectedEdition =
        ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;
    final eventId = ref.watch(selectedEditionIdProvider);
    final appState = ref.watch(applicationViewModelProvider);

    if (auth.isAuthenticated &&
        eventId != null &&
        appState is InitialState<ApplicationDashboardData>) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            ref.read(authProvider).isAuthenticated &&
            ref.read(applicationViewModelProvider)
                is InitialState<ApplicationDashboardData>) {
          unawaited(_refresh());
        }
      });
    }
    final idProfile = ref.watch(identityProfileViewModelProvider).dataOrNull;
    final payData = ref.watch(paymentsViewModelProvider).dataOrNull;
    final unreadCount = ref.watch(
      notificationsViewModelProvider.select((s) => s.unreadCount),
    );

    final editionName = selectedEdition?.title ?? 'Miss Karnataka';
    final editionSubtitle = selectedEdition?.editionLabel;

    return MkScaffold(
      body: !auth.isAuthenticated
            ? JourneyGateView(
                icon: Icons.person_outline_rounded,
                eyebrow: 'YOUR CONTESTANT ACCOUNT',
                title: 'Your journey starts here.',
                description:
                    'Sign in to start your application, upload portfolio & KYC documents, and track official updates.',
                primaryLabel: 'Sign In / Register',
                editionName: editionName,
                onPrimary: () => context.push(RoutePaths.auth),
              )
            : eventId == null
                ? JourneyGateView(
                    icon: Icons.event_available_outlined,
                    eyebrow: 'CHOOSE YOUR EDITION',
                    title: 'Select an edition to begin.',
                    description:
                        'Choose an active Miss Karnataka edition on Home to check eligibility and open your contestant application.',
                    primaryLabel: 'Explore editions',
                    editionName: 'No Edition Selected',
                    onPrimary: () => context.go(RoutePaths.home),
                  )
                : switch (appState) {
                    InitialState() ||
                    LoadingState() =>
                      const JourneyLoadingSkeleton(),
                    RecoverableErrorState(:final error, :final previousData)
                        when previousData == null =>
                      MkErrorState(
                        title: 'Could Not Load Journey',
                        message: error.message,
                        requestId: error.requestId,
                        onRetry: _refresh,
                      ),
                    _ => _buildJourneyContent(
                        context,
                        data: appState.dataOrNull!,
                        isSubmitting: appState.isSubmitting,
                        editionTitle: editionName,
                        editionSubtitle: editionSubtitle,
                        selectedEditionFeePaise:
                            selectedEdition?.activeFeeTotalPaise,
                        authDisplayName: auth.displayName,
                        idProfile: idProfile,
                        authoritativePaymentPaise:
                            payData?.authoritativeAmountPaise,
                        unreadAlertsCount: unreadCount,
                        offlineMessage: appState is RecoverableErrorState<
                                ApplicationDashboardData>
                            ? appState.error.message
                            : null,
                      ),
                  },
    );
  }

  Widget _buildJourneyContent(
    BuildContext context, {
    required ApplicationDashboardData data,
    required bool isSubmitting,
    required String editionTitle,
    String? editionSubtitle,
    int? selectedEditionFeePaise,
    String? authDisplayName,
    GovernmentIdProfile? idProfile,
    int? authoritativePaymentPaise,
    required int unreadAlertsCount,
    String? offlineMessage,
  }) {
    final app = data.application;
    final journey = data.journey;
    final activeFeePaise = data.activeFeeTotalPaise ?? selectedEditionFeePaise;
    final isFreeEdition = activeFeePaise == 0;
    final displayFeePaise = authoritativePaymentPaise ?? activeFeePaise;

    if (app == null) {
      return Column(
        children: [
          if (offlineMessage != null)
            MkOfflineBanner(message: offlineMessage, onRetry: _refresh),
          Expanded(
            child: RefreshIndicator.adaptive(
              color: MkColors.primaryPlum,
              backgroundColor: MkColors.surface,
              onRefresh: _refresh,
              child: JourneyNoApplicationView(
                editionName: editionTitle,
                editionSubtitle: editionSubtitle,
                rules: data.rules,
                isFreeEdition: isFreeEdition,
                onBeginEligibility: () => context.push(RoutePaths.eligibility),
              ),
            ),
          ),
        ],
      );
    }

    final checklist = ApplicationChecklistSummary.build(
      app,
      data.rules,
      activeFeeTotalPaise: activeFeePaise,
    );
    final reuploadItems = JourneyReuploadPanel.collectRequests(
      app,
      identityReviewNotes: idProfile?.reviewNotes,
    );

    final hasReupload = reuploadItems.isNotEmpty ||
        app.reviewState == 'REUPLOAD_REQUESTED' ||
        app.identityVerificationState == 'REUPLOAD_REQUESTED';

    final showOrganizerReview = JourneyReviewSummaryCard.shouldShowFor(app);
    final showLatestUpdate = journey != null && journey.timeline.isNotEmpty;
    final canWithdraw = app.applicationState != 'WITHDRAWN' &&
        app.applicationState != 'WITHDRAWAL_REQUESTED';

    return Column(
      children: [
        if (offlineMessage != null)
          MkOfflineBanner(message: offlineMessage, onRetry: _refresh),
        Expanded(
          child: RefreshIndicator.adaptive(
            color: MkColors.primaryPlum,
            backgroundColor: MkColors.surface,
            onRefresh: _refresh,
            child: MkPageScroll(
              topPadding: 14,
              bottomPadding: MkPageScroll.floatingNavClearance(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A. Clean Demo Header
                  JourneyHeader(
                    editionName: editionTitle,
                    editionSubtitle: editionSubtitle,
                    unreadAlertsCount: unreadAlertsCount,
                    onAlertsTap: () => context.push(RoutePaths.notifications),
                    onWithdrawTap: canWithdraw
                        ? () => _confirmAndOpenWithdrawal(
                              context,
                              data.eventId,
                              app.id,
                            )
                        : null,
                  ),

                  // Priority State: Organizer Re-upload Request
                  if (hasReupload) ...[
                    const SizedBox(height: 16),
                    JourneyReuploadPanel(
                      items: reuploadItems,
                      reviewStateLabel: app.reviewState,
                      onFixPortfolio: () => context.push(RoutePaths.portfolio),
                      onFixIdentity: () => context.push(RoutePaths.documents),
                    ),
                  ],

                  // B. Dark-Ink Progress Hero + Visible Vertical Demo Timeline
                  const SizedBox(height: 20),
                  JourneySummaryCard(
                    app: app,
                    checklist: checklist,
                    reuploadItems: reuploadItems,
                    isFreeEdition: isFreeEdition,
                    fallbackName: authDisplayName,
                    rulesLoaded: data.rules != null,
                    authoritativeFeePaise: displayFeePaise,
                    isSubmitting: isSubmitting,
                    onOpenStep: (stepId) => _openStep(context, stepId),
                    onSubmitFree: () => _executeSubmission(
                      context,
                      data.eventId,
                      app.id,
                    ),
                    onConfirmLockAndPay: () => _confirmLockForPayment(
                      context,
                      data.eventId,
                      app.id,
                      isFreeEdition: isFreeEdition,
                    ),
                    onOpenPayment: () => context.push(RoutePaths.payment),
                    onOpenReuploadPortfolio: () =>
                        context.push(RoutePaths.portfolio),
                    onOpenReuploadIdentity: () =>
                        context.push(RoutePaths.documents),
                  ),

                  // C. Organizer Review Summary + Explore Your Submission Bento
                  if (showOrganizerReview) ...[
                    const SizedBox(height: 14),
                    JourneyReviewSummaryCard(
                      app: app,
                      timeline: journey?.timeline ?? const [],
                    ),
                    if (app.isSubmitted) ...[
                      const SizedBox(height: 16),
                      JourneyExploreSection(
                        app: app,
                        idProfile: idProfile,
                        rules: data.rules,
                        isFreeEdition: isFreeEdition,
                        authoritativeFeePaise: displayFeePaise,
                        onOpenPortfolio: () =>
                            context.push(RoutePaths.portfolio),
                        onOpenKyc: () => context.push(
                          app.identityVerificationState == 'VERIFIED'
                              ? RoutePaths.kycStatus
                              : RoutePaths.documents,
                        ),
                        onOpenEvents: () => context.go(RoutePaths.events),
                      ),
                    ],
                  ],

                  // D. Single Latest Update + View all updates link to Alerts
                  if (showLatestUpdate) ...[
                    const SizedBox(height: 14),
                    JourneyLatestUpdateCard(
                      timeline: journey.timeline,
                      onViewAllUpdates: () =>
                          context.push(RoutePaths.notifications),
                    ),
                  ],
                ],
              ),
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
          ? 'Registration fee is waived (₹0) for this edition. Submitting will lock your draft and immediately issue your Contestant ID. Ready to submit?'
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
      final submittedApp =
          ref.read(applicationViewModelProvider).dataOrNull?.application;
      if (submittedApp?.applicationState == 'SUBMITTED') {
        final code = submittedApp?.contestantCode?.trim();
        await MkDialogs.celebrate(
          context,
          title: 'Application Submitted!',
          badgeLabel: code != null && code.isNotEmpty
              ? 'ENTRY · $code'
              : 'FEE WAIVER ENTRY',
          message:
              'Congratulations! Your Miss Karnataka application is officially submitted under the registration fee waiver.',
          icon: Icons.workspace_premium_rounded,
          accentColor: MkColors.champagne,
          buttonLabel: 'Track Journey',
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

  Future<void> _confirmAndOpenWithdrawal(
    BuildContext context,
    String eventId,
    String applicationId,
  ) async {
    final confirmed = await MkDialogs.confirm(
      context,
      title: 'Request withdrawal?',
      message:
          'This will start the official application withdrawal process. Once confirmed, editing and submission actions are disabled.',
      confirmLabel: 'Continue',
      cancelLabel: 'Keep application',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final withdrawn = await MkDialogs.showSheet<bool>(
      context,
      eyebrow: 'APPLICATION WITHDRAWAL',
      title: 'Withdraw from Edition',
      child: JourneyWithdrawSheetBody(
        onConfirm: (reason) =>
            ref.read(applicationViewModelProvider.notifier).requestWithdrawal(
                  eventId: eventId,
                  applicationId: applicationId,
                  reason: reason,
                ),
      ),
    );

    if (!context.mounted) return;
    if (withdrawn == true) {
      MkDialogs.showSnackBar(
        context,
        'Application withdrawal request submitted.',
      );
      await _refresh();
    } else if (withdrawn == false) {
      final err = ref.read(applicationViewModelProvider);
      if (err is RecoverableErrorState<ApplicationDashboardData>) {
        MkDialogs.showSnackBar(context, err.error.message, isError: true);
      }
    }
  }
}
