import 'package:flutter/material.dart';

/// Raw, immutable design tokens for the Pastel Couture system.
/// No widget code here — just values.
class MKColor {
  // Surfaces
  static const mist = Color(0xFFF7F4FC);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1A1730);
  static const ink2 = Color(0xFF5E5776);
  static const muted = Color(0xFF8A84A6);
  static const faint = Color(0xFFB3AECB);

  // Brand accents
  static const violet = Color(0xFF7C5CFF);
  static const violetDeep = Color(0xFF2E2168);
  static const violetSoft = Color(0xFFEEE9FF);
  static const lavender = Color(0xFFDCCBFF);
  static const champagne = Color(0xFFD7B982);
  static const gold = Color(0xFFE8A23C);
  static const goldSoft = Color(0xFFFFF1D4);
  static const goldText = Color(0xFF9A6210);
  static const cyan = Color(0xFF5FD4FF);
  static const mint = Color(0xFF5EEAD4);
  static const blush = Color(0xFFFFB8D9);

  // Semantic
  static const emerald = Color(0xFF34B38A);
  static const emeraldSoft = Color(0xFFE9FBF3);
  static const crimson = Color(0xFFE4647A);
  static const crimsonSoft = Color(0xFFFFEAF0);
  static const amber = Color(0xFFE8A23C);
  static const amberSoft = Color(0xFFFFF4DF);

  // Lines
  static final line = ink.withValues(alpha: 0.08);
  static final lineStrong = ink.withValues(alpha: 0.16);
}

class MKSpace {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
}

class MKRadius {
  static const sm = Radius.circular(10);
  static const md = Radius.circular(14);
  static const lg = Radius.circular(20);
  static const xl = Radius.circular(24);
  static const xxl = Radius.circular(30);
  static const pill = Radius.circular(999);

  static const pillAll = BorderRadius.all(pill);
  static const cardAll = BorderRadius.all(xl);
  static const sheetTop = BorderRadius.vertical(top: xxl);

  /// Asymmetric "pebble" — signature Pastel Couture geometry.
  static const pebbleLg = BorderRadius.only(
    topLeft: Radius.circular(38),
    topRight: Radius.circular(14),
    bottomLeft: Radius.circular(14),
    bottomRight: Radius.circular(38),
  );
  static const pebbleSm = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(8),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(24),
  );
}

class MKMotion {
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const page = Duration(milliseconds: 350);

  static const curve = Cubic(0.22, 1, 0.36, 1);
  static const curveBack = Cubic(0.34, 1.56, 0.64, 1);
}

class MKShadow {
  static final soft = [
    BoxShadow(
      color: MKColor.violet.withValues(alpha: 0.14),
      blurRadius: 26,
      offset: const Offset(0, 12),
    ),
  ];
  static final medium = [
    BoxShadow(
      color: MKColor.violet.withValues(alpha: 0.22),
      blurRadius: 34,
      offset: const Offset(0, 16),
    ),
  ];
  static final gold = [
    BoxShadow(
      color: MKColor.gold.withValues(alpha: 0.4),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
  static final emerald = [
    BoxShadow(
      color: MKColor.emerald.withValues(alpha: 0.32),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
  static final crimson = [
    BoxShadow(
      color: MKColor.crimson.withValues(alpha: 0.34),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
}

class MKGradient {
  static const violet = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B6DFF), Color(0xFF6C4CF5)],
  );
  static const gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFD37A), Color(0xFFE8A23C)],
  );
  static const emerald = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4FD8B2), Color(0xFF2FA581)],
  );
  static const rose = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8F9F), Color(0xFFE4647A)],
  );
  static const iridescent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C5CFF), Color(0xFF8F7BFF), Color(0xFF5FD4FF)],
    stops: [0, 0.38, 1],
  );
  static const auroraInk = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF271D54), Color(0xFF3A2A78)],
  );
}
