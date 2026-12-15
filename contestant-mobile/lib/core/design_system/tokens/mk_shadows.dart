import 'package:flutter/material.dart';
import 'mk_colors.dart';

/// Soft atmospheric elevations, glass halos, and multi-layer Luminous Royal gradients.
@immutable
class MkShadows {
  const MkShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0D11132B),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: Color(0x2811132B),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> floatingGlass = [
    BoxShadow(
      color: Color(0x1F29204B),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x148874CB),
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> luminousViolet = [
    BoxShadow(
      color: Color(0x3D8874CB),
      blurRadius: 26,
      spreadRadius: -2,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> subtlePill = [
    BoxShadow(
      color: Color(0x1411132B),
      blurRadius: 10,
      offset: Offset(0, 3),
    ),
  ];

  static const List<BoxShadow> goldGlow = elevated;

  static const List<BoxShadow> pastelSoft = [
    BoxShadow(
      color: Color(0x1A8874CB),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> pastelLifted = [
    BoxShadow(
      color: Color(0x338874CB),
      blurRadius: 40,
      offset: Offset(0, 20),
    ),
  ];
}

@immutable
class MkGradients {
  const MkGradients._();

  static const LinearGradient luminousNight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.55, 1.0],
    colors: [
      MkColors.midnightIndigo,
      MkColors.deepRoyalPlum,
      Color(0xFF392E63),
    ],
  );

  static const LinearGradient royalHorizon = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.62, 1.0],
    colors: [
      MkColors.midnightIndigo,
      MkColors.deepRoyalPlum,
      MkColors.royalViolet,
    ],
  );

  static const LinearGradient royalPlum = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      MkColors.royalViolet,
      MkColors.deepRoyalPlum,
      MkColors.midnightIndigo,
    ],
  );

  static const LinearGradient violetSilk = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      MkColors.royalViolet,
      MkColors.softViolet,
    ],
  );

  static const LinearGradient midnightVelvet = luminousNight;

  static const LinearGradient plumProgress = LinearGradient(
    colors: [
      MkColors.royalViolet,
      MkColors.softViolet,
      MkColors.lavenderGlow,
    ],
  );

  static const LinearGradient champagneGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      MkColors.champagne,
      Color(0xFFE7CFA0),
    ],
  );

  static const LinearGradient lavenderMist = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      MkColors.pureWhite,
      MkColors.mist,
    ],
  );

  static const LinearGradient ivorySilk = lavenderMist;

  static const RadialGradient violetAmbientGlow = RadialGradient(
    center: Alignment(0.55, -0.45),
    radius: 0.95,
    colors: [
      Color(0x528874CB),
      Color(0x1E51417F),
      Colors.transparent,
    ],
  );

  static const RadialGradient champagneSpotlight = RadialGradient(
    center: Alignment(0.42, -0.5),
    radius: 0.9,
    colors: [
      Color(0x3CD7B982),
      Color(0x14A58BE2),
      Colors.transparent,
    ],
  );

  static const RadialGradient crownSpotlight = champagneSpotlight;
}
