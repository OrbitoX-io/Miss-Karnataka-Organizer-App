import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

enum MkBadgeTone { neutral, gold, plum, success, warning, error }

/// Semantic status pill badge.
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
    final (bg, fg, border) = switch (tone) {
      MkBadgeTone.gold => (
          MkColors.goldPale,
          MkColors.goldText,
          MkColors.champagneGold.withValues(alpha: 0.45),
        ),
      MkBadgeTone.plum => (
          MkColors.amethystPale,
          MkColors.deepPlum,
          MkColors.amethyst.withValues(alpha: 0.25),
        ),
      MkBadgeTone.success => (
          MkColors.successPale,
          MkColors.success,
          MkColors.success.withValues(alpha: 0.25),
        ),
      MkBadgeTone.warning => (
          MkColors.warningPale,
          MkColors.warning,
          MkColors.warning.withValues(alpha: 0.3),
        ),
      MkBadgeTone.error => (
          MkColors.errorPale,
          MkColors.error,
          MkColors.error.withValues(alpha: 0.25),
        ),
      MkBadgeTone.neutral => (
          MkColors.surfaceSubtle,
          MkColors.inkSecondary,
          MkColors.borderStrong,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: MkRadii.pillAll,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: MkTypography.label.copyWith(
              fontSize: compact ? 11 : 11.5,
              color: fg,
              letterSpacing: 0.35,
            ),
          ),
        ],
      ),
    );
  }
}
