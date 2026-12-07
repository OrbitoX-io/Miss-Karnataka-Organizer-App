import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Primary champagne-gold CTA button with press scale feedback and loading indicator.
class MkPrimaryButton extends StatelessWidget {
  const MkPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.onDark = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final gradient = onDark
        ? MkGradients.champagneGold
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [MkColors.deepPlum, MkColors.royalBurgundy],
          );
    final textColor = onDark ? MkColors.obsidian : MkColors.pearlWhite;

    final content = AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: enabled ? 1.0 : 0.55,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: MkSpacing.lg),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: MkRadii.lgAll,
          boxShadow: enabled
              ? (onDark ? MkShadows.goldGlow : MkShadows.card)
              : null,
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: textColor,
                ),
              )
            else if (icon != null) ...[
              Icon(icon, size: 18, color: textColor),
              const SizedBox(width: MkSpacing.xs),
            ],
            if (isLoading) const SizedBox(width: MkSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.button.copyWith(color: textColor),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: MkPressScale(
        enabled: enabled,
        onTap: onPressed,
        child: content,
      ),
    );
  }
}

/// Secondary outlined button for complementary actions.
class MkSecondaryButton extends StatelessWidget {
  const MkSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.onDark = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final borderColor = onDark ? MkColors.champagneGold : MkColors.borderStrong;
    final fgColor = onDark ? MkColors.goldLight : MkColors.deepPlum;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: MkPressScale(
        enabled: enabled,
        onTap: onPressed,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: enabled ? 1.0 : 0.5,
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: MkSpacing.lg),
            decoration: BoxDecoration(
              color: onDark
                  ? MkColors.deepPlumElevated.withValues(alpha: 0.45)
                  : MkColors.pearlWhite,
              borderRadius: MkRadii.lgAll,
              border: Border.all(color: borderColor, width: 1.25),
            ),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fgColor,
                    ),
                  )
                else if (icon != null) ...[
                  Icon(icon, size: 18, color: fgColor),
                  const SizedBox(width: MkSpacing.xs),
                ],
                if (isLoading) const SizedBox(width: MkSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.button.copyWith(color: fgColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
