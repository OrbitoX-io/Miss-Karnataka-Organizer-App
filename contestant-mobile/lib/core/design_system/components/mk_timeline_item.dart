import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_status_badge.dart';

/// Vertical timeline milestone row inspired by `_JourneyTimelineRow` in the editorial reference.
class MkTimelineItem extends StatelessWidget {
  const MkTimelineItem({
    super.key,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    this.isHighlighted = false,
    this.isCompleted = false,
    this.isLast = false,
    this.badgeText,
    this.badgeTone,
    this.dotColor,
    this.icon,
    this.onDark = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String timestamp;
  final bool isHighlighted;
  final bool isCompleted;
  final bool isLast;
  final String? badgeText;
  final MkBadgeTone? badgeTone;
  final Color? dotColor;
  final IconData? icon;
  final bool onDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final resolvedAccent = dotColor ??
        (isCompleted
            ? MkColors.success
            : isHighlighted
                ? MkColors.softViolet
                : const Color(0xFFB8B0BB));

    final circleBg = onDark
        ? resolvedAccent.withValues(alpha: 0.20)
        : (isCompleted
            ? MkColors.successPale
            : isHighlighted
                ? MkColors.pearlLavender.withValues(alpha: 0.45)
                : MkColors.softSurface);

    final connectorColor = onDark
        ? MkColors.surface.withValues(alpha: 0.16)
        : (isCompleted
            ? MkColors.success.withValues(alpha: 0.35)
            : MkColors.border);

    final resolvedTone = badgeTone ??
        (isCompleted
            ? MkBadgeTone.success
            : isHighlighted
                ? MkBadgeTone.plum
                : MkBadgeTone.gold);

    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: reduceMotion ? Duration.zero : MkMotion.fast,
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: circleBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCompleted
                        ? Icons.check_rounded
                        : (icon ?? Icons.circle_outlined),
                    size: icon != null || isCompleted ? 17 : 11,
                    color: resolvedAccent,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      color: connectorColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding:
                  EdgeInsets.only(bottom: isLast ? 0 : MkSpacing.md, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: MkTypography.bodyMedium.copyWith(
                            fontSize: 14,
                            fontWeight: isHighlighted || isCompleted
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: onDark
                                ? MkColors.inkOnDark
                                : MkColors.primaryInk,
                          ),
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 8),
                        MkStatusBadge(
                          label: badgeText!,
                          tone: resolvedTone,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: MkTypography.caption.copyWith(
                      fontSize: 12.5,
                      color: onDark
                          ? MkColors.inkOnDarkMuted
                          : MkColors.secondaryInk,
                      height: 1.4,
                    ),
                  ),
                  if (timestamp.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      timestamp,
                      style: MkTypography.caption.copyWith(
                        fontSize: 11,
                        color: onDark ? MkColors.goldLight : MkColors.inkSubtle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: MkRadii.mdAll,
        child: row,
      ),
    );
  }
}
