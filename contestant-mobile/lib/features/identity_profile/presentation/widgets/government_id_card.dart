import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/identity_profile_models.dart';
import 'kyc_components.dart';

/// Profile-level My KYC summary card shared between Profile & Application views.
class GovernmentIdCard extends StatelessWidget {
  const GovernmentIdCard({
    super.key,
    required this.profile,
    this.onAddOrEdit,
    this.onViewDocument,
  });

  final GovernmentIdProfile profile;
  final VoidCallback? onAddOrEdit;
  final VoidCallback? onViewDocument;

  @override
  Widget build(BuildContext context) {
    final canonical = parseCanonicalKycStatus(
      profile.effectiveKycStatus,
      exists: profile.exists,
      hasIncompleteDetails: profile.isIncomplete,
    );
    final presentation = kycPresentationFor(canonical);

    if (!profile.exists || profile.currentVersion == null) {
      return MkGlassSurface(
        variant: MkGlassVariant.pastelFrosted,
        enableBlur: true,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: presentation.background,
                    borderRadius: MkRadii.mdAll,
                  ),
                  child: Icon(
                    presentation.icon,
                    color: presentation.foreground,
                  ),
                ),
                const SizedBox(width: MkSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MY KYC · IDENTITY VERIFICATION',
                        style: MkTypography.eyebrow,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        presentation.displayMessage,
                        style: MkTypography.cardTitle,
                      ),
                    ],
                  ),
                ),
                KycStatusBadge(status: canonical, compact: true),
              ],
            ),
            const SizedBox(height: MkSpacing.sm),
            Text(
              'KYC (identity document verification): Save your Aadhaar, Passport, Voter ID, or Driving License once in your profile and reuse it smoothly across editions.',
              style: MkTypography.body.copyWith(fontSize: 13),
            ),
            if (onAddOrEdit != null) ...[
              const SizedBox(height: MkSpacing.md),
              MkPrimaryButton(
                label: canonical == CanonicalKycStatus.incomplete
                    ? 'Update KYC'
                    : 'Add KYC',
                icon: Icons.add_moderator_outlined,
                onPressed: onAddOrEdit,
              ),
            ],
          ],
        ),
      );
    }

    final current = profile.currentVersion!;
    final dateFmt = DateFormat('d MMM y');
    final canUpdate = kycCanUpdate(canonical);

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: presentation.background,
                  borderRadius: MkRadii.mdAll,
                ),
                child: Icon(
                  presentation.icon,
                  color: presentation.foreground,
                ),
              ),
              const SizedBox(width: MkSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My KYC • ${profile.documentLabel}',
                      style: MkTypography.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${current.maskedIdNumber} • Version v${current.versionNumber}',
                      style: MkTypography.caption.copyWith(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: MkColors.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ),
              KycStatusBadge(status: canonical, compact: true),
            ],
          ),
          const SizedBox(height: MkSpacing.sm),
          Text(
            switch (canonical) {
              CanonicalKycStatus.verified =>
                '${presentation.displayMessage}${profile.verifiedAt != null ? ' • ${dateFmt.format(profile.verifiedAt!.toLocal())}' : ''} • AES-256-GCM encrypted',
              CanonicalKycStatus.underReview =>
                '${presentation.displayMessage} • An authorized Miss Karnataka organizer is reviewing v${current.versionNumber}.',
              CanonicalKycStatus.pendingReview =>
                '${presentation.displayMessage} • Submitted ${dateFmt.format(current.createdAt.toLocal())}.',
              CanonicalKycStatus.incomplete =>
                '${presentation.displayMessage} • Review your KYC checklist and complete missing details.',
              CanonicalKycStatus.actionRequired =>
                '${presentation.displayMessage} • Please upload a clearer replacement KYC document.',
              CanonicalKycStatus.rejected =>
                '${presentation.displayMessage} • Please upload a valid replacement KYC document.',
              CanonicalKycStatus.notStarted => presentation.displayMessage,
            },
            style: MkTypography.caption.copyWith(
              color: canonical == CanonicalKycStatus.verified
                  ? MkColors.success
                  : (canonical == CanonicalKycStatus.actionRequired ||
                          canonical == CanonicalKycStatus.rejected)
                      ? MkColors.error
                      : MkColors.secondaryInk,
            ),
          ),
          if (profile.reviewNotes != null &&
              profile.reviewNotes!.trim().isNotEmpty) ...[
            const SizedBox(height: MkSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(MkSpacing.sm),
              decoration: BoxDecoration(
                color: MkColors.warningPale,
                borderRadius: MkRadii.smAll,
                border: Border.all(
                  color: MkColors.champagne.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                'Organizer note: ${profile.reviewNotes}',
                style: MkTypography.caption.copyWith(
                  color: MkColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: MkSpacing.md),
          Row(
            children: [
              if (onViewDocument != null)
                Expanded(
                  child: MkSecondaryButton(
                    label: 'View KYC',
                    icon: Icons.visibility_outlined,
                    onPressed: onViewDocument,
                  ),
                ),
              if (onViewDocument != null && onAddOrEdit != null && canUpdate)
                const SizedBox(width: MkSpacing.sm),
              if (onAddOrEdit != null && canUpdate)
                Expanded(
                  child: MkPrimaryButton(
                    label: 'Update KYC',
                    icon: Icons.edit_outlined,
                    onPressed: onAddOrEdit,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
