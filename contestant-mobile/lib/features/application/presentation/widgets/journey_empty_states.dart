import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import 'journey_header.dart';

/// Concise gate card for Guest and No Edition Selected states.
class JourneyGateView extends StatelessWidget {
  const JourneyGateView({
    super.key,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.primaryLabel,
    required this.editionName,
    this.onPrimary,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
  final String primaryLabel;
  final String editionName;
  final VoidCallback? onPrimary;

  @override
  Widget build(BuildContext context) {
    return MkPageScroll(
      topPadding: 14,
      bottomPadding: MkPageScroll.floatingNavClearance(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JourneyHeader(editionName: editionName),
          const SizedBox(height: 18),
          MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            enableBlur: true,
            padding: const EdgeInsets.all(20),
            borderRadius: MkRadii.xlAll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: MkColors.softPlum,
                        borderRadius: MkRadii.lgAll,
                      ),
                      child: Icon(icon, color: MkColors.primaryPlum, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        eyebrow.toUpperCase(),
                        style: MkTypography.eyebrow.copyWith(
                          color: MkColors.mutedGold,
                          fontSize: 9.5,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: MkTypography.serifDisplayFont(
                    color: MkColors.primaryInk,
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    height: 1.14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: MkTypography.body.copyWith(
                    color: MkColors.secondaryInk,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                MkPrimaryButton(
                  label: primaryLabel,
                  icon: Icons.arrow_forward_rounded,
                  onPressed: onPrimary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Focused eligibility-first card when the authenticated user has no application yet.
class JourneyNoApplicationView extends StatelessWidget {
  const JourneyNoApplicationView({
    super.key,
    required this.editionName,
    this.editionSubtitle,
    this.rules,
    this.isFreeEdition = false,
    required this.onBeginEligibility,
  });

  final String editionName;
  final String? editionSubtitle;
  final EligibilityRules? rules;
  final bool isFreeEdition;
  final VoidCallback onBeginEligibility;

  @override
  Widget build(BuildContext context) {
    final summaryPills = <String>[
      if (rules != null) ...[
        'Age ${rules!.ageMinYears}–${rules!.ageMaxYears} yrs',
        'Min height ${rules!.minHeightCm} cm',
        rules!.maritalStatusRule.replaceAll('_', ' '),
      ],
      if (isFreeEdition) 'Free entry (₹0)',
    ];

    return MkPageScroll(
      topPadding: 14,
      bottomPadding: MkPageScroll.floatingNavClearance(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JourneyHeader(
            editionName: editionName,
            editionSubtitle: editionSubtitle,
          ),
          const SizedBox(height: 18),
          MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            enableBlur: true,
            padding: const EdgeInsets.all(20),
            borderRadius: MkRadii.xlAll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STEP 1 OF 5',
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.mutedGold,
                    fontSize: 9.5,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Begin with eligibility',
                  style: MkTypography.serifDisplayFont(
                    color: MkColors.primaryInk,
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    height: 1.14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Verify the edition eligibility requirements first to open your contestant registration draft.',
                  style: MkTypography.body.copyWith(
                    color: MkColors.secondaryInk,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                if (summaryPills.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: summaryPills
                        .map(
                          (pill) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: MkColors.softSurface,
                              borderRadius: MkRadii.pillAll,
                            ),
                            child: Text(
                              pill,
                              style: const TextStyle(
                                color: MkColors.primaryPlum,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 18),
                MkPrimaryButton(
                  label: 'Check Eligibility & Begin',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: onBeginEligibility,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact loading skeleton matching the 4-group My Journey hierarchy.
class JourneyLoadingSkeleton extends StatelessWidget {
  const JourneyLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return MkPageScroll(
      physics: const NeverScrollableScrollPhysics(),
      topPadding: 14,
      bottomPadding: MkPageScroll.floatingNavClearance(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MkSkeletonBox(height: 28, width: 150),
                    SizedBox(height: 8),
                    MkSkeletonBox(height: 20, width: 170),
                  ],
                ),
              ),
              MkSkeletonBox(
                height: 40,
                width: 40,
                borderRadius: BorderRadius.circular(20),
              ),
            ],
          ),
          const SizedBox(height: 18),
          MkSkeletonBox(height: 220, borderRadius: MkRadii.xlAll),
          const SizedBox(height: 14),
          MkSkeletonBox(height: 146, borderRadius: MkRadii.xlAll),
          const SizedBox(height: 14),
          MkSkeletonBox(height: 104, borderRadius: MkRadii.xlAll),
        ],
      ),
    );
  }
}

/// Calm secondary footer link for application withdrawal (not a heavy card).
class JourneyMoreActionsSection extends StatelessWidget {
  const JourneyMoreActionsSection({
    super.key,
    required this.onWithdrawTap,
  });

  final VoidCallback onWithdrawTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Need to leave this edition?',
              style: MkTypography.caption.copyWith(
                color: MkColors.secondaryInk,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: onWithdrawTap,
            style: TextButton.styleFrom(
              foregroundColor: MkColors.error,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Withdraw',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class JourneyWithdrawSheetBody extends StatefulWidget {
  const JourneyWithdrawSheetBody({
    super.key,
    required this.onConfirm,
  });

  final Future<bool> Function(String? reason) onConfirm;

  @override
  State<JourneyWithdrawSheetBody> createState() =>
      _JourneyWithdrawSheetBodyState();
}

class _JourneyWithdrawSheetBodyState extends State<JourneyWithdrawSheetBody> {
  final TextEditingController _reasonCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your application will move to a withdrawal state and you will no longer be eligible to edit or continue for this edition.',
          style: MkTypography.body.copyWith(
            color: MkColors.secondaryInk,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: MkSpacing.md),
        MkGlassTextField(
          label: 'Reason (optional)',
          controller: _reasonCtrl,
          maxLines: 3,
          enabled: !_submitting,
        ),
        const SizedBox(height: MkSpacing.md),
        MkPrimaryButton(
          label: 'Confirm Withdrawal',
          isLoading: _submitting,
          onPressed: () async {
            setState(() => _submitting = true);
            final ok = await widget.onConfirm(
              _reasonCtrl.text.trim().isEmpty ? null : _reasonCtrl.text.trim(),
            );
            if (!context.mounted) return;
            Navigator.of(context).pop(ok);
          },
        ),
      ],
    );
  }
}
