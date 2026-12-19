import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
    final latest =
        _latestUniqueEvent(HumanizedTimelineEvent.normalize(timeline));
    if (latest == null) {
      return const SizedBox.shrink();
    }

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
            DateFormat('d MMM y · h:mm a').format(latest.createdAt.toLocal()),
            style: MkTypography.caption.copyWith(
              color: MkColors.mutedGold,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /// Presentation-only filter to ensure duplicate or near-simultaneous identical
  /// milestone entries do not clutter the view.
  HumanizedTimelineEvent? _latestUniqueEvent(
    List<HumanizedTimelineEvent> normalized,
  ) {
    if (normalized.isEmpty) return null;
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
    return deduped.isNotEmpty ? deduped.first : normalized.first;
  }
}
