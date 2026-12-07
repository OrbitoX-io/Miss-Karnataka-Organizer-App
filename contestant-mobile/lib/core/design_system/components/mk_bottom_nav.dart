import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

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

/// Luxury editorial bottom navigation bar for the 5 primary contestant tabs.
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
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.only(
        left: MkSpacing.xs,
        right: MkSpacing.xs,
        top: MkSpacing.xs,
        bottom: bottomPadding > 0 ? bottomPadding : MkSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: MkColors.pearlWhite,
        border: Border(top: BorderSide(color: MkColors.border)),
        boxShadow: MkShadows.card,
      ),
      child: Row(
        children: List.generate(destinations.length, (i) {
          final item = destinations[i];
          final selected = i == currentIndex;
          return Expanded(
            child: Semantics(
              selected: selected,
              button: true,
              label: item.label,
              child: InkWell(
                onTap: () => onTap(i),
                borderRadius: MkRadii.mdAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? MkColors.deepPlum
                                  : Colors.transparent,
                              borderRadius: MkRadii.pillAll,
                            ),
                            child: Icon(
                              selected ? item.selectedIcon : item.icon,
                              size: 21,
                              color: selected
                                  ? MkColors.champagneGold
                                  : MkColors.inkMuted,
                            ),
                          ),
                          if (item.badgeCount > 0)
                            Positioned(
                              right: 2,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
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
                                  style: MkTypography.caption.copyWith(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.caption.copyWith(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? MkColors.deepPlum
                              : MkColors.inkMuted,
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
    );
  }
}
