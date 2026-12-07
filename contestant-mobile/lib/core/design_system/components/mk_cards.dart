import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';

/// Standard ivory surface card with hairline border and soft elevation.
class MkCard extends StatelessWidget {
  const MkCard({
    super.key,
    required this.child,
    this.padding = MkSpacing.cardPadding,
    this.onTap,
    this.backgroundColor = MkColors.pearlWhite,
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
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: MkShadows.card,
      ),
      child: child,
    );

    if (onTap == null) return box;
    return MkPressScale(onTap: onTap, child: box);
  }
}

/// Deep plum ceremonial spotlight card with gold hairline border.
class MkRoyalCard extends StatelessWidget {
  const MkRoyalCard({
    super.key,
    required this.child,
    this.padding = MkSpacing.cardPadding,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: MkGradients.royalPlum,
        borderRadius: MkRadii.xlAll,
        border: Border.all(
          color: MkColors.champagneGold.withValues(alpha: 0.35),
        ),
        boxShadow: MkShadows.elevated,
      ),
      child: child,
    );

    if (onTap == null) return box;
    return MkPressScale(onTap: onTap, child: box);
  }
}
