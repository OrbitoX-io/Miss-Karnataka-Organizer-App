import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';
import 'journey_checklist_section.dart';
import 'journey_reupload_panel.dart';

/// Pastel Couture My Journey screen body:
/// 1) Dark-ink asymmetrical progress hero card with Champagne ring
/// 2) Directly visible Demo vertical 5-step timeline with softViolet pill CTA on the active step.
class JourneySummaryCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final hasCompleteMetrics = rulesLoaded && checklist.totalCount > 0;
    final clampedProgress = hasCompleteMetrics
        ? checklist.progress.clamp(0.0, 1.0).toDouble()
        : 0.0;

    final resolvedName = _firstNonEmpty([
      app.fullName,
      app.preferredDisplayName,
      fallbackName,
    ]);
    final firstName = resolvedName?.split(RegExp(r'\s+')).first;
    final hasCode =
        app.contestantCode != null && app.contestantCode!.trim().isNotEmpty;
    final summarySpec = _resolveSpec(firstName: firstName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Demo Dark-Ink Organic Hero Overview Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: MkColors.primaryInk,
            borderRadius: MkRadii.organicTopLeft,
            boxShadow: [
              BoxShadow(
                color: MkColors.primaryInk.withValues(alpha: 0.2),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: hasCompleteMetrics ? clampedProgress : 0.0,
                        strokeWidth: 8,
                        backgroundColor:
                            MkColors.pureWhite.withValues(alpha: 0.10),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          MkColors.champagne,
                        ),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text(
                      hasCompleteMetrics
                          ? '${(clampedProgress * 100).round()}%'
                          : '--',
                      style: MkTypography.label.copyWith(
                        color: MkColors.pureWhite,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          summarySpec.statusLabel,
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.champagne,
                            fontSize: 9.5,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (hasCode)
                          GestureDetector(
                            onTap: () {
                              final code = app.contestantCode!.trim();
                              Clipboard.setData(ClipboardData(text: code));
                              HapticFeedback.mediumImpact();
                              MkDialogs.showSnackBar(
                                context,
                                'Contestant ID $code copied',
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    MkColors.pureWhite.withValues(alpha: 0.12),
                                borderRadius: MkRadii.pillAll,
                                border: Border.all(
                                  color:
                                      MkColors.champagne.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      app.contestantCode!.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: MkColors.champagne,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 11,
                                    color: MkColors.champagne,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      summarySpec.headline,
                      style: MkTypography.serifDisplayFont(
                        color: MkColors.pureWhite,
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      summarySpec.subtitle,
                      style: MkTypography.body.copyWith(
                        color: MkColors.pureWhite.withValues(alpha: 0.65),
                        fontSize: 11.5,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // 2. Demo Visible Vertical Timeline (Steps 1-5)
        JourneyChecklistContent(
          app: app,
          checklist: checklist,
          isFreeEdition: isFreeEdition,
          isSubmitting: isSubmitting,
          activeActionLabel: summarySpec.ctaLabel,
          onActiveAction: summarySpec.onPressed == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  summarySpec.onPressed!();
                },
          onOpenStep: onOpenStep,
        ),
      ],
    );
  }

  _SummarySpec _resolveSpec({String? firstName}) {
    final hasCode =
        app.contestantCode != null && app.contestantCode!.trim().isNotEmpty;
    final stepsLeft = checklist.totalCount - checklist.completedCount;

    if (app.isWithdrawnOrRequested) {
      final isRequested = app.applicationState == 'WITHDRAWAL_REQUESTED';
      return _SummarySpec(
        statusLabel: isRequested ? 'WITHDRAWAL REQUESTED' : 'WITHDRAWN',
        headline:
            isRequested ? 'Withdrawal requested' : 'Application withdrawn',
        subtitle: isRequested
            ? 'Recorded and awaiting organizer confirmation. Actions locked.'
            : 'Withdrawn from this edition and cannot be resumed.',
      );
    }

    if (reuploadItems.isNotEmpty ||
        app.reviewState == 'REUPLOAD_REQUESTED' ||
        app.identityVerificationState == 'REUPLOAD_REQUESTED') {
      final first = reuploadItems.isNotEmpty ? reuploadItems.first : null;
      return _SummarySpec(
        statusLabel: 'ACTION REQUIRED',
        headline: 'Update requested uploads',
        subtitle: first != null
            ? 'Organizer feedback on ${first.title.toLowerCase()} requires replacement.'
            : 'An organizer requested updated application media.',
        ctaLabel: first?.targetLabel,
        onPressed: first == null
            ? null
            : (first.isIdentity
                ? onOpenReuploadIdentity
                : onOpenReuploadPortfolio),
      );
    }

    if (app.isManualEligibilityReview) {
      return const _SummarySpec(
        statusLabel: 'ELIGIBILITY REVIEW',
        headline: 'Eligibility under review',
        subtitle:
            'Organizers are verifying your domicile criteria. No further action needed now.',
      );
    }

    if (app.isSubmitted) {
      final isVerified = app.reviewState == 'VERIFIED';
      return _SummarySpec(
        statusLabel: isVerified ? 'VERIFIED' : 'SUBMITTED',
        headline:
            isVerified ? 'Application verified' : 'Application submitted',
        subtitle: hasCode
            ? 'Locked for official organizer review.'
            : 'Received and queued for organizer review.',
        ctaLabel: isFreeEdition ? null : 'View Payment Receipt',
        onPressed: isFreeEdition ? null : onOpenPayment,
      );
    }

    if (app.isPaymentRequired) {
      final amountText = _formatInr(authoritativeFeePaise);
      return _SummarySpec(
        statusLabel: isFreeEdition ? 'READY TO SUBMIT' : 'PAYMENT DUE',
        headline: isFreeEdition
            ? 'Confirm final submission'
            : amountText != null
                ? 'Complete payment ($amountText)'
                : 'Complete registration payment',
        subtitle: isFreeEdition
            ? 'Fee waived (₹0). Submit now to receive your Contestant ID.'
            : 'Draft locked. Complete INR Razorpay checkout to finalize entry.',
        ctaLabel: isFreeEdition
            ? 'Submit Application (Free)'
            : 'Pay Registration Fee (INR)',
        onPressed: isFreeEdition ? onSubmitFree : onOpenPayment,
      );
    }

    if (app.isEditable && checklist.readyToSubmit) {
      final amountText = _formatInr(authoritativeFeePaise);
      return _SummarySpec(
        statusLabel: 'READY TO SUBMIT',
        headline: 'Ready for submission',
        subtitle: isFreeEdition
            ? 'All requirements complete. Submit directly for ₹0.'
            : 'All details, 4 photos, and KYC complete${amountText != null ? ' ($amountText fee)' : ''}.',
        ctaLabel: isFreeEdition
            ? 'Submit Application (Free)'
            : 'Lock & Proceed to Payment',
        onPressed: onConfirmLockAndPay,
      );
    }

    final nextStep = checklist.currentStep;
    final greetingTitle = switch (nextStep?.id) {
      'eligibility' => 'Check your eligibility',
      'profile' => 'Complete personal details',
      'portfolio' => firstName != null
          ? 'Almost there,\n$firstName.'
          : 'Finish your portfolio',
      _ => firstName != null
          ? 'Almost there,\n$firstName.'
          : 'Complete identity verification',
    };
    final countNote =
        '$stepsLeft step${stepsLeft == 1 ? '' : 's'} left (${checklist.completedCount} of ${checklist.totalCount} complete).';

    return switch (nextStep?.id) {
      'eligibility' => _SummarySpec(
          statusLabel: 'DRAFT IN PROGRESS',
          headline: greetingTitle,
          subtitle: countNote,
          ctaLabel: 'Open Eligibility Check',
          onPressed: () => onOpenStep('eligibility'),
        ),
      'profile' => _SummarySpec(
          statusLabel: 'DRAFT IN PROGRESS',
          headline: greetingTitle,
          subtitle: countNote,
          ctaLabel: 'Continue Registration',
          onPressed: () => onOpenStep('profile'),
        ),
      'portfolio' => _SummarySpec(
          statusLabel: 'DRAFT IN PROGRESS',
          headline: greetingTitle,
          subtitle: countNote,
          ctaLabel: 'Open Portfolio Studio',
          onPressed: () => onOpenStep('portfolio'),
        ),
      _ => _SummarySpec(
          statusLabel: 'DRAFT IN PROGRESS',
          headline: greetingTitle,
          subtitle: countNote,
          ctaLabel: 'Open KYC Vault',
          onPressed: () => onOpenStep('documents'),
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
    required this.headline,
    required this.subtitle,
    this.ctaLabel,
    this.onPressed,
  });

  final String statusLabel;
  final String headline;
  final String subtitle;
  final String? ctaLabel;
  final VoidCallback? onPressed;
}
