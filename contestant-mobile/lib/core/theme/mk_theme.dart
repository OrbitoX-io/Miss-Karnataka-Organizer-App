import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../design_system/tokens/mk_typography.dart';
import 'mk_colors.dart';

/// Builds the complete ThemeData for the Miss Karnataka contestant app.
/// Every Material component is themed so standard widgets (ElevatedButton,
/// TextField, Switch, BottomSheet, Dialog…) match Pastel Couture out of the box.
class MKTheme {
  static ThemeData light() => _build(
        brightness: Brightness.light,
        colors: MKColors.light(),
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        colors: MKColors.dark(),
      );

  static ThemeData _build({
    required Brightness brightness,
    required MKColors colors,
  }) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.violet,
      onPrimary: Colors.white,
      primaryContainer: colors.violetSoft,
      onPrimaryContainer: colors.violetDeep,
      secondary: colors.gold,
      onSecondary: const Color(0xFF2E1B04),
      secondaryContainer: colors.goldSoft,
      onSecondaryContainer: colors.goldText,
      tertiary: colors.cyan,
      onTertiary: Colors.white,
      tertiaryContainer: colors.cyan.withValues(alpha: 0.16),
      onTertiaryContainer: colors.violetDeep,
      error: colors.crimson,
      onError: Colors.white,
      errorContainer: colors.crimsonSoft,
      onErrorContainer: colors.crimson,
      surface: colors.surface,
      onSurface: colors.ink,
      surfaceContainerHighest: colors.violetSoft,
      surfaceContainerHigh: colors.mist,
      outline: colors.lineStrong,
      outlineVariant: colors.line,
      shadow: colors.violet,
      scrim: colors.scrim,
      inverseSurface: colors.ink,
      onInverseSurface: Colors.white,
      inversePrimary: colors.lavender,
    );

    final useSystemFonts = MkTypography.useSystemFonts;
    TextStyle sansStyle({
      double? fontSize,
      FontWeight? fontWeight,
      double? letterSpacing,
      double? height,
      Color? color,
    }) =>
        useSystemFonts
            ? TextStyle(
                fontSize: fontSize,
                fontWeight: fontWeight,
                letterSpacing: letterSpacing,
                height: height,
                color: color,
              )
            : GoogleFonts.plusJakartaSans(
                fontSize: fontSize,
                fontWeight: fontWeight,
                letterSpacing: letterSpacing,
                height: height,
                color: color,
              );

    final textTheme = _buildTextTheme(colors, brightness);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.mist,
      canvasColor: colors.mist,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [colors],
      splashFactory: InkSparkle.splashFactory,

      // ── App bar ────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: colors.ink,
        systemOverlayStyle: brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        titleTextStyle: textTheme.headlineSmall,
      ),

      // ── Elevated buttons (fallback for standard usage) ─────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.violet,
          foregroundColor: Colors.white,
          disabledBackgroundColor: colors.violet.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: sansStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),

      // ── Filled buttons ─────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.violet,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const StadiumBorder(),
          elevation: 0,
          textStyle: sansStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // ── Outlined / ghost buttons ───────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.ink,
          backgroundColor: colors.surface,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: BorderSide(color: colors.lineStrong, width: 1.2),
          shape: const StadiumBorder(),
          textStyle: sansStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // ── Text buttons ───────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.violetDeep,
          textStyle: sansStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // ── Icon buttons ───────────────────────────────────────
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colors.ink2,
          backgroundColor: colors.surface,
          minimumSize: const Size(38, 38),
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
        ),
      ),

      // ── Input fields ───────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        hintStyle: sansStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: colors.faint,
        ),
        labelStyle: sansStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: colors.muted,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: colors.violet.withValues(alpha: 0.16), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: colors.violet.withValues(alpha: 0.16), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.violet, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.crimson, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.crimson, width: 1.6),
        ),
      ),

      // ── Chips ──────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: colors.surface,
        selectedColor: colors.violetDeep,
        disabledColor: colors.line.withValues(alpha: 0.4),
        side: BorderSide(color: colors.line, width: 1),
        labelStyle: sansStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: colors.ink2,
        ),
        secondaryLabelStyle: sansStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),

      // ── Switch ─────────────────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.violet;
          return colors.violet.withValues(alpha: 0.2);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      // ── Checkbox ───────────────────────────────────────────
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.violet;
          return Colors.transparent;
        }),
        side: BorderSide(color: colors.violet.withValues(alpha: 0.4), width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),

      // ── Divider ────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: colors.line,
        thickness: 1,
        space: 1,
      ),

      // ── Card ───────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.white, width: 1.5),
        ),
        margin: EdgeInsets.zero,
      ),

      // ── Dialog ─────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: colors.white, width: 1.5),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: colors.muted),
      ),

      // ── Bottom sheet ───────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBackgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        clipBehavior: Clip.antiAlias,
      ),

      // ── SnackBar (fallback; prefer MKToast) ────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.violetDeep,
        contentTextStyle: sansStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
        elevation: 0,
      ),

      // ── Tooltip ────────────────────────────────────────────
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.violetDeep,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: sansStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),

      // ── Progress indicator ─────────────────────────────────
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.violet,
        linearTrackColor: colors.violet.withValues(alpha: 0.12),
        circularTrackColor: colors.violet.withValues(alpha: 0.12),
      ),

      // ── Page transitions ───────────────────────────────────
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  /// Serif for headlines/display; sans for everything else.
  static TextTheme _buildTextTheme(MKColors colors, Brightness brightness) {
    final useSystemFonts = MkTypography.useSystemFonts;
    final serifBase = useSystemFonts
        ? TextStyle(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            height: 1.08,
          )
        : GoogleFonts.cormorantGaramond(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            height: 1.08,
          );
    final sansBase = useSystemFonts
        ? TextStyle(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            height: 1.4,
          )
        : GoogleFonts.plusJakartaSans(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            height: 1.4,
          );

    return TextTheme(
      // ── Display & headline: serif ──────────────────────────
      displayLarge: serifBase.copyWith(fontSize: 44),
      displayMedium: serifBase.copyWith(fontSize: 36),
      displaySmall: serifBase.copyWith(fontSize: 30),
      headlineLarge: serifBase.copyWith(fontSize: 28),
      headlineMedium: serifBase.copyWith(fontSize: 24),
      headlineSmall: serifBase.copyWith(fontSize: 21),

      // ── Title: sans bold ───────────────────────────────────
      titleLarge: sansBase.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        height: 1.2,
      ),
      titleMedium: sansBase.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      titleSmall: sansBase.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        height: 1.3,
      ),

      // ── Body: sans ─────────────────────────────────────────
      bodyLarge: sansBase.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.5,
      ),
      bodyMedium: sansBase.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: colors.ink2,
        height: 1.5,
      ),
      bodySmall: sansBase.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: colors.muted,
        height: 1.45,
      ),

      // ── Labels (buttons, chips, eyebrow) ───────────────────
      labelLarge: sansBase.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      ),
      labelMedium: sansBase.copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
      labelSmall: sansBase.copyWith(
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
      ),
    );
  }
}
