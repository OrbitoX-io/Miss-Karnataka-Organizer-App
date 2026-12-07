import 'package:flutter/material.dart';
import 'mk_colors.dart';

/// Elevation, shadow, and gradient tokens.
@immutable
class MkShadows {
  const MkShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0E302037),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: Color(0x1A21142A),
      blurRadius: 30,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> goldGlow = [
    BoxShadow(
      color: Color(0x33C9A24D),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];
}

@immutable
class MkGradients {
  const MkGradients._();

  static const LinearGradient royalPlum = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      MkColors.obsidian,
      MkColors.deepPlum,
      MkColors.royalBurgundy,
    ],
  );

  static const LinearGradient midnightVelvet = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      MkColors.obsidian,
      MkColors.midnightPlum,
      MkColors.deepPlum,
    ],
  );

  static const LinearGradient champagneGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      MkColors.champagneGold,
      MkColors.royalGold,
      MkColors.sandalwood,
    ],
  );

  static const LinearGradient ivorySilk = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      MkColors.pearlWhite,
      MkColors.ivory,
      MkColors.softLavender,
    ],
  );

  static const RadialGradient crownSpotlight = RadialGradient(
    center: Alignment(0, -0.35),
    radius: 0.95,
    colors: [
      Color(0x40D5AD6A),
      Color(0x156B244C),
      Colors.transparent,
    ],
  );
}
