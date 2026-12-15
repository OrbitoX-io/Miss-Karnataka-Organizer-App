import 'package:flutter/material.dart';

/// Luminous Royal fluid motion durations, spring physics, and responsive breakpoints.
@immutable
class MkMotion {
  const MkMotion._();

  // Aligned to Luminous Royal motion guidance
  static const Duration micro = Duration(milliseconds: 150);
  static const Duration selection = Duration(milliseconds: 200);
  static const Duration fast = Duration(milliseconds: 220);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration page = Duration(milliseconds: 400);
  static const Duration sheet = Duration(milliseconds: 380);
  static const Duration slow = Duration(milliseconds: 680);
  static const Duration heroEntrance = Duration(milliseconds: 700);
  static const Duration ring = Duration(milliseconds: 750);
  static const Duration shimmer = Duration(milliseconds: 1400);
  static const Duration ambientCycle = Duration(seconds: 10);

  static const Curve easeEditorial = Curves.easeOutCubic;
  static const Curve easeLuminous = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeExit = Curves.easeInCubic;
  static const Curve easeSoft = Curves.easeOutCubic;
  static const Curve easeSpring = Curves.easeOutBack;

  static const SpringDescription tactileSpring = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 24.0,
  );
}

@immutable
class MkBreakpoints {
  const MkBreakpoints._();

  static const double compact = 360;
  static const double mobileMax = 600;
  static const double tabletMin = 640;
  static const double desktopMin = 1024;
  static const double maxContentWidth = 600;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compact;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width > mobileMax;

  static double horizontalGutter(BuildContext context) =>
      isWide(context) ? 36.0 : 20.0;
}
