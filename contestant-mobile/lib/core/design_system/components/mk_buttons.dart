import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Primary editorial CTA button (`FilledButton`, `#4A334F` on light, ivory on dark).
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
    final bgColor = onDark ? MkColors.champagne : MkColors.primaryInk;
    final fgColor = onDark ? MkColors.primaryInk : MkColors.pureWhite;

    final button = Container(
      width: expanded ? double.infinity : null,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: MkRadii.pillAll,
        boxShadow: enabled && !onDark ? MkShadows.pastelLifted : null,
      ),
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: bgColor,
          disabledBackgroundColor: bgColor.withValues(alpha: 0.45),
          foregroundColor: fgColor,
          disabledForegroundColor: fgColor.withValues(alpha: 0.7),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: MkSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading) ...[
              SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: fgColor,
                ),
              ),
              const SizedBox(width: MkSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.button.copyWith(color: fgColor),
              ),
            ),
            if (!isLoading && icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 17, color: fgColor),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: MkPressScale(enabled: enabled, child: button),
    );
  }
}

/// Secondary outlined button aligned to the reference lavender hairline border.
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
    final fgColor = onDark ? MkColors.pureWhite : MkColors.primaryInk;
    final borderColor = onDark
        ? MkColors.pearlLavender.withValues(alpha: 0.42)
        : MkColors.pearlLavender.withValues(alpha: 0.85);

    final button = SizedBox(
      width: expanded ? double.infinity : null,
      height: 50,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: fgColor,
          backgroundColor:
              onDark ? Colors.transparent : MkColors.pureWhite.withValues(alpha: 0.9),
          side: BorderSide(color: borderColor, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: MkSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading) ...[
              SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: fgColor,
                ),
              ),
              const SizedBox(width: MkSpacing.xs),
            ] else if (icon != null) ...[
              Icon(icon, size: 17, color: fgColor),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.button.copyWith(
                  color: fgColor,
                  fontSize: 12.5,
                ),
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
      child: MkPressScale(enabled: enabled, child: button),
    );
  }
}

/// 42px bordered circular icon button for headers, filters, and modal dismissal.
class MkCircleIconButton extends StatelessWidget {
  const MkCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.onDark = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final bg =
        onDark ? MkColors.pureWhite.withValues(alpha: 0.14) : MkColors.pureWhite;
    final border = onDark
        ? MkColors.pearlLavender.withValues(alpha: 0.3)
        : MkColors.pearlLavender.withValues(alpha: 0.65);
    final fg = onDark ? MkColors.pureWhite : MkColors.primaryInk;

    final button = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: onDark ? null : MkShadows.pastelSoft,
      ),
      child: Material(
        color: bg,
        shape: CircleBorder(side: BorderSide(color: border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: fg, size: 20),
          ),
        ),
      ),
    );

    final interactive = MkPressScale(pressedScale: 0.92, child: button);
    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: interactive);
    }
    return interactive;
  }
}
