import 'package:flutter/material.dart';

/// Centralized motion durations, curves, and responsive breakpoints.
@immutable
class MkMotion {
  const MkMotion._();

  static const Duration micro = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration page = Duration(milliseconds: 340);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration shimmer = Duration(milliseconds: 1300);

  /// Editorial ease curve matching `@mk/design-tokens` / organizer portal MOTION.easeEditorial.
  static const Curve easeEditorial = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeSoft = Curves.easeOutCubic;
  static const Curve easeSpring = Curves.easeOutBack;
}

@immutable
class MkBreakpoints {
  const MkBreakpoints._();

  static const double compact = 360;
  static const double mobileMax = 639;
  static const double tabletMin = 640;
  static const double desktopMin = 1024;
  static const double maxContentWidth = 720;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compact;

  static bool isTabletOrWider(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletMin;

  static int gridColumns(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopMin) return 4;
    if (width >= tabletMin) return 3;
    return 2;
  }
}
