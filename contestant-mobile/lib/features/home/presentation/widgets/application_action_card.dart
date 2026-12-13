import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../application/data/models/application_models.dart';
import '../../../application/domain/eligibility_rules_domain.dart';
import '../../../home/data/models/public_models.dart';

/// Floating Pastel Couture Journey Bento bridging the Hero Card and The Season.
class ContestantStatusBand extends StatelessWidget {
  const ContestantStatusBand({
    super.key,
    required this.edition,
    required this.isAuthenticated,
    required this.application,
    required this.checklist,
    this.authoritativeFeePaise,
    this.applicationErrorMessage,
    required this.onNavigateRoute,
    this.onRetryApplication,
  });

  final EditionSummary edition;
  final bool isAuthenticated;
  final ApplicationModel? application;
  final ApplicationChecklistSummary? checklist;
  final int? authoritativeFeePaise;
  final String? applicationErrorMessage;
  final ValueChanged<String> onNavigateRoute;
  final VoidCallback? onRetryApplication;

  HomeStatusSpec resolveSpec() => resolveHomeStatusSpec(
        edition: edition,
        isAuthenticated: isAuthenticated,
        application: application,
        checklist: checklist,
        authoritativeFeePaise: authoritativeFeePaise,
        applicationErrorMessage: applicationErrorMessage,
        onNavigateRoute: onNavigateRoute,
        onRetryApplication: onRetryApplication,
      );

  static HomeStatusSpec resolveHomeStatusSpec({
    required EditionSummary edition,
    required bool isAuthenticated,
    required ApplicationModel? application,
    required ApplicationChecklistSummary? checklist,
    int? authoritativeFeePaise,
    String? applicationErrorMessage,
    required ValueChanged<String> onNavigateRoute,
    VoidCallback? onRetryApplication,
  }) {
    return _resolveSpecHelper(
      edition: edition,
      isAuthenticated: isAuthenticated,
      application: application,
      checklist: checklist,
      authoritativeFeePaise: authoritativeFeePaise,
      applicationErrorMessage: applicationErrorMessage,
      onNavigateRoute: onNavigateRoute,
      onRetryApplication: onRetryApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = resolveSpec();
    final radius = BorderRadius.circular(32);

    return MkPressScale(
      enabled: vm.onPressed != null,
      pressedScale: 0.96,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: vm.onPressed,
              borderRadius: radius,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite.withValues(alpha: 0.86),
                  borderRadius: radius,
                  border: Border.all(color: MkColors.pureWhite, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: MkColors.softViolet.withValues(alpha: 0.08),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
              child: Row(
                children: [
                  _CircularStepRing(
                    progress: vm.progressValue ??
                        (vm.badgeLabel == 'SUBMITTED' ? 1.0 : 0.0),
                    centerLabel: vm.progressValue != null
                        ? (checklist != null
                            ? '${checklist!.completedCount}/${checklist!.totalCount}'
                            : '${(vm.progressValue! * 100).round()}%')
                        : null,
                    centerIcon: vm.progressValue == null
                        ? (vm.ctaIcon ?? Icons.auto_awesome_rounded)
                        : null,
                    accentColor: vm.accentColor,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                vm.badgeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MkTypography.eyebrow.copyWith(
                                  color: vm.accentColor,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            if (vm.rightMetric != null) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  vm.rightMetric!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MkTypography.caption.copyWith(
                                    color: MkColors.primaryInk
                                        .withValues(alpha: 0.65),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          vm.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MkTypography.serifDisplayFont(
                            color: MkColors.primaryInk,
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                        if (vm.subtitle != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            vm.subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.body.copyWith(
                              color: MkColors.primaryInk.withValues(alpha: 0.6),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: MkColors.canvas,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: vm.accentColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  static HomeStatusSpec _resolveSpecHelper({
    required EditionSummary edition,
    required bool isAuthenticated,
    required ApplicationModel? application,
    required ApplicationChecklistSummary? checklist,
    int? authoritativeFeePaise,
    String? applicationErrorMessage,
    required ValueChanged<String> onNavigateRoute,
    VoidCallback? onRetryApplication,
  }) {
    if (!isAuthenticated) {
      return HomeStatusSpec(
        badgeLabel: 'APPLICANTS',
        accentColor: MkColors.softViolet,
        title: 'Begin your contestant entry',
        subtitle: 'Sign in to register for ${edition.title}.',
        ctaLabel: 'Sign In / Register',
        ctaIcon: Icons.person_outline_rounded,
        onPressed: () => onNavigateRoute(RoutePaths.auth),
      );
    }

    if (applicationErrorMessage != null && application == null) {
      return HomeStatusSpec(
        badgeLabel: 'SYNC ERROR',
        accentColor: MkColors.liveCoral,
        title: 'Application status unavailable',
        subtitle: applicationErrorMessage,
        ctaLabel: 'Retry Sync',
        ctaIcon: Icons.refresh_rounded,
        onPressed: onRetryApplication,
      );
    }

    final app = application;
    if (app == null) {
      return HomeStatusSpec(
        badgeLabel: 'GET STARTED',
        accentColor: MkColors.softViolet,
        title: 'Check eligibility first',
        subtitle: 'Confirm criteria to unlock your application draft.',
        ctaLabel: 'Check Eligibility & Begin',
        ctaIcon: Icons.verified_user_outlined,
        onPressed: () => onNavigateRoute(RoutePaths.eligibility),
      );
    }

    if (app.isWithdrawnOrRequested) {
      final isRequested = app.applicationState == 'WITHDRAWAL_REQUESTED';
      return HomeStatusSpec(
        badgeLabel: isRequested ? 'WITHDRAWAL REQUESTED' : 'WITHDRAWN',
        accentColor: MkColors.liveCoral,
        title: isRequested
            ? 'Withdrawal request recorded'
            : 'Application withdrawn',
        subtitle: 'Editing and submission actions are locked.',
        ctaLabel: 'View Timeline',
        ctaIcon: Icons.history_rounded,
        onPressed: () => onNavigateRoute(RoutePaths.journey),
      );
    }

    if (app.isSubmitted) {
      final total = checklist?.totalCount ?? 5;
      final completed = checklist?.completedCount ?? total;
      final hasCode =
          app.contestantCode != null && app.contestantCode!.trim().isNotEmpty;

      final needsReupload = app.reviewState == 'REUPLOAD_REQUESTED' ||
          app.identityVerificationState == 'REUPLOAD_REQUESTED' ||
          app.assets.any((a) => a.needsReupload);

      final reviewExplanation = switch (app.reviewState) {
        _ when needsReupload => 'Organizer requested a media update',
        'VERIFIED' => 'Organizer verification complete',
        'NOT_APPROVED' => 'Application not approved in review',
        'IN_REVIEW' || 'UNDER_REVIEW' => 'Organizer review in progress',
        _ => 'Queued for organizer verification',
      };

      return HomeStatusSpec(
        badgeLabel: 'SUBMITTED',
        accentColor: needsReupload ? MkColors.warning : MkColors.success,
        rightMetric: hasCode ? app.contestantCode!.trim() : null,
        title: '$completed/$total completed',
        subtitle: reviewExplanation,
        progressValue: 1.0,
        ctaLabel: 'Track Journey',
        ctaIcon: Icons.route_outlined,
        onPressed: () => onNavigateRoute(RoutePaths.journey),
      );
    }

    final effectiveFee = authoritativeFeePaise ?? edition.activeFeeTotalPaise;
    final isFree = effectiveFee == 0 || edition.isFreeEntry;
    final feeLabel = _formatInr(effectiveFee);

    if (app.isPaymentRequired) {
      return HomeStatusSpec(
        badgeLabel: isFree ? 'READY TO SUBMIT' : 'PAYMENT DUE',
        accentColor: isFree ? MkColors.success : MkColors.warning,
        rightMetric: !isFree ? feeLabel : '₹0 WAIVED',
        title: isFree
            ? 'Confirm final submission'
            : 'Complete payment${feeLabel != null ? ' ($feeLabel)' : ''}',
        subtitle: isFree
            ? 'Draft locked with waived registration fee.'
            : 'Draft locked. Complete INR Razorpay checkout.',
        progressValue: 1.0,
        ctaLabel: isFree ? 'Confirm Submission' : 'Pay Registration Fee',
        ctaIcon: isFree
            ? Icons.check_circle_outline_rounded
            : Icons.payments_outlined,
        onPressed: () => onNavigateRoute(
          isFree ? RoutePaths.journey : RoutePaths.payment,
        ),
      );
    }

    if (app.isManualEligibilityReview) {
      return HomeStatusSpec(
        badgeLabel: 'MANUAL REVIEW',
        accentColor: MkColors.softViolet,
        title: 'Eligibility verification pending',
        subtitle: 'Organizers are reviewing your domicile criteria.',
        ctaLabel: 'View Review Status',
        ctaIcon: Icons.hourglass_top_rounded,
        onPressed: () => onNavigateRoute(RoutePaths.journey),
      );
    }

    if (app.isEditable && checklist != null && checklist.readyToSubmit) {
      return HomeStatusSpec(
        badgeLabel: 'READY TO SUBMIT',
        accentColor: MkColors.success,
        rightMetric: '${checklist.completedCount}/${checklist.totalCount}',
        title: 'Ready to lock and submit',
        subtitle: isFree
            ? 'All steps verified. Submit directly for ₹0.'
            : 'All steps verified${feeLabel != null ? ' · $feeLabel registration fee' : ''}.',
        progressValue: checklist.progress.clamp(0.0, 1.0),
        ctaLabel: 'Review and Submit',
        ctaIcon: Icons.task_alt_rounded,
        onPressed: () => onNavigateRoute(RoutePaths.journey),
      );
    }

    final completed = checklist?.completedCount ?? 0;
    final total = checklist?.totalCount ?? 5;
    final progress = (checklist?.progress ?? 0.0).clamp(0.0, 1.0);
    final nextStep = checklist?.currentStep;
    final nextRoute = switch (nextStep?.id) {
      'eligibility' => RoutePaths.eligibility,
      'profile' => RoutePaths.registration,
      'portfolio' => RoutePaths.portfolio,
      'documents' => RoutePaths.documents,
      _ => RoutePaths.journey,
    };

    return HomeStatusSpec(
      badgeLabel: 'DRAFT IN PROGRESS',
      accentColor: MkColors.softViolet,
      rightMetric: '$completed/$total completed',
      title: nextStep != null
          ? 'Next: ${nextStep.title}'
          : 'Continue your application',
      subtitle: nextStep?.subtitle ?? 'Complete your next registration step.',
      progressValue: progress,
      ctaLabel: 'Continue Application',
      ctaIcon: Icons.arrow_forward_rounded,
      onPressed: () => onNavigateRoute(nextRoute),
    );
  }

  static String? _formatInr(int? paise) {
    if (paise == null) return null;
    if (paise == 0) return '₹0';
    final fmt = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: paise % 100 == 0 ? 0 : 2,
    );
    return fmt.format(paise / 100.0);
  }
}

class _CircularStepRing extends StatelessWidget {
  const _CircularStepRing({
    required this.progress,
    this.centerLabel,
    this.centerIcon,
    required this.accentColor,
  });

  final double progress;
  final String? centerLabel;
  final IconData? centerIcon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              strokeWidth: 7.5,
              backgroundColor: MkColors.canvas,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              strokeCap: StrokeCap.round,
            ),
          ),
          if (centerLabel != null)
            Text(
              centerLabel!,
              style: MkTypography.label.copyWith(
                color: MkColors.primaryInk,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            )
          else if (centerIcon != null)
            Icon(centerIcon, color: accentColor, size: 24),
        ],
      ),
    );
  }
}

@immutable
class HomeStatusSpec {
  const HomeStatusSpec({
    required this.badgeLabel,
    required this.accentColor,
    required this.title,
    this.subtitle,
    this.rightMetric,
    this.progressValue,
    this.ctaLabel,
    this.ctaIcon,
    this.onPressed,
  });

  final String badgeLabel;
  final Color accentColor;
  final String title;
  final String? subtitle;
  final String? rightMetric;
  final double? progressValue;
  final String? ctaLabel;
  final IconData? ctaIcon;
  final VoidCallback? onPressed;
}
