import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';
import 'journey_checklist_section.dart';
import 'journey_reupload_panel.dart';

/// Group B: Unified compact Application Summary Card combining application status,
/// contestant code, thin progress bar, primary next action, and progressive
/// "View checklist" disclosure.
class JourneySummaryCard extends StatefulWidget {
  const JourneySummaryCard({
    super.key,
    required this.app,
    required this.checklist,
    required this.reuploadItems,
    required this.isFreeEdition,
    this.fallbackName,
    this.rulesLoaded = true,
    this.authoritativeFeePaise,
    this.isSubmitting = false,
    required this.onOpenStep,
    required this.onSubmitFree,
    required this.onConfirmLockAndPay,
    required this.onOpenPayment,
    this.onOpenReuploadPortfolio,
    this.onOpenReuploadIdentity,
  });

  final ApplicationModel app;
  final ApplicationChecklistSummary checklist;
  final List<JourneyReuploadItem> reuploadItems;
  final bool isFreeEdition;
  final String? fallbackName;
  final bool rulesLoaded;
  final int? authoritativeFeePaise;
  final bool isSubmitting;
  final ValueChanged<String> onOpenStep;
  final VoidCallback onSubmitFree;
  final VoidCallback onConfirmLockAndPay;
  final VoidCallback onOpenPayment;
  final VoidCallback? onOpenReuploadPortfolio;
  final VoidCallback? onOpenReuploadIdentity;

  @override
  State<JourneySummaryCard> createState() => _JourneySummaryCardState();
}

class _JourneySummaryCardState extends State<JourneySummaryCard> {
  bool _checklistExpanded = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final checklist = widget.checklist;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasCompleteMetrics = widget.rulesLoaded && checklist.totalCount > 0;
    final clampedProgress = hasCompleteMetrics
        ? checklist.progress.clamp(0.0, 1.0).toDouble()
        : 0.0;

    final resolvedName = _firstNonEmpty([
      app.fullName,
      app.preferredDisplayName,
      widget.fallbackName,
    ]);
    final hasCode =
        app.contestantCode != null && app.contestantCode!.trim().isNotEmpty;
    final summarySpec = _resolveSpec();

    return MkCard(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 10),
      borderRadius: MkRadii.xlAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MkStatusBadge(
                    label: summarySpec.statusLabel,
                    tone: summarySpec.badgeTone,
                    compact: true,
                  ),
                ),
              ),
              if (hasCode) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: MkColors.softGold,
                      borderRadius: MkRadii.smAll,
                    ),
                    child: Text(
                      app.contestantCode!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MkColors.primaryPlum,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summarySpec.headline,
            style: MkTypography.serifDisplayFont(
              color: MkColors.primaryInk,
              fontSize: 23,
              fontWeight: FontWeight.w600,
              height: 1.14,
            ),
          ),
          if (resolvedName != null) ...[
            const SizedBox(height: 5),
            Text(
              resolvedName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.cardTitle.copyWith(
                color: MkColors.primaryPlum,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            summarySpec.subtitle,
            style: MkTypography.body.copyWith(
              color: MkColors.secondaryInk,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  hasCompleteMetrics
                      ? '${checklist.completedCount} of ${checklist.totalCount} application steps complete'
                      : 'Checklist synchronization pending',
                  style: MkTypography.caption.copyWith(
                    color: MkColors.primaryInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (hasCompleteMetrics)
                Text(
                  '${(clampedProgress * 100).round()}%',
                  style: MkTypography.caption.copyWith(
                    color: MkColors.primaryPlum,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          MkProgressBar(value: clampedProgress, height: 5),
          if (summarySpec.ctaLabel != null &&
              summarySpec.onPressed != null) ...[
            const SizedBox(height: 15),
            if (summarySpec.useSecondaryCta)
              MkSecondaryButton(
                label: summarySpec.ctaLabel!,
                icon: summarySpec.ctaIcon,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  summarySpec.onPressed!();
                },
              )
            else
              MkPrimaryButton(
                label: summarySpec.ctaLabel!,
                icon: summarySpec.ctaIcon,
                isLoading: widget.isSubmitting,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  summarySpec.onPressed!();
                },
              ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: MkColors.border),
          Semantics(
            button: true,
            toggled: _checklistExpanded,
            label: _checklistExpanded
                ? 'Hide application checklist'
                : 'View application checklist',
            child: InkWell(
              onTap: () =>
                  setState(() => _checklistExpanded = !_checklistExpanded),
              borderRadius: MkRadii.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _checklistExpanded
                            ? 'Hide checklist'
                            : 'View checklist',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.body.copyWith(
                          color: MkColors.primaryPlum,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (hasCompleteMetrics) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${checklist.completedCount}/${checklist.totalCount}',
                        style: MkTypography.caption.copyWith(
                          color: MkColors.secondaryInk,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Icon(
                      _checklistExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: MkColors.primaryPlum,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (reduceMotion)
            _checklistExpanded
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: JourneyChecklistContent(
                      app: app,
                      checklist: checklist,
                      isFreeEdition: widget.isFreeEdition,
                      onOpenStep: widget.onOpenStep,
                    ),
                  )
                : const SizedBox.shrink()
          else
            AnimatedSize(
              duration: MkMotion.fast,
              curve: MkMotion.easeEditorial,
              alignment: Alignment.topCenter,
              child: _checklistExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: JourneyChecklistContent(
                        app: app,
                        checklist: checklist,
                        isFreeEdition: widget.isFreeEdition,
                        onOpenStep: widget.onOpenStep,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  _SummarySpec _resolveSpec() {
    final app = widget.app;
    final checklist = widget.checklist;
    final hasCode =
        app.contestantCode != null && app.contestantCode!.trim().isNotEmpty;

    if (app.isWithdrawnOrRequested) {
      final isRequested = app.applicationState == 'WITHDRAWAL_REQUESTED';
      return _SummarySpec(
        statusLabel: isRequested ? 'WITHDRAWAL REQUESTED' : 'WITHDRAWN',
        badgeTone: MkBadgeTone.error,
        headline:
            isRequested ? 'Withdrawal requested' : 'Application withdrawn',
        subtitle: isRequested
            ? 'Recorded and awaiting organizer confirmation. Actions locked.'
            : 'Withdrawn from this edition and cannot be resumed.',
      );
    }

    if (widget.reuploadItems.isNotEmpty ||
        app.reviewState == 'REUPLOAD_REQUESTED' ||
        app.identityVerificationState == 'REUPLOAD_REQUESTED') {
      final first =
          widget.reuploadItems.isNotEmpty ? widget.reuploadItems.first : null;
      return _SummarySpec(
        statusLabel: 'ACTION REQUIRED',
        badgeTone: MkBadgeTone.warning,
        headline: 'Update requested uploads',
        subtitle: first != null
            ? 'Organizer feedback on ${first.title.toLowerCase()} requires replacement.'
            : 'An organizer requested updated application media.',
        ctaLabel: first?.targetLabel,
        ctaIcon: Icons.upload_file_outlined,
        onPressed: first == null
            ? null
            : (first.isIdentity
                ? widget.onOpenReuploadIdentity
                : widget.onOpenReuploadPortfolio),
      );
    }

    if (app.isManualEligibilityReview) {
      return const _SummarySpec(
        statusLabel: 'ELIGIBILITY REVIEW',
        badgeTone: MkBadgeTone.plum,
        headline: 'Eligibility under review',
        subtitle:
            'Organizers are verifying your domicile criteria. No further action needed now.',
      );
    }

    if (app.isSubmitted) {
      final isVerified = app.reviewState == 'VERIFIED';
      return _SummarySpec(
        statusLabel: isVerified ? 'VERIFIED' : 'SUBMITTED',
        badgeTone: MkBadgeTone.success,
        headline: isVerified ? 'Application verified' : 'Application submitted',
        subtitle: hasCode
            ? 'Locked for official organizer review.'
            : 'Received and queued for organizer review.',
        ctaLabel: widget.isFreeEdition ? null : 'View Payment Receipt',
        ctaIcon: Icons.receipt_long_outlined,
        useSecondaryCta: true,
        onPressed: widget.isFreeEdition ? null : widget.onOpenPayment,
      );
    }

    if (app.isPaymentRequired) {
      final amountText = _formatInr(widget.authoritativeFeePaise);
      return _SummarySpec(
        statusLabel: widget.isFreeEdition ? 'READY TO SUBMIT' : 'PAYMENT DUE',
        badgeTone:
            widget.isFreeEdition ? MkBadgeTone.success : MkBadgeTone.warning,
        headline: widget.isFreeEdition
            ? 'Confirm final submission'
            : amountText != null
                ? 'Complete payment ($amountText)'
                : 'Complete registration payment',
        subtitle: widget.isFreeEdition
            ? 'Fee waived (₹0). Submit now to receive your Contestant ID.'
            : 'Draft locked. Complete INR Razorpay checkout to finalize entry.',
        ctaLabel: widget.isFreeEdition
            ? 'Submit Application (Free)'
            : 'Pay Registration Fee (INR)',
        ctaIcon: widget.isFreeEdition
            ? Icons.check_circle_outline_rounded
            : Icons.payments_outlined,
        onPressed:
            widget.isFreeEdition ? widget.onSubmitFree : widget.onOpenPayment,
      );
    }

    if (app.isEditable && checklist.readyToSubmit) {
      final amountText = _formatInr(widget.authoritativeFeePaise);
      return _SummarySpec(
        statusLabel: 'READY TO SUBMIT',
        badgeTone: MkBadgeTone.success,
        headline: 'Ready for submission',
        subtitle: widget.isFreeEdition
            ? 'All requirements complete. Submit directly for ₹0.'
            : 'All details, 4 photos, and KYC complete${amountText != null ? ' ($amountText fee)' : ''}.',
        ctaLabel: widget.isFreeEdition
            ? 'Submit Application (Free)'
            : 'Lock & Proceed to Payment',
        ctaIcon: widget.isFreeEdition
            ? Icons.check_circle_outline_rounded
            : Icons.lock_outline_rounded,
        onPressed: widget.onConfirmLockAndPay,
      );
    }

    // Editable incomplete draft -> single clear next incomplete step
    final nextStep = checklist.currentStep;
    return switch (nextStep?.id) {
      'eligibility' => _SummarySpec(
          statusLabel: 'DRAFT',
          badgeTone: MkBadgeTone.gold,
          headline: 'Check your eligibility',
          subtitle: 'Complete edition eligibility criteria to continue.',
          ctaLabel: 'Open Eligibility Check',
          onPressed: () => widget.onOpenStep('eligibility'),
        ),
      'profile' => _SummarySpec(
          statusLabel: 'DRAFT',
          badgeTone: MkBadgeTone.gold,
          headline: 'Complete personal details',
          subtitle: 'Next: Registration Details, districts & declarations.',
          ctaLabel: 'Continue Registration',
          onPressed: () => widget.onOpenStep('profile'),
        ),
      'portfolio' => _SummarySpec(
          statusLabel: 'DRAFT',
          badgeTone: MkBadgeTone.gold,
          headline: 'Finish your portfolio',
          subtitle: 'Next: Upload and validate 4 mandatory studio frames.',
          ctaLabel: 'Open Portfolio Studio',
          onPressed: () => widget.onOpenStep('portfolio'),
        ),
      _ => _SummarySpec(
          statusLabel: 'DRAFT',
          badgeTone: MkBadgeTone.gold,
          headline: 'Complete identity verification',
          subtitle: 'Next: Attach or verify your encrypted government ID.',
          ctaLabel: 'Open KYC Vault',
          onPressed: () => widget.onOpenStep('documents'),
        ),
    };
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

  String? _firstNonEmpty(List<String?> values) {
    for (final v in values) {
      if (v != null && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }
}

class _SummarySpec {
  const _SummarySpec({
    required this.statusLabel,
    required this.badgeTone,
    required this.headline,
    required this.subtitle,
    this.ctaLabel,
    this.ctaIcon = Icons.arrow_forward_rounded,
    this.useSecondaryCta = false,
    this.onPressed,
  });

  final String statusLabel;
  final MkBadgeTone badgeTone;
  final String headline;
  final String subtitle;
  final String? ctaLabel;
  final IconData ctaIcon;
  final bool useSecondaryCta;
  final VoidCallback? onPressed;
}
