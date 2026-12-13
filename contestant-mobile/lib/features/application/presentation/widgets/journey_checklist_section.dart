import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';

enum _StepVisual { complete, current, attention, upcoming, locked }

/// Pastel Couture Demo Vertical Timeline displaying all 5 application milestones
/// directly below the progress hero with line connectors and an illuminated active card.
class JourneyChecklistContent extends StatelessWidget {
  const JourneyChecklistContent({
    super.key,
    required this.app,
    required this.checklist,
    required this.isFreeEdition,
    required this.onOpenStep,
    this.isSubmitting = false,
    this.activeActionLabel,
    this.onActiveAction,
  });

  final ApplicationModel app;
  final ApplicationChecklistSummary checklist;
  final bool isFreeEdition;
  final ValueChanged<String> onOpenStep;
  final bool isSubmitting;
  final String? activeActionLabel;
  final VoidCallback? onActiveAction;

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    final actionTargetId = _resolveActionTargetId(rows);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rows.length; i++)
          _TimelineStepItem(
            data: rows[i],
            isLast: i == rows.length - 1,
            isHighlighted: rows[i].id == actionTargetId ||
                rows[i].visual == _StepVisual.current ||
                rows[i].visual == _StepVisual.attention,
            actionLabel: rows[i].id == actionTargetId ? activeActionLabel : null,
            isSubmitting: isSubmitting,
            onActionTap:
                rows[i].id == actionTargetId ? onActiveAction : null,
            onCardTap: rows[i].canOpen
                ? () {
                    HapticFeedback.lightImpact();
                    onOpenStep(rows[i].id);
                  }
                : null,
          ),
      ],
    );
  }

  String? _resolveActionTargetId(List<_ChecklistRowData> rows) {
    if (activeActionLabel == null || onActiveAction == null) return null;
    if (app.isSubmitted ||
        app.isPaymentRequired ||
        (app.isEditable && checklist.readyToSubmit)) {
      return 'payment';
    }
    for (final row in rows) {
      if (row.visual == _StepVisual.attention) return row.id;
    }
    for (final row in rows) {
      if (row.visual == _StepVisual.current) return row.id;
    }
    return checklist.currentStep?.id;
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
    final payCanOpen = app.isSubmitted ||
        app.isPaymentRequired ||
        (app.isEditable && checklist.readyToSubmit);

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
        description: checklist.steps[0].subtitle,
        statusText: eligAttention
            ? 'Action needed'
            : eligWaiting
                ? 'In review'
                : eligDone
                    ? 'Passed'
                    : 'Required',
        icon: Icons.verified_user_outlined,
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
        description: checklist.steps[1].subtitle,
        statusText: regDone
            ? (regCanOpen ? 'Saved' : 'Locked')
            : (currentId == 'profile' ? 'Up next' : 'Incomplete'),
        icon: Icons.person_outline_rounded,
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
        description: checklist.steps[2].subtitle,
        statusText: portReupload > 0
            ? 'Re-upload ($portReupload)'
            : portDone
                ? '4/4 Ready'
                : '$portReady/4 Uploaded',
        icon: Icons.camera_alt_outlined,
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
        description: checklist.steps[3].subtitle,
        statusText: idReupload
            ? 'Update KYC'
            : app.identityVerificationState == 'VERIFIED'
                ? 'Verified'
                : idDone
                    ? 'Attached'
                    : 'Required',
        icon: Icons.folder_shared_outlined,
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
        description: checklist.steps[4].subtitle,
        statusText: payDone
            ? 'Submitted'
            : app.isPaymentRequired
                ? (isFreeEdition ? 'Confirm free' : 'Pay fee')
                : checklist.readyToSubmit
                    ? 'Ready'
                    : 'Upcoming',
        icon: Icons.rocket_launch_outlined,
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
    required this.description,
    required this.statusText,
    required this.icon,
    required this.visual,
    required this.canOpen,
  });

  final String id;
  final String title;
  final String description;
  final String statusText;
  final IconData icon;
  final _StepVisual visual;
  final bool canOpen;
}

class _TimelineStepItem extends StatelessWidget {
  const _TimelineStepItem({
    required this.data,
    required this.isLast,
    required this.isHighlighted,
    this.actionLabel,
    this.isSubmitting = false,
    this.onActionTap,
    this.onCardTap,
  });

  final _ChecklistRowData data;
  final bool isLast;
  final bool isHighlighted;
  final String? actionLabel;
  final bool isSubmitting;
  final VoidCallback? onActionTap;
  final VoidCallback? onCardTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isComplete = data.visual == _StepVisual.complete;
    final isAttention = data.visual == _StepVisual.attention;
    final isLocked = data.visual == _StepVisual.locked;
    final isActiveCard = isHighlighted || actionLabel != null;

    final Color nodeFill;
    final Color nodeBorder;
    final Color nodeIconColor;
    if (isComplete) {
      nodeFill = MkColors.successPale;
      nodeBorder = MkColors.success.withValues(alpha: 0.35);
      nodeIconColor = MkColors.success;
    } else if (isAttention) {
      nodeFill = MkColors.liveCoral;
      nodeBorder = MkColors.liveCoral;
      nodeIconColor = MkColors.pureWhite;
    } else if (isActiveCard) {
      nodeFill = MkColors.primaryInk;
      nodeBorder = MkColors.primaryInk;
      nodeIconColor = MkColors.pureWhite;
    } else {
      nodeFill = MkColors.pureWhite;
      nodeBorder = MkColors.primaryInk.withValues(alpha: 0.08);
      nodeIconColor = MkColors.primaryInk.withValues(alpha: 0.35);
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left Timeline Node + Connector Line
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: nodeFill,
                  shape: BoxShape.circle,
                  border: Border.all(color: nodeBorder, width: 2),
                  boxShadow: isActiveCard && !isComplete
                      ? [
                          BoxShadow(
                            color: nodeFill.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Icon(
                    isComplete
                        ? Icons.check_rounded
                        : isLocked
                            ? Icons.lock_outline_rounded
                            : data.icon,
                    color: nodeIconColor,
                    size: 18,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: isComplete
                          ? MkColors.softViolet
                          : MkColors.primaryInk.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),

          // Right Step Card
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: GestureDetector(
                onTap: onCardTap,
                child: AnimatedContainer(
                  duration: reduceMotion ? Duration.zero : MkMotion.fast,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isActiveCard
                        ? MkColors.pureWhite
                        : MkColors.pureWhite
                            .withValues(alpha: isLocked ? 0.45 : 0.65),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isAttention
                          ? MkColors.liveCoral.withValues(alpha: 0.35)
                          : isActiveCard
                              ? MkColors.softViolet.withValues(alpha: 0.3)
                              : Colors.transparent,
                      width: 1.5,
                    ),
                    boxShadow: isActiveCard
                        ? [
                            BoxShadow(
                              color:
                                  MkColors.softViolet.withValues(alpha: 0.14),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              data.title,
                              style: MkTypography.cardTitle.copyWith(
                                color: isLocked
                                    ? MkColors.primaryInk.withValues(alpha: 0.42)
                                    : MkColors.primaryInk,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            data.statusText,
                            style: MkTypography.caption.copyWith(
                              color: isAttention
                                  ? MkColors.liveCoral
                                  : isComplete
                                      ? MkColors.success
                                      : isActiveCard
                                          ? MkColors.softViolet
                                          : MkColors.secondaryInk,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        data.description,
                        style: MkTypography.body.copyWith(
                          color: isLocked
                              ? MkColors.primaryInk.withValues(alpha: 0.36)
                              : MkColors.primaryInk.withValues(alpha: 0.62),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      if (actionLabel != null && onActionTap != null) ...[
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: isSubmitting ? null : onActionTap,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: isAttention
                                  ? MkColors.liveCoral
                                  : MkColors.softViolet,
                              borderRadius: BorderRadius.circular(100),
                              boxShadow: [
                                BoxShadow(
                                  color: (isAttention
                                          ? MkColors.liveCoral
                                          : MkColors.softViolet)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: MkColors.pureWhite,
                                      ),
                                    )
                                  : Text(
                                      actionLabel!,
                                      style: MkTypography.button.copyWith(
                                        color: MkColors.pureWhite,
                                        fontSize: 12.5,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
