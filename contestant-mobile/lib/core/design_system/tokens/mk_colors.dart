import 'package:flutter/material.dart';

/// Centralized Miss Karnataka brand and semantic color tokens.
/// Aligned with `@mk/design-tokens` and the Miss Karnataka luxury pageant identity.
@immutable
class MkColors {
  const MkColors._();

  // Primary Brand Identity — Deep Plum, Midnight Purple, Near-Black, Champagne/Royal Gold
  static const Color obsidian = Color(0xFF0E0D11);
  static const Color midnightPlum = Color(0xFF1A1022);
  static const Color deepPlum = Color(0xFF28192F);
  static const Color deepPlumElevated = Color(0xFF34213D);
  static const Color deepPlumDeep = Color(0xFF21142A);
  static const Color deepPlumSurface = Color(0xFF1A0E14);
  static const Color deepPlumBorder = Color(0xFF54445B);
  static const Color royalBurgundy = Color(0xFF6B244C);

  // Gold & Metallic Champagne Accents
  static const Color royalGold = Color(0xFFC9A24D);
  static const Color champagneGold = Color(0xFFD5AD6A);
  static const Color champagneGlow = Color(0xFFFFF1C1);
  static const Color warmGold = Color(0xFFE3C27D);
  static const Color goldLight = Color(0xFFF2DFB8);
  static const Color goldPale = Color(0xFFF7EFDF);
  static const Color goldText = Color(0xFF8A6E3F);
  static const Color goldBorder = Color(0x33D4AF37);
  static const Color glassOverlay = Color(0x14FFFFFF);
  static const Color sandalwood = Color(0xFF8C6239);

  // Secondary Identity — Pearl White, Ivory, Soft Lavender, Muted Neutrals
  static const Color pearlWhite = Color(0xFFFFFEFD);
  static const Color ivory = Color(0xFFFAF7F2);
  static const Color warmIvory = Color(0xFFFBF9F6);
  static const Color softLavender = Color(0xFFF3EDF7);
  static const Color surfaceSubtle = Color(0xFFF8F5F9);
  static const Color border = Color(0xFFECE6ED);
  static const Color borderStrong = Color(0xFFDFD6E2);

  // Typography Ink
  static const Color ink = Color(0xFF302337);
  static const Color inkSecondary = Color(0xFF5A4C62);
  static const Color inkMuted = Color(0xFF8B7F90);
  static const Color inkSubtle = Color(0xFFA095A3);
  static const Color inkOnDark = Color(0xFFFAF7F2);
  static const Color inkOnDarkMuted = Color(0xFFCBBFD3);

  // Amethyst Interactive Accent
  static const Color amethyst = Color(0xFF7955A5);
  static const Color amethystDark = Color(0xFF634784);
  static const Color amethystPale = Color(0xFFF1EBF7);

  // Semantic Status Colors
  static const Color success = Color(0xFF438A6C);
  static const Color successPale = Color(0xFFE9F3ED);
  static const Color warning = Color(0xFF986E31);
  static const Color warningPale = Color(0xFFF8EFDF);
  static const Color error = Color(0xFFB3261E);
  static const Color crimsonSoft = Color(0xFFAD5E5B);
  static const Color errorPale = Color(0xFFF8ECEB);
  static const Color info = Color(0xFF5D4B8A);
  static const Color infoPale = Color(0xFFEEEAF6);
}
