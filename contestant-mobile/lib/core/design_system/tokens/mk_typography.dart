import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'mk_colors.dart';

/// Editorial modern pageant typography tokens.
/// Uses clean sans-serif readability with restrained editorial display accents.
@immutable
class MkTypography {
  const MkTypography._();

  /// Deterministic offline font fallback for widget and golden tests.
  static bool useSystemFonts = false;

  static TextStyle displayFont({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.12,
    double letterSpacing = -0.6,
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

  static TextStyle serifDisplayFont({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.12,
    double letterSpacing = -0.4,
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
        fontSize: 34,
        fontWeight: FontWeight.w600,
        height: 1.08,
        letterSpacing: -1.1,
      );

  static TextStyle get pageTitle => displayFont(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.14,
        letterSpacing: -0.7,
      );

  static TextStyle get sectionTitle => displayFont(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.22,
        letterSpacing: -0.35,
      );

  static TextStyle get cardTitle => bodyFont(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        height: 1.3,
      );

  static TextStyle get eyebrow => bodyFont(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        height: 1.2,
        letterSpacing: 1.8,
        color: MkColors.primaryPlum,
      );

  static TextStyle get editorialEyebrow => eyebrow;

  static TextStyle get eyebrowGold =>
      eyebrow.copyWith(color: MkColors.softGold);

  static TextStyle get displayName => serifDisplayFont(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.15,
        color: MkColors.ink,
      );

  static TextStyle get serifSubtitle => serifDisplayFont(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        height: 1.24,
        color: MkColors.ink,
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
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.1,
      );

  static TextStyle get button => bodyFont(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: 0.2,
      );

  static TextStyle get metricValue => displayFont(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.0,
      );

  static TextTheme buildTextTheme() {
    return TextTheme(
      displayLarge: heroDisplay,
      headlineLarge: pageTitle,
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
