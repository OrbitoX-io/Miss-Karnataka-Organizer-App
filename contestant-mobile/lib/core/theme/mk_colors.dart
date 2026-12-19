import 'package:flutter/material.dart';
import 'mk_tokens.dart';

/// Semantic colors exposed through ThemeData.extensions.
/// Access via `context.mk.violet` etc.
@immutable
class MKColors extends ThemeExtension<MKColors> {
  const MKColors({
    required this.mist,
    required this.white,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.faint,
    required this.violet,
    required this.violetDeep,
    required this.violetSoft,
    required this.lavender,
    required this.champagne,
    required this.gold,
    required this.goldSoft,
    required this.goldText,
    required this.cyan,
    required this.mint,
    required this.blush,
    required this.emerald,
    required this.emeraldSoft,
    required this.crimson,
    required this.crimsonSoft,
    required this.amber,
    required this.amberSoft,
    required this.line,
    required this.lineStrong,
    required this.surface,
    required this.scrim,
  });

  final Color mist;
  final Color white;
  final Color ink;
  final Color ink2;
  final Color muted;
  final Color faint;
  final Color violet;
  final Color violetDeep;
  final Color violetSoft;
  final Color lavender;
  final Color champagne;
  final Color gold;
  final Color goldSoft;
  final Color goldText;
  final Color cyan;
  final Color mint;
  final Color blush;
  final Color emerald;
  final Color emeraldSoft;
  final Color crimson;
  final Color crimsonSoft;
  final Color amber;
  final Color amberSoft;
  final Color line;
  final Color lineStrong;
  final Color surface;
  final Color scrim;

  factory MKColors.light() => MKColors(
        mist: MKColor.mist,
        white: MKColor.white,
        ink: MKColor.ink,
        ink2: MKColor.ink2,
        muted: MKColor.muted,
        faint: MKColor.faint,
        violet: MKColor.violet,
        violetDeep: MKColor.violetDeep,
        violetSoft: MKColor.violetSoft,
        lavender: MKColor.lavender,
        champagne: MKColor.champagne,
        gold: MKColor.gold,
        goldSoft: MKColor.goldSoft,
        goldText: MKColor.goldText,
        cyan: MKColor.cyan,
        mint: MKColor.mint,
        blush: MKColor.blush,
        emerald: MKColor.emerald,
        emeraldSoft: MKColor.emeraldSoft,
        crimson: MKColor.crimson,
        crimsonSoft: MKColor.crimsonSoft,
        amber: MKColor.amber,
        amberSoft: MKColor.amberSoft,
        line: MKColor.line,
        lineStrong: MKColor.lineStrong,
        surface: MKColor.white,
        scrim: const Color(0xFF2E2168),
      );

  /// Dark variant — future-proofed. Swap the palette while keeping the same
  /// semantic keys so every widget keeps working.
  factory MKColors.dark() => const MKColors(
        mist: Color(0xFF0E0B1E),
        white: Color(0xFF1A1530),
        ink: Color(0xFFF2EFFF),
        ink2: Color(0xFFC6BDEE),
        muted: Color(0xFF9A92BC),
        faint: Color(0xFF6B6390),
        violet: Color(0xFF9F85FF),
        violetDeep: Color(0xFFB9A6FF),
        violetSoft: Color(0xFF2A2150),
        lavender: Color(0xFF3D3172),
        champagne: Color(0xFFE4C794),
        gold: Color(0xFFFFC35C),
        goldSoft: Color(0xFF3A2A10),
        goldText: Color(0xFFFFD37A),
        cyan: Color(0xFF7FE0FF),
        mint: Color(0xFF7AF0DA),
        blush: Color(0xFFFFC7E0),
        emerald: Color(0xFF4BCFA4),
        emeraldSoft: Color(0xFF143A2A),
        crimson: Color(0xFFFF7B91),
        crimsonSoft: Color(0xFF3A1A24),
        amber: Color(0xFFFFC35C),
        amberSoft: Color(0xFF3A2A10),
        line: Color(0x14FFFFFF),
        lineStrong: Color(0x26FFFFFF),
        surface: Color(0xFF1A1530),
        scrim: Color(0xFF0A0718),
      );

  @override
  MKColors copyWith({
    Color? mist,
    Color? white,
    Color? ink,
    Color? ink2,
    Color? muted,
    Color? faint,
    Color? violet,
    Color? violetDeep,
    Color? violetSoft,
    Color? lavender,
    Color? champagne,
    Color? gold,
    Color? goldSoft,
    Color? goldText,
    Color? cyan,
    Color? mint,
    Color? blush,
    Color? emerald,
    Color? emeraldSoft,
    Color? crimson,
    Color? crimsonSoft,
    Color? amber,
    Color? amberSoft,
    Color? line,
    Color? lineStrong,
    Color? surface,
    Color? scrim,
  }) {
    return MKColors(
      mist: mist ?? this.mist,
      white: white ?? this.white,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      violet: violet ?? this.violet,
      violetDeep: violetDeep ?? this.violetDeep,
      violetSoft: violetSoft ?? this.violetSoft,
      lavender: lavender ?? this.lavender,
      champagne: champagne ?? this.champagne,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      goldText: goldText ?? this.goldText,
      cyan: cyan ?? this.cyan,
      mint: mint ?? this.mint,
      blush: blush ?? this.blush,
      emerald: emerald ?? this.emerald,
      emeraldSoft: emeraldSoft ?? this.emeraldSoft,
      crimson: crimson ?? this.crimson,
      crimsonSoft: crimsonSoft ?? this.crimsonSoft,
      amber: amber ?? this.amber,
      amberSoft: amberSoft ?? this.amberSoft,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      surface: surface ?? this.surface,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  MKColors lerp(covariant ThemeExtension<MKColors>? other, double t) {
    if (other is! MKColors) return this;
    return MKColors(
      mist: Color.lerp(mist, other.mist, t)!,
      white: Color.lerp(white, other.white, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      ink2: Color.lerp(ink2, other.ink2, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      violet: Color.lerp(violet, other.violet, t)!,
      violetDeep: Color.lerp(violetDeep, other.violetDeep, t)!,
      violetSoft: Color.lerp(violetSoft, other.violetSoft, t)!,
      lavender: Color.lerp(lavender, other.lavender, t)!,
      champagne: Color.lerp(champagne, other.champagne, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      goldText: Color.lerp(goldText, other.goldText, t)!,
      cyan: Color.lerp(cyan, other.cyan, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      blush: Color.lerp(blush, other.blush, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldSoft: Color.lerp(emeraldSoft, other.emeraldSoft, t)!,
      crimson: Color.lerp(crimson, other.crimson, t)!,
      crimsonSoft: Color.lerp(crimsonSoft, other.crimsonSoft, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}
