import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';

enum _StepVisual { complete, current, attention, upcoming, locked }

/// Compact 5-step checklist content displayed on demand inside Group B's
/// progressive disclosure ("View checklist").
class JourneyChecklistContent extends StatelessWidget {
  const JourneyChecklistContent({
    super.key,
    required this.app,
    required this.checklist,
    required this.isFreeEdition,
    required this.onOpenStep,
  });

  final ApplicationModel app;
  final ApplicationChecklistSummary checklist;
  final bool isFreeEdition;
  final ValueChanged<String> onOpenStep;

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          _CompactChecklistRow(
            data: rows[i],
            onTap: rows[i].canOpen
                ? () {
                    HapticFeedback.lightImpact();
                    onOpenStep(rows[i].id);
                  }
                : null,
          ),
          if (i != rows.length - 1)
            const Padding(
              padding: EdgeInsets.only(left: 34),
              child: Divider(height: 1, color: MkColors.border),
            ),
        ],
      ],
    );
  }

  List<_ChecklistRowData> _buildRows() {
    final currentId = checklist.currentStep?.id;

    // 1. Eligibility
    final eligDone = checklist.steps[0].completed;
    final eligAttention = app.eligibilityState == 'FAILED';
    final eligWaiting = app.isManualEligibilityReview ||
        app.eligibilityState == 'MANUAL_REVIEW';
    final eligCanOpen = app.isEditable && !eligDone;

    // 2. Registration Details
    final regDone = checklist.steps[1].completed;
    final regCanOpen = app.isEditable;

    // 3. Portfolio Studio
    final portDone = checklist.steps[2].completed;
    final portAssets = AssetSlotType.portfolioSlots
        .map(app.assetForSlot)
        .whereType<ApplicationAssetModel>()
        .toList();
    final portReady = portAssets.where((a) => a.isReadyForSubmission).length;
    final portReupload = portAssets.where((a) => a.needsReupload).length;
    final portCanOpen = app.isEditable || portReupload > 0;

    // 4. Identity Documents
    final idDone = checklist.steps[3].completed;
    final idAsset = app.assetForSlot(AssetSlotType.identityDocument);
    final idReupload = idAsset?.needsReupload == true ||
        app.identityVerificationState == 'REUPLOAD_REQUESTED' ||
        app.identityVerificationState == 'REJECTED';
    final idCanOpen = app.isEditable || idReupload;

    // 5. Submission & Payment
    final payDone = checklist.steps[4].completed;
    final payCanOpen =
        app.isPaymentRequired || (app.isEditable && checklist.readyToSubmit);

    _StepVisual resolveVisual({
      required bool complete,
      required bool attention,
      required bool waiting,
      required bool canOpen,
      required String id,
    }) {
      if (attention) return _StepVisual.attention;
      if (complete) return _StepVisual.complete;
      if (waiting) return _StepVisual.current;
      if (!canOpen && (app.isSubmitted || app.isWithdrawnOrRequested)) {
        return _StepVisual.locked;
      }
      if (currentId == id) return _StepVisual.current;
      return canOpen ? _StepVisual.upcoming : _StepVisual.locked;
    }

    return [
      _ChecklistRowData(
        id: 'eligibility',
        title: '1. Eligibility',
        statusText: eligAttention
            ? 'Action needed'
            : eligWaiting
                ? 'In review'
                : eligDone
                    ? 'Passed'
                    : 'Required',
        visual: resolveVisual(
          complete: eligDone,
          attention: eligAttention,
          waiting: eligWaiting,
          canOpen: eligCanOpen,
          id: 'eligibility',
        ),
        canOpen: eligCanOpen,
      ),
      _ChecklistRowData(
        id: 'profile',
        title: '2. Registration Details',
        statusText: regDone
            ? (regCanOpen ? 'Saved' : 'Locked')
            : (currentId == 'profile' ? 'Up next' : 'Incomplete'),
        visual: resolveVisual(
          complete: regDone,
          attention: false,
          waiting: false,
          canOpen: regCanOpen,
          id: 'profile',
        ),
        canOpen: regCanOpen,
      ),
      _ChecklistRowData(
        id: 'portfolio',
        title: '3. Portfolio Studio',
        statusText: portReupload > 0
            ? 'Re-upload ($portReupload)'
            : portDone
                ? '4/4 Ready'
                : '$portReady/4 Uploaded',
        visual: resolveVisual(
          complete: portDone && portReupload == 0,
          attention: portReupload > 0,
          waiting: false,
          canOpen: portCanOpen,
          id: 'portfolio',
        ),
        canOpen: portCanOpen,
      ),
      _ChecklistRowData(
        id: 'documents',
        title: '4. Identity Documents',
        statusText: idReupload
            ? 'Update KYC'
            : app.identityVerificationState == 'VERIFIED'
                ? 'Verified'
                : idDone
                    ? 'Attached'
                    : 'Required',
        visual: resolveVisual(
          complete: idDone && !idReupload,
          attention: idReupload,
          waiting: app.identityVerificationState == 'UNDER_REVIEW',
          canOpen: idCanOpen,
          id: 'documents',
        ),
        canOpen: idCanOpen,
      ),
      _ChecklistRowData(
        id: 'payment',
        title: '5. Submission & Payment',
        statusText: payDone
            ? 'Submitted'
            : app.isPaymentRequired
                ? (isFreeEdition ? 'Confirm free' : 'Pay fee')
                : checklist.readyToSubmit
                    ? 'Ready'
                    : 'Upcoming',
        visual: resolveVisual(
          complete: payDone,
          attention: app.isPaymentRequired,
          waiting: app.isManualEligibilityReview,
          canOpen: payCanOpen,
          id: 'payment',
        ),
        canOpen: payCanOpen,
      ),
    ];
  }
}

class _ChecklistRowData {
  const _ChecklistRowData({
    required this.id,
    required this.title,
    required this.statusText,
    required this.visual,
    required this.canOpen,
  });

  final String id;
  final String title;
  final String statusText;
  final _StepVisual visual;
  final bool canOpen;
}

class _CompactChecklistRow extends StatelessWidget {
  const _CompactChecklistRow({
    required this.data,
    this.onTap,
  });

  final _ChecklistRowData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isQuietComplete = data.visual == _StepVisual.complete;
    final isEmphasized = data.visual == _StepVisual.current ||
        data.visual == _StepVisual.attention;

    final (dotBg, dotFg, statusColor) = switch (data.visual) {
      _StepVisual.complete => (
          MkColors.successPale,
          MkColors.success,
          MkColors.secondaryInk,
        ),
      _StepVisual.current => (
          MkColors.softPlum,
          MkColors.primaryPlum,
          MkColors.primaryPlum,
        ),
      _StepVisual.attention => (
          MkColors.warningPale,
          MkColors.warning,
          MkColors.warning,
        ),
      _StepVisual.upcoming => (
          MkColors.softSurface,
          MkColors.secondaryInk,
          MkColors.secondaryInk,
        ),
      _StepVisual.locked => (
          MkColors.softSurface,
          MkColors.inkSubtle,
          MkColors.inkSubtle,
        ),
    };

    return Semantics(
      button: data.canOpen,
      label: '${data.title}, ${data.statusText}',
      child: InkWell(
        onTap: onTap,
        borderRadius: MkRadii.smAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              AnimatedContainer(
                duration: reduceMotion ? Duration.zero : MkMotion.fast,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: dotBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  data.visual == _StepVisual.complete
                      ? Icons.check_rounded
                      : data.visual == _StepVisual.locked
                          ? Icons.lock_outline_rounded
                          : data.visual == _StepVisual.attention
                              ? Icons.priority_high_rounded
                              : Icons.circle,
                  size: (data.visual == _StepVisual.complete ||
                          data.visual == _StepVisual.locked ||
                          data.visual == _StepVisual.attention)
                      ? 13
                      : 7,
                  color: dotFg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.body.copyWith(
                    fontSize: 13,
                    fontWeight: isEmphasized
                        ? FontWeight.w600
                        : isQuietComplete
                            ? FontWeight.w500
                            : FontWeight.w500,
                    color: data.visual == _StepVisual.locked
                        ? MkColors.secondaryInk
                        : MkColors.primaryInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                data.statusText,
                style: MkTypography.caption.copyWith(
                  color: statusColor,
                  fontSize: 11.5,
                  fontWeight: isEmphasized ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (data.canOpen) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: isEmphasized
                      ? MkColors.primaryPlum
                      : MkColors.secondaryInk,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
