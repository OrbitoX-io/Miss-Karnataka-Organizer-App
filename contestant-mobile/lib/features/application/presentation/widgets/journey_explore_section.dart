import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../identity_profile/data/models/identity_profile_models.dart';
import '../../../portfolio/presentation/view_models/media_upload_view_model.dart';
import '../../data/models/application_models.dart';

/// 2x2 Pastel Couture Bento grid displaying strictly real backend data for a
/// submitted application's portfolio slots, KYC vault, selection state, and rules.
class JourneyExploreSection extends ConsumerWidget {
  const JourneyExploreSection({
    super.key,
    required this.app,
    this.idProfile,
    this.rules,
    required this.isFreeEdition,
    this.authoritativeFeePaise,
    required this.onOpenPortfolio,
    required this.onOpenKyc,
    required this.onOpenEvents,
  });

  final ApplicationModel app;
  final GovernmentIdProfile? idProfile;
  final EligibilityRules? rules;
  final bool isFreeEdition;
  final int? authoritativeFeePaise;
  final VoidCallback onOpenPortfolio;
  final VoidCallback onOpenKyc;
  final VoidCallback onOpenEvents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolioSlots = AssetSlotType.portfolioSlots;
    final portfolioAssets = portfolioSlots
        .map(app.assetForSlot)
        .whereType<ApplicationAssetModel>()
        .toList();
    final approvedCount =
        portfolioAssets.where((a) => a.reviewState == 'APPROVED').length;
    final reuploadCount = portfolioAssets.where((a) => a.needsReupload).length;

    final portfolioValue = reuploadCount > 0
        ? '$reuploadCount Re-upload Needed'
        : approvedCount == portfolioSlots.length
            ? '$approvedCount / ${portfolioSlots.length} Approved'
            : '${portfolioAssets.length} / ${portfolioSlots.length} Uploaded';

    final effectiveKycState =
        idProfile?.exists == true ? idProfile!.effectiveKycStatus : app.identityVerificationState;
    final (kycLabel, kycColor) = switch (effectiveKycState) {
      'VERIFIED' => ('Verified', MkColors.success),
      'REUPLOAD_REQUESTED' || 'ACTION_REQUIRED' => (
          'Action Needed',
          MkColors.warning,
        ),
      'REJECTED' => ('Not Approved', MkColors.error),
      'UNDER_REVIEW' || 'PENDING_REVIEW' => ('In Review', MkColors.softViolet),
      _ => ('Not Started', MkColors.secondaryInk),
    };

    final hasFinal = app.finalOutcome != null && app.finalOutcome != 'NONE';
    final selectionValue = hasFinal
        ? _humanEnum(app.finalOutcome!)
        : app.currentSelectionResult != null
            ? _humanEnum(app.currentSelectionResult!)
            : 'Pending';

    final rulesOrFeeValue = isFreeEdition
        ? 'Free Entry (₹0)'
        : authoritativeFeePaise != null
            ? _formatInr(authoritativeFeePaise!)
            : (rules != null
                ? '${rules!.ageMinYears}–${rules!.ageMaxYears} yrs'
                : 'View Details');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Submission Details',
                  style: MkTypography.serifDisplayFont(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: MkColors.primaryInk,
                  ),
                ),
              ),
              Text(
                'Tap to inspect',
                style: MkTypography.caption.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: MkColors.softViolet,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ExploreBentoTile(
                icon: Icons.photo_library_rounded,
                title: 'Portfolio',
                value: portfolioValue,
                accent: reuploadCount > 0
                    ? MkColors.warning
                    : approvedCount == portfolioSlots.length
                        ? MkColors.success
                        : MkColors.softViolet,
                onTap: () => _openPortfolioSheet(context, portfolioSlots),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ExploreBentoTile(
                icon: Icons.verified_user_rounded,
                title: 'KYC & ID Vault',
                value: kycLabel,
                accent: kycColor,
                onTap: () => _openKycSummarySheet(context, kycLabel, kycColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ExploreBentoTile(
                icon: Icons.emoji_events_rounded,
                title: 'Selection Round',
                value: selectionValue,
                accent: MkColors.champagne,
                onTap: () => _openSelectionSheet(context, selectionValue),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ExploreBentoTile(
                icon: Icons.fact_check_outlined,
                title: 'Application & Rules',
                value: rulesOrFeeValue,
                accent: MkColors.royalViolet,
                onTap: () => _openApplicationSummarySheet(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openPortfolioSheet(
    BuildContext context,
    List<AssetSlotType> slots,
  ) {
    HapticFeedback.lightImpact();
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'PORTFOLIO ASSETS',
      title: 'Submitted Portfolio',
      child: _RealPortfolioSheetBody(
        app: app,
        slots: slots,
        onOpenPortfolio: onOpenPortfolio,
      ),
    );
  }

  void _openKycSummarySheet(
    BuildContext context,
    String statusLabel,
    Color statusColor,
  ) {
    HapticFeedback.lightImpact();
    final private = app.privateDetails;
    final docType = idProfile?.documentType?.trim().isNotEmpty == true
        ? idProfile!.documentLabel
        : private?.idDocumentType;
    final maskedId = idProfile?.maskedIdNumber?.trim().isNotEmpty == true
        ? idProfile!.maskedIdNumber!.trim()
        : private?.maskedIdNumber?.trim();
    final verifiedAt = private?.idVerifiedAt ?? idProfile?.verifiedAt;
    final notes = (idProfile?.reviewNotes?.trim().isNotEmpty == true)
        ? idProfile!.reviewNotes!.trim()
        : private?.idVerificationNotes?.trim();

    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'IDENTITY VAULT · ${statusLabel.toUpperCase()}',
      title: 'KYC & ID Vault',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FactRow(label: 'Status', value: statusLabel, valueColor: statusColor),
          if (docType != null && docType.isNotEmpty)
            _FactRow(label: 'Document Type', value: docType),
          if (maskedId != null && maskedId.isNotEmpty)
            _FactRow(label: 'ID Number', value: maskedId),
          if (verifiedAt != null)
            _FactRow(
              label: 'Verified At',
              value: DateFormat('d MMM y · h:mm a').format(verifiedAt.toLocal()),
            ),
          if (notes != null && notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  notes,
                  style: MkTypography.body.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          MkPrimaryButton(
            label: app.identityVerificationState == 'VERIFIED'
                ? 'View KYC Status'
                : 'Open KYC Vault',
            onPressed: () {
              MkDialogs.dismissSheet(context);
              onOpenKyc();
            },
          ),
        ],
      ),
    );
  }

  void _openSelectionSheet(BuildContext context, String selectionValue) {
    HapticFeedback.lightImpact();
    final hasFinal = app.finalOutcome != null && app.finalOutcome != 'NONE';
    final roundValue = app.currentSelectionResult != null
        ? _humanEnum(app.currentSelectionResult!)
        : 'Not published yet';
    final finalValue = hasFinal ? _humanEnum(app.finalOutcome!) : 'Pending';

    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'SELECTION STATUS · ${selectionValue.toUpperCase()}',
      title: 'Selection & Final Outcome',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FactRow(
            label: 'Application State',
            value: _humanEnum(app.applicationState),
          ),
          _FactRow(
            label: 'Review State',
            value: _humanEnum(app.reviewState),
          ),
          _FactRow(label: 'Round Result', value: roundValue),
          _FactRow(label: 'Final Outcome', value: finalValue),
          const SizedBox(height: 14),
          MkSecondaryButton(
            label: 'Explore Event Schedule',
            icon: Icons.calendar_month_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              onOpenEvents();
            },
          ),
        ],
      ),
    );
  }

  void _openApplicationSummarySheet(BuildContext context) {
    HapticFeedback.lightImpact();
    final feeText = isFreeEdition
        ? 'Free Entry (₹0)'
        : authoritativeFeePaise != null
            ? _formatInr(authoritativeFeePaise!)
            : null;
    final name = (app.fullName?.trim().isNotEmpty == true)
        ? app.fullName!.trim()
        : app.preferredDisplayName?.trim();

    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'APPLICATION SUMMARY',
      title: 'Application & Rules',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (app.contestantCode?.trim().isNotEmpty == true)
            _FactRow(
              label: 'Contestant ID',
              value: app.contestantCode!.trim(),
            ),
          if (name != null && name.isNotEmpty)
            _FactRow(label: 'Contestant Name', value: name),
          if (app.dateOfBirth?.trim().isNotEmpty == true)
            _FactRow(label: 'Date of Birth', value: app.dateOfBirth!.trim()),
          if (app.heightCm != null)
            _FactRow(label: 'Height', value: '${app.heightCm} cm'),
          if (feeText != null) _FactRow(label: 'Entry Fee', value: feeText),
          _FactRow(
            label: 'Eligibility',
            value: _humanEnum(app.eligibilityState),
          ),
          if (rules != null) ...[
            _FactRow(
              label: 'Edition Age Rule',
              value: '${rules!.ageMinYears}–${rules!.ageMaxYears} years',
            ),
            _FactRow(
              label: 'Edition Height Min',
              value: '${rules!.minHeightCm} cm',
            ),
            if (rules!.requiredDocumentTypes.isNotEmpty)
              _FactRow(
                label: 'Accepted KYC IDs',
                value: rules!.requiredDocumentTypes
                    .map(_humanEnum)
                    .join(', '),
              ),
          ],
          const SizedBox(height: 14),
          MkPrimaryButton(
            label: 'Close',
            onPressed: () => MkDialogs.dismissSheet(context),
          ),
        ],
      ),
    );
  }

  static String _formatInr(int paise) {
    if (paise == 0) return '₹0';
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: paise % 100 == 0 ? 0 : 2,
    ).format(paise / 100.0);
  }

  static String _humanEnum(String raw) {
    return raw
        .toLowerCase()
        .split('_')
        .where((s) => s.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}

class _RealPortfolioSheetBody extends ConsumerStatefulWidget {
  const _RealPortfolioSheetBody({
    required this.app,
    required this.slots,
    required this.onOpenPortfolio,
  });

  final ApplicationModel app;
  final List<AssetSlotType> slots;
  final VoidCallback onOpenPortfolio;

  @override
  ConsumerState<_RealPortfolioSheetBody> createState() =>
      _RealPortfolioSheetBodyState();
}

class _RealPortfolioSheetBodyState
    extends ConsumerState<_RealPortfolioSheetBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRealPreviews());
  }

  Future<void> _loadRealPreviews() async {
    if (!mounted) return;
    final uploader = ref.read(mediaUploadViewModelProvider.notifier);
    for (final slot in widget.slots) {
      final asset = widget.app.assetForSlot(slot);
      if (asset != null &&
          asset.isReadyForSubmission &&
          uploader.stateFor(slot).previewBytes == null) {
        await uploader.loadPrivatePreviewOnDemand(slot, asset.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uploadMap = ref.watch(mediaUploadViewModelProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.slots.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, i) {
            final slot = widget.slots[i];
            final asset = widget.app.assetForSlot(slot);
            final previewBytes = uploadMap[slot]?.previewBytes;
            final isApproved = asset?.reviewState == 'APPROVED';
            final needsReupload = asset?.needsReupload == true;
            final isRejected = asset?.isRejected == true;

            final badgeColor = isApproved
                ? MkColors.success
                : needsReupload
                    ? MkColors.warning
                    : isRejected
                        ? MkColors.error
                        : MkColors.softViolet;
            final badgeText = isApproved
                ? 'Approved'
                : needsReupload
                    ? 'Re-upload'
                    : isRejected
                        ? 'Rejected'
                        : asset?.isReadyForSubmission == true
                            ? 'In Review'
                            : 'Not Uploaded';

            return ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                decoration: BoxDecoration(
                  color: MkColors.mist,
                  border: Border.all(color: MkColors.border),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (previewBytes != null)
                      Image.memory(previewBytes, fit: BoxFit.cover)
                    else
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              asset == null
                                  ? Icons.add_photo_alternate_outlined
                                  : Icons.photo_outlined,
                              color: MkColors.softViolet,
                              size: 28,
                            ),
                            if (asset?.displayFeedback != null) ...[
                              const SizedBox(height: 6),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  asset!.displayFeedback!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: MkTypography.caption.copyWith(
                                    fontSize: 10,
                                    color: MkColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.45, 1.0],
                          colors: [
                            Colors.transparent,
                            previewBytes != null
                                ? const Color(0xD81A1730)
                                : MkColors.primaryInk.withValues(alpha: 0.78),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: MkRadii.pillAll,
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: MkColors.pureWhite,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: Text(
                        slot.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.body.copyWith(
                          color: MkColors.pureWhite,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        MkSecondaryButton(
          label: 'Open Portfolio Studio',
          icon: Icons.photo_library_outlined,
          onPressed: () {
            MkDialogs.dismissSheet(context);
            widget.onOpenPortfolio();
          },
        ),
      ],
    );
  }
}

class _ExploreBentoTile extends StatelessWidget {
  const _ExploreBentoTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MkTypography.cardTitle.copyWith(
              fontSize: 13.5,
              color: MkColors.primaryInk,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MkTypography.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: MkTypography.caption.copyWith(
                color: MkColors.secondaryInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: MkTypography.body.copyWith(
                color: valueColor ?? MkColors.primaryInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
