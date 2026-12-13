import 'package:flutter/material.dart';

/// Miss Karnataka — Luminous Royal Palette & Semantic Surface Tokens.
/// Combines deep cinematic Midnight Indigo & Royal Violet atmospheric depths
/// with bright Mist surfaces, Pearl Lavender rim illumination, and Champagne highlights.
@immutable
class MkColors {
  const MkColors._();

  // Core Luminous Royal Palette
  static const Color midnightIndigo = Color(0xFF11132B);
  static const Color deepRoyalPlum = Color(0xFF29204B);
  static const Color royalViolet = Color(0xFF51417F);
  static const Color softViolet = Color(0xFF8874CB);
  static const Color lavenderGlow = Color(0xFFA58BE2);
  static const Color pearlLavender = Color(0xFFDCCBFF);
  static const Color mist = Color(0xFFF4EEFF);
  static const Color champagne = Color(0xFFD7B982);
  static const Color pureWhite = Color(0xFFFFFFFF);

  // Light Editorial & Surface Hierarchy (preserves high legibility on form/list screens)
  static const Color canvas = Color(0xFFF7F4FC);
  static const Color surface = pureWhite;
  static const Color softSurface = mist;
  static const Color primaryInk = Color(0xFF1A1730);
  static const Color secondaryInk = Color(0xFF5E5776);
  static const Color primaryPlum = royalViolet;
  static const Color deepPlum = deepRoyalPlum;
  static const Color softPlum = Color(0xFFEDE6FD);
  static const Color lavender = pearlLavender;
  static const Color mutedGold = champagne;
  static const Color softGold = Color(0xFFF6EFE0);
  static const Color border = Color(0xFFE6DDF8);

  // Translucent & Frosted Glass Surfaces
  static const Color glassDark = Color(0x5229204B);
  static const Color glassDarkStrong = Color(0x7A11132B);
  static const Color glassLight = Color(0xDEFFFFFF);
  static const Color glassMist = Color(0xCCF4EEFF);
  static const Color glassBorderDark = Color(0x4ADCCBFF);
  static const Color glassBorderLight = Color(0xFFDCCBFF);
  static const Color violetAmbient = Color(0x478874CB);
  static const Color champagneAmbient = Color(0x36D7B982);

  // Focal Gradients & Brand Accents
  static const Color plumGradientStart = royalViolet;
  static const Color plumGradientMid = deepRoyalPlum;
  static const Color plumGradientEnd = midnightIndigo;
  static const Color plumAccentLight = softViolet;

  // Semantic Aliases mapped smoothly across existing screens
  static const Color obsidian = midnightIndigo;
  static const Color midnightPlum = deepRoyalPlum;
  static const Color deepPlumElevated = deepRoyalPlum;
  static const Color deepPlumDeep = midnightIndigo;
  static const Color deepPlumSurface = midnightIndigo;
  static const Color deepPlumBorder = Color(0xFF473A72);
  static const Color royalBurgundy = royalViolet;

  static const Color royalGold = champagne;
  static const Color champagneGold = champagne;
  static const Color champagneGlow = Color(0xFFF5E6C8);
  static const Color warmGold = Color(0xFFE0C493);
  static const Color goldLight = Color(0xFFF1E1C2);
  static const Color goldPale = softGold;
  static const Color goldText = Color(0xFF7D5C2B);
  static const Color goldBorder = Color(0x4DD7B982);
  static const Color glassOverlay = Color(0x1FFFFFFF);
  static const Color sandalwood = Color(0xFF8A6740);

  static const Color pearlWhite = pureWhite;
  static const Color ivory = canvas;
  static const Color warmIvory = Color(0xFFFCFAFF);
  static const Color softLavender = mist;
  static const Color surfaceSubtle = Color(0xFFF1EBFE);
  static const Color borderStrong = pearlLavender;

  // Typography Ink
  static const Color ink = primaryInk;
  static const Color inkSecondary = Color(0xFF47405E);
  static const Color inkMuted = secondaryInk;
  static const Color inkSubtle = Color(0xFF8B83A2);
  static const Color inkOnDark = pureWhite;
  static const Color inkOnDarkMuted = pearlLavender;

  // Amethyst Interactive Alias
  static const Color amethyst = royalViolet;
  static const Color amethystDark = deepRoyalPlum;
  static const Color amethystPale = softPlum;

  // Semantic Status Colors (WCAG contrast balanced against Mist & PureWhite)
  static const Color success = Color(0xFF2E7D64);
  static const Color successPale = Color(0xFFE4F4EE);
  static const Color warning = Color(0xFF9C6826);
  static const Color warningPale = Color(0xFFF8EEDB);
  static const Color error = Color(0xFFB5495B);
  static const Color crimsonSoft = Color(0xFFB5495B);
  static const Color liveCoral = Color(0xFFF26B5E);
  static const Color errorPale = Color(0xFFFAE8EB);
  static const Color info = royalViolet;
  static const Color infoPale = softPlum;
}
