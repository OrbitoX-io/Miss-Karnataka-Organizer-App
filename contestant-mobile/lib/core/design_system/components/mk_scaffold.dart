import 'dart:ui';
import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import 'mk_bottom_nav.dart';
import 'mk_floating_background.dart';

/// Frosted glass sticky bottom action bar matching the Pastel Couture wizard & editors.
class MkFrostedBottomBar extends StatelessWidget {
  const MkFrostedBottomBar({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.paddingOf(context).bottom + 14,
          ),
          decoration: BoxDecoration(
            color: MkColors.pureWhite.withValues(alpha: 0.90),
            border: const Border(
              top: BorderSide(color: MkColors.border),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Shared Pastel Couture page scaffold with animated floating background,
/// safe area wrapping, optional floating bottom nav, and optional sticky bottom bar.
class MkScaffold extends StatelessWidget {
  const MkScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomBar,
    this.currentTabIndex = 0,
    this.showBottomNav = false,
    this.destinations = const [],
    this.onTabTap,
    this.safeTop = true,
    this.safeBottom = false,
    this.animateBackground = false,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomBar;
  final int currentTabIndex;
  final bool showBottomNav;
  final List<MkNavDestination> destinations;
  final ValueChanged<int>? onTabTap;
  final bool safeTop;
  final bool safeBottom;
  final bool animateBackground;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MkColors.canvas,
      extendBody: showBottomNav,
      appBar: appBar,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MkFloatingBackground(animate: animateBackground),
          SafeArea(
            top: safeTop,
            bottom: safeBottom,
            child: body,
          ),
          if (showBottomNav && destinations.isNotEmpty && onTabTap != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MkFloatingBottomNav(
                currentIndex: currentTabIndex,
                onTap: onTabTap!,
                destinations: destinations,
              ),
            )
          else if (bottomBar != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: bottomBar!,
            ),
        ],
      ),
    );
  }
}
