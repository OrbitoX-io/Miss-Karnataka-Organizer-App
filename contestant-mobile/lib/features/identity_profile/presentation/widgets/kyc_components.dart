import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_timeline_item.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/identity_profile_models.dart';

enum CanonicalKycStatus {
  notStarted,
  incomplete,
  pendingReview,
  underReview,
  actionRequired,
  verified,
  rejected,
}

class KycStatusPresentation {
  const KycStatusPresentation({
    required this.status,
    required this.label,
    required this.displayMessage,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final CanonicalKycStatus status;
  final String label;
  final String displayMessage;
  final IconData icon;
  final Color foreground;
  final Color background;
  final Color border;
}

CanonicalKycStatus parseCanonicalKycStatus(
  String? raw, {
  bool exists = true,
  bool hasIncompleteDetails = false,
}) {
  if (!exists && (raw == null || raw == 'NOT_STARTED')) {
    return hasIncompleteDetails
        ? CanonicalKycStatus.incomplete
        : CanonicalKycStatus.notStarted;
  }
  switch (raw) {
    case 'VERIFIED':
      return CanonicalKycStatus.verified;
    case 'UNDER_REVIEW':
      return CanonicalKycStatus.underReview;
    case 'REUPLOAD_REQUESTED':
    case 'ACTION_REQUIRED':
      return CanonicalKycStatus.actionRequired;
    case 'REJECTED':
      return CanonicalKycStatus.rejected;
    case 'INCOMPLETE':
      return CanonicalKycStatus.incomplete;
    case 'PENDING_REVIEW':
      return hasIncompleteDetails
          ? CanonicalKycStatus.incomplete
          : CanonicalKycStatus.pendingReview;
    case 'NOT_STARTED':
    default:
      return hasIncompleteDetails
          ? CanonicalKycStatus.incomplete
          : CanonicalKycStatus.notStarted;
  }
}

KycStatusPresentation kycPresentationFor(CanonicalKycStatus status) {
  return switch (status) {
    CanonicalKycStatus.notStarted => const KycStatusPresentation(
        status: CanonicalKycStatus.notStarted,
        label: 'Not Started',
        displayMessage: 'Complete your KYC',
        icon: Icons.radio_button_unchecked_rounded,
        foreground: MkColors.secondaryInk,
        background: MkColors.softSurface,
        border: MkColors.border,
      ),
    CanonicalKycStatus.incomplete => const KycStatusPresentation(
        status: CanonicalKycStatus.incomplete,
        label: 'Incomplete',
        displayMessage: 'Your KYC details are incomplete',
        icon: Icons.warning_amber_rounded,
        foreground: MkColors.warning,
        background: MkColors.warningPale,
        border: Color(0xFFF0D5A0),
      ),
    CanonicalKycStatus.pendingReview => const KycStatusPresentation(
        status: CanonicalKycStatus.pendingReview,
        label: 'Pending Review',
        displayMessage: 'KYC Submitted — Pending Review',
        icon: Icons.schedule_rounded,
        foreground: MkColors.warning,
        background: MkColors.champagneGlow,
        border: Color(0xFFE2CEB2),
      ),
    CanonicalKycStatus.underReview => const KycStatusPresentation(
        status: CanonicalKycStatus.underReview,
        label: 'Under Review',
        displayMessage: 'Your KYC is currently under review',
        icon: Icons.sync_rounded,
        foreground: MkColors.info,
        background: MkColors.infoPale,
        border: Color(0xFFC9D9F0),
      ),
    CanonicalKycStatus.actionRequired => const KycStatusPresentation(
        status: CanonicalKycStatus.actionRequired,
        label: 'Action Required',
        displayMessage: 'Action Required — Update Your KYC',
        icon: Icons.error_outline_rounded,
        foreground: Color(0xFFC2410C),
        background: Color(0xFFFFF3EC),
        border: Color(0xFFF6C8B0),
      ),
    CanonicalKycStatus.verified => const KycStatusPresentation(
        status: CanonicalKycStatus.verified,
        label: 'KYC Verified',
        displayMessage: 'KYC Verified',
        icon: Icons.check_circle_rounded,
        foreground: MkColors.success,
        background: MkColors.successPale,
        border: Color(0xFFBFE0CD),
      ),
    CanonicalKycStatus.rejected => const KycStatusPresentation(
        status: CanonicalKycStatus.rejected,
        label: 'Not Approved',
        displayMessage: 'KYC Not Approved',
        icon: Icons.cancel_rounded,
        foreground: MkColors.error,
        background: MkColors.errorPale,
        border: Color(0xFFECCAC8),
      ),
  };
}

/// Whether KYC documents can be uploaded or updated in the form.
/// Once submitted (`pendingReview`, `underReview`, or `verified`), editing is
/// locked and Update KYC actions remain hidden unless rejected/action-required.
bool kycCanUpdate(CanonicalKycStatus status) {
  return switch (status) {
    CanonicalKycStatus.notStarted ||
    CanonicalKycStatus.incomplete ||
    CanonicalKycStatus.actionRequired ||
    CanonicalKycStatus.rejected =>
      true,
    CanonicalKycStatus.pendingReview ||
    CanonicalKycStatus.underReview ||
    CanonicalKycStatus.verified =>
      false,
  };
}

/// Canonical pill badge rendering matching icon semantics + readable status text.
class KycStatusBadge extends StatelessWidget {
  const KycStatusBadge({
    super.key,
    required this.status,
    this.showFullMessage = false,
    this.compact = false,
  });

  final CanonicalKycStatus status;
  final bool showFullMessage;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final meta = kycPresentationFor(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: meta.background,
        borderRadius: MkRadii.pillAll,
        border: Border.all(color: meta.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            meta.icon,
            size: compact ? 13 : 15,
            color: meta.foreground,
          ),
          const SizedBox(width: 5),
          Text(
            showFullMessage ? meta.displayMessage : meta.label,
            style: MkTypography.caption.copyWith(
              fontSize: compact ? 10.5 : 11.5,
              color: meta.foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays server-backed or live-computed KYC checklist steps with supplied ticks.
/// Explicitly distinguishes supplied form items from organizer KYC verification.
class KycChecklist extends StatelessWidget {
  const KycChecklist({
    super.key,
    required this.steps,
    required this.completedSteps,
    required this.totalSteps,
    required this.verificationStatus,
    this.onStepTap,
  });

  final List<KycChecklistStepData> steps;
  final int completedSteps;
  final int totalSteps;
  final CanonicalKycStatus verificationStatus;
  final ValueChanged<String>? onStepTap;

  @override
  Widget build(BuildContext context) {
    final isVerified = verificationStatus == CanonicalKycStatus.verified;
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('KYC CHECKLIST', style: MkTypography.eyebrow),
                    const SizedBox(height: 2),
                    Text(
                      '$completedSteps of $totalSteps steps completed',
                      style: MkTypography.cardTitle,
                    ),
                  ],
                ),
              ),
              KycStatusBadge(status: verificationStatus, compact: true),
            ],
          ),
          const SizedBox(height: MkSpacing.xs),
          Text(
            'A tick beside a step confirms you supplied that detail. Only organizer approval grants the green KYC Verified badge.',
            style: MkTypography.caption.copyWith(color: MkColors.secondaryInk),
          ),
          const SizedBox(height: MkSpacing.sm),
          ...steps.map((step) {
            final row = Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    step.completed
                        ? Icons.check_circle_outline_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: step.completed
                        ? MkColors.softViolet
                        : MkColors.secondaryInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      step.label,
                      style: MkTypography.body.copyWith(
                        fontSize: 13,
                        fontWeight:
                            step.completed ? FontWeight.w600 : FontWeight.w400,
                        color: step.completed
                            ? MkColors.primaryInk
                            : MkColors.secondaryInk,
                      ),
                    ),
                  ),
                  if (!step.completed && step.required && onStepTap != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MkColors.mist,
                        borderRadius: MkRadii.pillAll,
                      ),
                      child: Text(
                        'Complete',
                        style: MkTypography.caption.copyWith(
                          color: MkColors.softViolet,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            );
            if (!step.completed && onStepTap != null) {
              return InkWell(
                borderRadius: MkRadii.smAll,
                onTap: () => onStepTap!(step.key),
                child: row,
              );
            }
            return row;
          }),
          const Divider(height: MkSpacing.md),
          Row(
            children: [
              Icon(
                isVerified
                    ? Icons.check_circle_rounded
                    : kycPresentationFor(verificationStatus).icon,
                size: 18,
                color: kycPresentationFor(verificationStatus).foreground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Organizer Verification: ${kycPresentationFor(verificationStatus).displayMessage}',
                  style: MkTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: kycPresentationFor(verificationStatus).foreground,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class KycProgressCard extends StatelessWidget {
  const KycProgressCard({
    super.key,
    required this.title,
    required this.status,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final CanonicalKycStatus status;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final meta = kycPresentationFor(status);
    return Container(
      padding: const EdgeInsets.all(MkSpacing.sm),
      decoration: BoxDecoration(
        color: meta.background,
        borderRadius: MkRadii.mdAll,
        border: Border.all(color: meta.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(meta.icon, color: meta.foreground, size: 22),
          const SizedBox(width: MkSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: MkTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: meta.foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style:
                      MkTypography.caption.copyWith(color: MkColors.primaryInk),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class KycStatusTimeline extends StatelessWidget {
  const KycStatusTimeline({
    super.key,
    required this.entries,
    required this.formatTimestamp,
  });

  final List<KycTimelineEntry> entries;
  final String Function(DateTime) formatTimestamp;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Text(
        'No KYC review history recorded yet.',
        style: MkTypography.caption,
      );
    }

    return Column(
      children: [
        for (int i = 0; i < entries.length; i++)
          MkTimelineItem(
            title: entries[i].title,
            subtitle: entries[i].subtitle,
            timestamp: formatTimestamp(entries[i].timestamp),
            badgeText: 'v${entries[i].versionNumber}',
            isLast: i == entries.length - 1,
            dotColor: kycPresentationFor(
              parseCanonicalKycStatus(entries[i].status),
            ).foreground,
          ),
      ],
    );
  }
}
