import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';

/// Group C: Concise Organizer Review summary card rendered only once submitted
/// or organizer review has genuinely started. Full 5-stage timeline is tucked
/// behind an on-demand "View review details" disclosure.
class JourneyReviewSummaryCard extends StatefulWidget {
  const JourneyReviewSummaryCard({
    super.key,
    required this.app,
  });

  final ApplicationModel app;

  static bool shouldShowFor(ApplicationModel app) {
    if (app.isSubmitted) return true;
    if (app.reviewState != 'NOT_STARTED') return true;
    return app.identityVerificationState == 'UNDER_REVIEW' ||
        app.identityVerificationState == 'REUPLOAD_REQUESTED' ||
        app.identityVerificationState == 'VERIFIED' ||
        app.identityVerificationState == 'REJECTED';
  }

  @override
  State<JourneyReviewSummaryCard> createState() =>
      _JourneyReviewSummaryCardState();
}

class _JourneyReviewSummaryCardState extends State<JourneyReviewSummaryCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    if (!JourneyReviewSummaryCard.shouldShowFor(app)) {
      return const SizedBox.shrink();
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pipeline = ReviewPipelineSummary.build(app);
    final stages = pipeline.steps;
    final completedCount =
        stages.where((s) => s.status == ReviewStageStatus.completed).length;
    final totalCount = stages.length;

    final nextStage = _pickNextRelevantStage(stages);
    final (badgeLabel, badgeTone) = _resolveReviewStatus(app, nextStage);

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      borderRadius: MkRadii.xlAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Organizer review',
                  style: MkTypography.serifDisplayFont(
                    color: MkColors.primaryInk,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MkStatusBadge(
                label: badgeLabel,
                tone: badgeTone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$completedCount of $totalCount stages complete',
                  style: MkTypography.caption.copyWith(
                    color: MkColors.primaryInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$completedCount/$totalCount',
                style: MkTypography.caption.copyWith(
                  color: MkColors.secondaryInk,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          MkProgressBar(
            value: totalCount > 0 ? completedCount / totalCount : 0,
            height: 4.5,
          ),
          if (nextStage != null) ...[
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Next: ${nextStage.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.body.copyWith(
                      color: MkColors.primaryInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _statusWord(nextStage.status),
                  style: MkTypography.caption.copyWith(
                    color: _statusColor(nextStage.status),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ] else if (completedCount == totalCount) ...[
            const SizedBox(height: 11),
            Text(
              stages.last.subtitle,
              style: MkTypography.caption.copyWith(
                color: MkColors.secondaryInk,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: MkColors.border),
          Semantics(
            button: true,
            toggled: _expanded,
            label: _expanded
                ? 'Hide organizer review details'
                : 'View organizer review details',
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: MkRadii.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _expanded
                            ? 'Hide review details'
                            : 'View review details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.body.copyWith(
                          color: MkColors.primaryPlum,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _expanded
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
            _expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: Column(
                      children: [
                        for (var i = 0; i < stages.length; i++)
                          _ReviewStageRow(
                            stage: stages[i],
                            isLast: i == stages.length - 1,
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink()
          else
            AnimatedSize(
              duration: MkMotion.fast,
              curve: MkMotion.easeEditorial,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 8),
                      child: Column(
                        children: [
                          for (var i = 0; i < stages.length; i++)
                            _ReviewStageRow(
                              stage: stages[i],
                              isLast: i == stages.length - 1,
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  ReviewStageStep? _pickNextRelevantStage(List<ReviewStageStep> stages) {
    for (final s in stages) {
      if (s.status == ReviewStageStatus.actionRequired ||
          s.status == ReviewStageStatus.rejected) {
        return s;
      }
    }
    for (final s in stages) {
      if (s.status == ReviewStageStatus.inProgress) return s;
    }
    for (final s in stages) {
      if (s.status == ReviewStageStatus.pending) return s;
    }
    return null;
  }

  (String, MkBadgeTone) _resolveReviewStatus(
    ApplicationModel app,
    ReviewStageStep? nextStage,
  ) {
    if (app.reviewState == 'VERIFIED') {
      return ('VERIFIED', MkBadgeTone.success);
    }
    if (nextStage?.status == ReviewStageStatus.actionRequired ||
        app.reviewState == 'ACTION_REQUIRED' ||
        app.reviewState == 'REUPLOAD_REQUESTED') {
      return ('ACTION NEEDED', MkBadgeTone.warning);
    }
    if (nextStage?.status == ReviewStageStatus.rejected ||
        app.reviewState == 'NOT_APPROVED') {
      return ('NOT APPROVED', MkBadgeTone.error);
    }
    if (app.reviewState == 'IN_REVIEW' ||
        nextStage?.status == ReviewStageStatus.inProgress) {
      return ('IN REVIEW', MkBadgeTone.plum);
    }
    return ('PENDING', MkBadgeTone.neutral);
  }

  String _statusWord(ReviewStageStatus status) => switch (status) {
        ReviewStageStatus.completed => 'Complete',
        ReviewStageStatus.inProgress => 'In progress',
        ReviewStageStatus.actionRequired => 'Action needed',
        ReviewStageStatus.rejected => 'Not approved',
        ReviewStageStatus.pending => 'Pending',
      };

  Color _statusColor(ReviewStageStatus status) => switch (status) {
        ReviewStageStatus.completed => MkColors.success,
        ReviewStageStatus.inProgress => MkColors.primaryPlum,
        ReviewStageStatus.actionRequired => MkColors.warning,
        ReviewStageStatus.rejected => MkColors.error,
        ReviewStageStatus.pending => MkColors.secondaryInk,
      };
}

class _ReviewStageRow extends StatelessWidget {
  const _ReviewStageRow({
    required this.stage,
    required this.isLast,
  });

  final ReviewStageStep stage;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final (dotColor, statusText, statusColor) = switch (stage.status) {
      ReviewStageStatus.completed => (
          MkColors.success,
          'Complete',
          MkColors.success,
        ),
      ReviewStageStatus.inProgress => (
          MkColors.primaryPlum,
          'In progress',
          MkColors.primaryPlum,
        ),
      ReviewStageStatus.actionRequired => (
          MkColors.warning,
          'Action needed',
          MkColors.warning,
        ),
      ReviewStageStatus.rejected => (
          MkColors.error,
          'Not approved',
          MkColors.error,
        ),
      ReviewStageStatus.pending => (
          const Color(0xFFCBC5CD),
          'Pending',
          MkColors.secondaryInk,
        ),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.2,
                      constraints: const BoxConstraints(minHeight: 24),
                      color: MkColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          stage.title,
                          style: MkTypography.body.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: stage.status == ReviewStageStatus.pending
                                ? MkColors.secondaryInk
                                : MkColors.primaryInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        statusText,
                        style: MkTypography.caption.copyWith(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stage.subtitle,
                    style: MkTypography.caption.copyWith(
                      color: MkColors.secondaryInk,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
