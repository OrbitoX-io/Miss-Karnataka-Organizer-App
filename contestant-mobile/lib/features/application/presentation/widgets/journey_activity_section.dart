import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';

/// Group D: Concise Latest Update card displaying only the single most recent
/// unique milestone from `HumanizedTimelineEvent.normalize` with direct access
/// to full notification history via `onViewAllUpdates` (`/notifications`).
class JourneyLatestUpdateCard extends StatelessWidget {
  const JourneyLatestUpdateCard({
    super.key,
    required this.timeline,
    required this.onViewAllUpdates,
  });

  final List<TimelineMilestone> timeline;
  final VoidCallback onViewAllUpdates;

  @override
  Widget build(BuildContext context) {
    final normalized = _dedupeEvents(HumanizedTimelineEvent.normalize(timeline));
    if (normalized.isEmpty) {
      return const SizedBox.shrink();
    }
    final latest = normalized.first;

    final normalizedTitle = latest.title.trim().toLowerCase();
    final normalizedSub = latest.subtitle.trim().toLowerCase();
    final showDescription = latest.subtitle.trim().isNotEmpty &&
        normalizedSub != normalizedTitle &&
        !normalizedSub.startsWith('$normalizedTitle.');

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      padding: const EdgeInsets.fromLTRB(18, 15, 14, 15),
      borderRadius: MkRadii.xlAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'LATEST UPDATE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.secondaryInk,
                    fontSize: 10,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: TextButton(
                  onPressed: onViewAllUpdates,
                  style: TextButton.styleFrom(
                    foregroundColor: MkColors.primaryPlum,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View all updates',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          MkPressScale(
            child: InkWell(
              borderRadius: MkRadii.mdAll,
              onTap: () => _openVerificationTimelineSheet(context, normalized),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      latest.title,
                      style: MkTypography.cardTitle.copyWith(
                        fontSize: 14,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    if (showDescription) ...[
                      const SizedBox(height: 3),
                      Text(
                        latest.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.caption.copyWith(
                          color: MkColors.secondaryInk,
                          fontSize: 12,
                          height: 1.38,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('d MMM y · h:mm a')
                          .format(latest.createdAt.toLocal()),
                      style: MkTypography.caption.copyWith(
                        color: MkColors.mutedGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openVerificationTimelineSheet(
    BuildContext context,
    List<HumanizedTimelineEvent> updates,
  ) {
    HapticFeedback.lightImpact();
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'APPLICATION MILESTONES',
      title: 'Verification Timeline',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final u in updates)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: MkColors.pureWhite),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u.title,
                      style: MkTypography.cardTitle.copyWith(
                        fontSize: 14.5,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    if (u.subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        u.subtitle,
                        style: MkTypography.caption.copyWith(
                          color: MkColors.secondaryInk,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('d MMM y · h:mm a')
                          .format(u.createdAt.toLocal()),
                      style: MkTypography.caption.copyWith(
                        color: MkColors.mutedGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          MkSecondaryButton(
            label: 'Open Alerts Center',
            icon: Icons.notifications_none_rounded,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              onViewAllUpdates();
            },
          ),
        ],
      ),
    );
  }

  /// Presentation-only filter to ensure duplicate or near-simultaneous identical
  /// milestone entries do not clutter the view.
  List<HumanizedTimelineEvent> _dedupeEvents(
    List<HumanizedTimelineEvent> normalized,
  ) {
    final deduped = <HumanizedTimelineEvent>[];
    for (final event in normalized) {
      final isNearDuplicate = deduped.any(
        (existing) =>
            existing.title == event.title &&
            existing.createdAt.difference(event.createdAt).inSeconds.abs() <=
                60,
      );
      if (!isNearDuplicate) {
        deduped.add(event);
      }
    }
    return deduped;
  }
}
