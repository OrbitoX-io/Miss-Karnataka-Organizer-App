import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Vertical timeline milestone item for application status tracking.
class MkTimelineItem extends StatelessWidget {
  const MkTimelineItem({
    super.key,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    this.isHighlighted = false,
    this.isLast = false,
    this.badgeText,
    this.dotColor,
    this.onDark = false,
  });

  final String title;
  final String subtitle;
  final String timestamp;
  final bool isHighlighted;
  final bool isLast;
  final String? badgeText;
  final Color? dotColor;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final resolvedDotColor =
        dotColor ?? (isHighlighted ? MkColors.champagneGold : MkColors.deepPlum);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: resolvedDotColor,
                    border: Border.all(
                      color: dotColor != null
                          ? dotColor!.withValues(alpha: 0.25)
                          : (isHighlighted
                              ? MkColors.goldLight
                              : MkColors.amethystPale),
                      width: 2.5,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color:
                          onDark ? MkColors.goldBorder : MkColors.borderStrong,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: MkSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : MkSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: MkTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: onDark ? MkColors.ivory : MkColors.ink,
                          ),
                        ),
                      ),
                      if (badgeText != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: onDark
                                ? MkColors.champagneGold
                                    .withValues(alpha: 0.16)
                                : MkColors.goldPale,
                            borderRadius: MkRadii.pillAll,
                          ),
                          child: Text(
                            badgeText!,
                            style: MkTypography.caption.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: onDark
                                  ? MkColors.champagneGold
                                  : MkColors.goldText,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: MkTypography.body.copyWith(
                      fontSize: 13,
                      color: onDark ? MkColors.inkOnDarkMuted : MkColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    timestamp,
                    style: MkTypography.caption.copyWith(
                      color: onDark
                          ? MkColors.champagneGold
                          : MkColors.inkMuted,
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
