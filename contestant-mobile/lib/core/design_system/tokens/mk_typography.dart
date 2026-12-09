import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'mk_colors.dart';

/// Editorial luxury pageant typography tokens.
/// Uses Cormorant Garamond for ceremonial display titles and Plus Jakarta Sans for clean UI body copy.
@immutable
class MkTypography {
  const MkTypography._();

  /// Allows deterministic offline font fallback in unit/golden tests without bundled font assets.
  static bool useSystemFonts = false;

  static TextStyle displayFont({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.15,
    double letterSpacing = -0.3,
    Color color = MkColors.ink,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontFamily: 'Georgia',
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );
    }
    return GoogleFonts.cormorantGaramond(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle bodyFont({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.45,
    double letterSpacing = 0.0,
    Color color = MkColors.ink,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle get heroDisplay => displayFont(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.08,
        letterSpacing: -0.5,
      );

  static TextStyle get pageTitle => displayFont(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.15,
      );

  static TextStyle get sectionTitle => displayFont(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.2,
      );

  static TextStyle get cardTitle => bodyFont(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
      );

  static TextStyle get eyebrow => bodyFont(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 1.8,
        color: MkColors.goldText,
      );

  static TextStyle get displayName => useSystemFonts
      ? const TextStyle(
          fontFamily: 'Georgia',
          fontSize: 32,
          height: 1.1,
          letterSpacing: -0.5,
          color: MkColors.ivory,
        )
      : GoogleFonts.carattere(
          fontSize: 32,
          height: 1.1,
          letterSpacing: -0.5,
          color: MkColors.ivory,
        );

  static TextStyle get editorialEyebrow => bodyFont(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 2.4,
        color: MkColors.champagneGold,
      );

  static TextStyle get body => bodyFont(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
      );

  static TextStyle get bodyMedium => bodyFont(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.45,
      );

  static TextStyle get caption => bodyFont(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: MkColors.inkMuted,
      );

  static TextStyle get label => bodyFont(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.3,
      );

  static TextStyle get button => bodyFont(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.15,
        letterSpacing: 0.4,
      );

  static TextStyle get metricValue => displayFont(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.1,
      );

  static TextTheme buildTextTheme() {
    return TextTheme(
      displayLarge: heroDisplay,
      displayMedium: pageTitle,
      headlineMedium: sectionTitle,
      titleLarge: sectionTitle,
      titleMedium: cardTitle,
      bodyLarge: body.copyWith(fontSize: 15),
      bodyMedium: body,
      bodySmall: caption,
      labelLarge: button,
      labelMedium: label,
      labelSmall: eyebrow,
    );
  }
}
