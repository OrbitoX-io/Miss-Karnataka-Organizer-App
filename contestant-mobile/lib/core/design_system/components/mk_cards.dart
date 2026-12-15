import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Editorial surface card (`#FFFFFF`, hairline `#E9E3E8` border, 3.5% plum shadow).
class MkCard extends StatelessWidget {
  const MkCard({
    super.key,
    required this.child,
    this.padding = MkSpacing.cardPadding,
    this.onTap,
    this.backgroundColor = MkColors.surface,
    this.borderColor = MkColors.border,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color borderColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? MkRadii.xlAll;
    final box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: MkShadows.card,
      ),
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );

    if (onTap == null) return box;
    return MkPressScale(onTap: onTap, child: box);
  }
}

/// Focal dark-plum brand card used sparingly for high-emphasis hero moments.
class MkRoyalCard extends StatelessWidget {
  const MkRoyalCard({
    super.key,
    required this.child,
    this.padding = MkSpacing.cardPadding,
    this.onTap,
    this.showDecorativeRings = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool showDecorativeRings;

  @override
  Widget build(BuildContext context) {
    final inner = showDecorativeRings
        ? Stack(
            children: [
              Positioned(
                right: -42,
                top: -58,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: MkColors.surface.withValues(alpha: 0.10),
                      width: 1,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 20,
                bottom: -75,
                child: Container(
                  width: 185,
                  height: 185,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MkColors.mutedGold.withValues(alpha: 0.10),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          )
        : Padding(padding: padding, child: child);

    final box = Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: MkGradients.royalPlum,
        borderRadius: MkRadii.xxlAll,
        boxShadow: MkShadows.elevated,
      ),
      child: inner,
    );

    if (onTap == null) return box;
    return MkPressScale(onTap: onTap, child: box);
  }
}

/// Reassuring editorial tip / contextual banner adapted from `_HelpCard`.
class MkInfoBanner extends StatelessWidget {
  const MkInfoBanner({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.lightbulb_outline_rounded,
    this.tintColor = MkColors.softGold,
    this.iconColor = MkColors.mutedGold,
  });

  final String message;
  final String? title;
  final IconData icon;
  final Color tintColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MkColors.pureWhite.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tintColor.withValues(alpha: 0.7)),
        boxShadow: MkShadows.pastelSoft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tintColor.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null && title!.isNotEmpty) ...[
                  Text(
                    title!,
                    style: MkTypography.label.copyWith(
                      color: MkColors.primaryInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  message,
                  style: MkTypography.caption.copyWith(
                    color: MkColors.primaryInk,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
