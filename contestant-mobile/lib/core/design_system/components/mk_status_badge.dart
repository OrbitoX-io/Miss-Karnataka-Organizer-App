import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

enum MkBadgeTone { neutral, gold, plum, success, warning, error }

/// Clean semantic editorial status pill badge.
class MkStatusBadge extends StatelessWidget {
  const MkStatusBadge({
    super.key,
    required this.label,
    this.tone = MkBadgeTone.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final MkBadgeTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      MkBadgeTone.gold => (MkColors.champagneGlow, MkColors.goldText),
      MkBadgeTone.plum => (
          MkColors.pearlLavender.withValues(alpha: 0.45),
          MkColors.softViolet,
        ),
      MkBadgeTone.success => (MkColors.successPale, MkColors.success),
      MkBadgeTone.warning => (MkColors.warningPale, MkColors.warning),
      MkBadgeTone.error => (MkColors.errorPale, MkColors.error),
      MkBadgeTone.neutral => (MkColors.softSurface, MkColors.secondaryInk),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: MkRadii.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.label.copyWith(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w800,
                color: fg,
                letterSpacing: 0.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
