import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../application/data/models/application_models.dart';
import '../../../application/domain/eligibility_rules_domain.dart';
import '../../../home/data/models/public_models.dart';

/// Floating Light Frosted Contestant Application Summary bridging the dark
/// Luminous canopy and bright Mist feed canvas cleanly with zero redundant copy.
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

  @override
  Widget build(BuildContext context) {
    final vm = _resolveSpec();

    return MkGlassSurface(
      variant: MkGlassVariant.lightFrosted,
      enableBlur: true,
      blurSigma: 12,
      borderRadius: MkRadii.xlAll,
      shadows: MkShadows.floatingGlass,
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MkStatusBadge(
                label: vm.badgeLabel,
                tone: vm.badgeTone,
                compact: true,
              ),
              const Spacer(),
              if (vm.rightMetric != null)
                Text(
                  vm.rightMetric!,
                  style: MkTypography.caption.copyWith(
                    color: MkColors.royalViolet,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            vm.title,
            style: MkTypography.serifDisplayFont(
              color: MkColors.primaryInk,
              fontSize: 21,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
          if (vm.subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              vm.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.body.copyWith(
                color: MkColors.secondaryInk,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
          if (vm.progressValue != null) ...[
            const SizedBox(height: 10),
            MkProgressBar(value: vm.progressValue!, height: 4.5),
          ],
          if (vm.ctaLabel != null && vm.onPressed != null) ...[
            const SizedBox(height: 14),
            if (vm.useSecondaryCta)
              MkSecondaryButton(
                label: vm.ctaLabel!,
                icon: vm.ctaIcon,
                onPressed: vm.onPressed,
              )
            else
              MkPrimaryButton(
                label: vm.ctaLabel!,
                icon: vm.ctaIcon,
                onPressed: vm.onPressed,
              ),
          ],
        ],
      ),
    );
  }

  _StatusBandSpec _resolveSpec() {
    if (!isAuthenticated) {
      return _StatusBandSpec(
        badgeLabel: 'APPLICANTS',
        badgeTone: MkBadgeTone.gold,
        title: 'Begin your contestant entry',
        subtitle:
            'Sign in to verify eligibility and register for ${edition.title}.',
        ctaLabel: 'Sign In / Register',
        ctaIcon: Icons.arrow_forward_rounded,
        onPressed: () => onNavigateRoute(RoutePaths.auth),
      );
    }

    if (applicationErrorMessage != null && application == null) {
      return _StatusBandSpec(
        badgeLabel: 'SYNC ERROR',
        badgeTone: MkBadgeTone.error,
        title: 'Application status unavailable',
        subtitle: applicationErrorMessage!,
        ctaLabel: 'Retry Sync',
        ctaIcon: Icons.refresh_rounded,
        onPressed: onRetryApplication,
      );
    }

    final app = application;
    if (app == null) {
      return _StatusBandSpec(
        badgeLabel: 'GET STARTED',
        badgeTone: MkBadgeTone.plum,
        title: 'Check eligibility first',
        subtitle: 'Confirm criteria to unlock your application draft.',
        ctaLabel: 'Check Eligibility & Begin',
        ctaIcon: Icons.verified_user_outlined,
        onPressed: () => onNavigateRoute(RoutePaths.eligibility),
      );
    }

    if (app.isWithdrawnOrRequested) {
      final isRequested = app.applicationState == 'WITHDRAWAL_REQUESTED';
      return _StatusBandSpec(
        badgeLabel: isRequested ? 'WITHDRAWAL REQUESTED' : 'WITHDRAWN',
        badgeTone: MkBadgeTone.error,
        title: isRequested
            ? 'Withdrawal request recorded'
            : 'Application withdrawn',
        subtitle: 'Editing and submission actions are locked.',
        ctaLabel: 'View Timeline',
        ctaIcon: Icons.history_rounded,
        useSecondaryCta: true,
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

      return _StatusBandSpec(
        badgeLabel: 'SUBMITTED',
        badgeTone: MkBadgeTone.success,
        rightMetric: hasCode ? app.contestantCode!.trim() : null,
        title: '$completed/$total completed',
        subtitle: reviewExplanation,
        ctaLabel: 'Track Journey',
        ctaIcon: Icons.route_outlined,
        useSecondaryCta: !needsReupload,
        onPressed: () => onNavigateRoute(RoutePaths.journey),
      );
    }

    final effectiveFee = authoritativeFeePaise ?? edition.activeFeeTotalPaise;
    final isFree = effectiveFee == 0 || edition.isFreeEntry;
    final feeLabel = _formatInr(effectiveFee);

    if (app.isPaymentRequired) {
      return _StatusBandSpec(
        badgeLabel: isFree ? 'READY TO SUBMIT' : 'PAYMENT DUE',
        badgeTone: isFree ? MkBadgeTone.success : MkBadgeTone.warning,
        rightMetric: !isFree ? feeLabel : '₹0 WAIVED',
        title: isFree
            ? 'Confirm final submission'
            : 'Complete payment${feeLabel != null ? ' ($feeLabel)' : ''}',
        subtitle: isFree
            ? 'Draft locked with waived registration fee.'
            : 'Draft locked. Complete INR Razorpay checkout.',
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
      return _StatusBandSpec(
        badgeLabel: 'MANUAL REVIEW',
        badgeTone: MkBadgeTone.plum,
        title: 'Eligibility verification pending',
        subtitle: 'Organizers are reviewing your domicile criteria.',
        ctaLabel: 'View Review Status',
        ctaIcon: Icons.hourglass_top_rounded,
        useSecondaryCta: true,
        onPressed: () => onNavigateRoute(RoutePaths.journey),
      );
    }

    if (app.isEditable && checklist != null && checklist!.readyToSubmit) {
      return _StatusBandSpec(
        badgeLabel: 'READY TO SUBMIT',
        badgeTone: MkBadgeTone.success,
        rightMetric: '${checklist!.completedCount}/${checklist!.totalCount}',
        title: 'Ready to lock and submit',
        subtitle: isFree
            ? 'All steps verified. Submit directly for ₹0.'
            : 'All steps verified${feeLabel != null ? ' · $feeLabel registration fee' : ''}.',
        progressValue: checklist!.progress.clamp(0.0, 1.0),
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

    return _StatusBandSpec(
      badgeLabel: 'DRAFT',
      badgeTone: MkBadgeTone.gold,
      rightMetric: '$completed/$total completed',
      title: nextStep != null
          ? 'Next: ${nextStep.title}'
          : 'Continue your application',
      subtitle: nextStep?.subtitle,
      progressValue: progress,
      ctaLabel: 'Continue Application',
      ctaIcon: Icons.arrow_forward_rounded,
      onPressed: () => onNavigateRoute(nextRoute),
    );
  }

  String? _formatInr(int? paise) {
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

class _StatusBandSpec {
  const _StatusBandSpec({
    required this.badgeLabel,
    required this.badgeTone,
    required this.title,
    this.subtitle,
    this.rightMetric,
    this.progressValue,
    this.ctaLabel,
    this.ctaIcon,
    this.useSecondaryCta = false,
    this.onPressed,
  });

  final String badgeLabel;
  final MkBadgeTone badgeTone;
  final String title;
  final String? subtitle;
  final String? rightMetric;
  final double? progressValue;
  final String? ctaLabel;
  final IconData? ctaIcon;
  final bool useSecondaryCta;
  final VoidCallback? onPressed;
}
