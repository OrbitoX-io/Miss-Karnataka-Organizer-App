import 'dart:ui';
import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';

class MkNavDestination {
  const MkNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;
}

/// Unified editorial bottom navigation bar adapted from `MkBottomNavigation`.
class MkBottomNavBar extends StatelessWidget {
  const MkBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<MkNavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      decoration: const BoxDecoration(
        color: MkColors.surface,
        border: Border(top: BorderSide(color: MkColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: List.generate(destinations.length, (i) {
              final item = destinations[i];
              final selected = i == currentIndex;
              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  label: item.badgeCount > 0
                      ? '${item.label}, ${item.badgeCount} unread'
                      : item.label,
                  child: InkWell(
                    onTap: () => onTap(i),
                    borderRadius: MkRadii.lgAll,
                    child: AnimatedContainer(
                      duration: reduceMotion ? Duration.zero : MkMotion.fast,
                      curve: MkMotion.easeEditorial,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(
                        vertical: 7,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            selected ? MkColors.softPlum : Colors.transparent,
                        borderRadius: MkRadii.lgAll,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                selected ? item.selectedIcon : item.icon,
                                size: 21,
                                color: selected
                                    ? MkColors.primaryPlum
                                    : MkColors.secondaryInk,
                              ),
                              if (item.badgeCount > 0)
                                Positioned(
                                  right: -6,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: MkColors.error,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      item.badgeCount > 9
                                          ? '9+'
                                          : '${item.badgeCount}',
                                      style: const TextStyle(
                                        color: MkColors.surface,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? MkColors.primaryPlum
                                    : MkColors.secondaryInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Floating frosted-glass pill navigation bar from the Pastel Couture system.
class MkFloatingBottomNav extends StatelessWidget {
  const MkFloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<MkNavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset > 0 ? bottomInset + 8 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MkBreakpoints.maxContentWidth),
          child: RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: MkColors.pureWhite.withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(38),
                    border: Border.all(color: MkColors.pureWhite, width: 2),
                    boxShadow: MkShadows.pastelSoft,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(destinations.length, (i) {
                      final item = destinations[i];
                      final selected = i == currentIndex;
                      return Expanded(
                        child: Semantics(
                          selected: selected,
                          button: true,
                          label: item.badgeCount > 0
                              ? '${item.label}, ${item.badgeCount} unread'
                              : item.label,
                          child: Tooltip(
                            message: item.label,
                            child: MkPressScale(
                              onTap: () => onTap(i),
                              pressedScale: 0.92,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : MkMotion.micro,
                                  curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.all(11),
                                decoration: selected
                                    ? BoxDecoration(
                                        color: MkColors.primaryInk,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: MkColors.primaryInk
                                                .withValues(alpha: 0.28),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      )
                                    : null,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      selected ? item.selectedIcon : item.icon,
                                      size: 22,
                                      color: selected
                                          ? MkColors.pureWhite
                                          : MkColors.primaryInk
                                              .withValues(alpha: 0.45),
                                    ),
                                    if (item.badgeCount > 0)
                                      Positioned(
                                        right: -5,
                                        top: -4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: MkColors.liveCoral,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            item.badgeCount > 9
                                                ? '9+'
                                                : '${item.badgeCount}',
                                            style: const TextStyle(
                                              color: MkColors.pureWhite,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
