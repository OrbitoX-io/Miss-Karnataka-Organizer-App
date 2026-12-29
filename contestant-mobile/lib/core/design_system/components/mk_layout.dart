import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Responsive centered scroll container matching the editorial prototype.
/// Adapts horizontal padding (`20` mobile / `36` tablet) and constrains max width to `600`.
class MkPageScroll extends StatelessWidget {
  const MkPageScroll({
    super.key,
    required this.child,
    this.controller,
    this.physics = const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    this.topPadding = 18,
    this.bottomPadding = 28,
  });

  final Widget child;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final double topPadding;
  final double bottomPadding;

  /// Safe scrollable bottom padding for screens displaying [MkFloatingBottomNav].
  static double floatingNavClearance(
    BuildContext context, {
    double extra = 0,
  }) {
    return MediaQuery.paddingOf(context).bottom + 110 + extra;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal =
            constraints.maxWidth > MkBreakpoints.mobileMax ? 36.0 : 20.0;
        return SingleChildScrollView(
          controller: controller,
          physics: physics,
          padding: EdgeInsets.fromLTRB(
            horizontal,
            topPadding,
            horizontal,
            bottomPadding,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MkBreakpoints.maxContentWidth,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Responsive width wrapper for SliverList / ListView builders.
class MkContentWidth extends StatelessWidget {
  const MkContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MkBreakpoints.maxContentWidth,
        ),
        child: child,
      ),
    );
  }
}

/// Large editorial top page title with uppercase eyebrow and calm subtitle.
class MkPageHeader extends StatelessWidget {
  const MkPageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: MkTypography.eyebrow,
              ),
              const SizedBox(height: 6),
              Text(title, style: MkTypography.pageTitle),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  subtitle!,
                  style: MkTypography.body.copyWith(
                    color: MkColors.secondaryInk,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: MkSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

/// Section header with title, optional subtitle, and optional right action link.
class MkSectionHeader extends StatelessWidget {
  const MkSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.actionLabel,
    this.onAction,
    this.onDark = false,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: MkTypography.eyebrow.copyWith(
                    color: onDark ? MkColors.champagne : null,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                title,
                style: MkTypography.cardTitle.copyWith(
                  fontSize: 17,
                  color: onDark ? MkColors.pureWhite : null,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: MkTypography.caption.copyWith(
                    fontSize: 12,
                    color: onDark ? MkColors.pearlLavender : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: MkTypography.label.copyWith(
                color: onDark ? MkColors.champagne : MkColors.softViolet,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

/// Selectable editorial filter pill used across Events and Alerts.
class MkFilterPill extends StatelessWidget {
  const MkFilterPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: MkRadii.pillAll,
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : MkMotion.micro,
            curve: MkMotion.easeEditorial,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? MkColors.primaryInk
                  : MkColors.pureWhite.withValues(alpha: 0.85),
              borderRadius: MkRadii.pillAll,
              border: Border.all(
                color: selected
                    ? MkColors.primaryInk
                    : MkColors.pearlLavender.withValues(alpha: 0.75),
              ),
              boxShadow: MkShadows.pastelSoft,
            ),
            child: Text(
              label,
              style: MkTypography.label.copyWith(
                color: selected ? MkColors.pureWhite : MkColors.secondaryInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Architectural MK | KARNATAKA brand monogram used inside focal edition cards.
class MkBrandMonogram extends StatelessWidget {
  const MkBrandMonogram({super.key, this.width = 82});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        border: Border.all(color: MkColors.mutedGold.withValues(alpha: 0.52)),
        borderRadius: BorderRadius.circular(width * 0.58),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            MkColors.surface.withValues(alpha: 0.11),
            MkColors.surface.withValues(alpha: 0.015),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'MK',
            style: TextStyle(
              color: MkColors.goldLight,
              fontSize: 25,
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
            ),
          ),
          Container(
            width: 25,
            height: 1,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: MkColors.mutedGold,
          ),
          const Text(
            'KARNATAKA',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 7.5,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
