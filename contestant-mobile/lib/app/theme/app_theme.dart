import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design_system/tokens/mk_colors.dart';
import '../../core/design_system/tokens/mk_spacing.dart';
import '../../core/design_system/tokens/mk_typography.dart';

/// Central Material 3 light ThemeData built from the Miss Karnataka editorial tokens.
class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: MkColors.softViolet,
      brightness: Brightness.light,
      primary: MkColors.primaryInk,
      onPrimary: MkColors.pureWhite,
      secondary: MkColors.softViolet,
      onSecondary: MkColors.pureWhite,
      tertiary: MkColors.champagne,
      surface: MkColors.pureWhite,
      onSurface: MkColors.primaryInk,
      error: MkColors.liveCoral,
      onError: MkColors.pureWhite,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: MkColors.canvas,
      dividerColor: MkColors.pearlLavender.withValues(alpha: 0.55),
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textTheme: MkTypography.buildTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: MkColors.primaryInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: MkTypography.sectionTitle,
      ),
      dividerTheme: DividerThemeData(
        color: MkColors.pearlLavender.withValues(alpha: 0.55),
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: MkColors.pureWhite.withValues(alpha: 0.85),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: MkColors.pureWhite),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MkColors.pureWhite,
        contentPadding: const EdgeInsets.all(18),
        hintStyle: MkTypography.body.copyWith(
          color: MkColors.primaryInk.withValues(alpha: 0.35),
          fontSize: 14,
        ),
        labelStyle: MkTypography.label.copyWith(
          color: MkColors.primaryInk.withValues(alpha: 0.65),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: MkColors.softViolet.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MkColors.liveCoral),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MkColors.liveCoral, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MkColors.primaryInk,
          foregroundColor: MkColors.pureWhite,
          elevation: 0,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
          textStyle: MkTypography.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MkColors.primaryInk,
          backgroundColor: MkColors.pureWhite,
          side: BorderSide(
            color: MkColors.pearlLavender.withValues(alpha: 0.85),
          ),
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
          textStyle: MkTypography.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MkColors.softViolet,
          textStyle: MkTypography.label.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: MkColors.pureWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: MkTypography.sectionTitle,
        contentTextStyle: MkTypography.body.copyWith(
          color: MkColors.secondaryInk,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: MkColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        headerBackgroundColor: MkColors.primaryInk,
        headerForegroundColor: MkColors.pureWhite,
        headerHeadlineStyle: MkTypography.serifDisplayFont(
          fontSize: 30,
          fontWeight: FontWeight.w600,
          color: MkColors.pureWhite,
        ),
        headerHelpStyle: MkTypography.eyebrow.copyWith(
          color: MkColors.champagne,
        ),
        weekdayStyle: MkTypography.caption.copyWith(
          color: MkColors.softViolet,
          fontWeight: FontWeight.w700,
        ),
        dayStyle: MkTypography.bodyMedium.copyWith(fontSize: 13),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return MkColors.pureWhite;
          if (states.contains(WidgetState.disabled)) {
            return MkColors.secondaryInk.withValues(alpha: 0.38);
          }
          return MkColors.primaryInk;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return MkColors.softViolet;
          return null;
        }),
        todayForegroundColor: WidgetStateProperty.all(MkColors.softViolet),
        todayBorder: const BorderSide(color: MkColors.softViolet),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return MkColors.pureWhite;
          return MkColors.primaryInk;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return MkColors.softViolet;
          return null;
        }),
        dividerColor: MkColors.border,
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: MkColors.softViolet,
          textStyle: MkTypography.label.copyWith(fontWeight: FontWeight.w700),
        ),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: MkColors.secondaryInk,
          textStyle: MkTypography.label,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MkColors.pureWhite,
        selectedColor: MkColors.primaryInk,
        labelStyle: MkTypography.label,
        shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
        side: BorderSide(color: MkColors.pearlLavender.withValues(alpha: 0.7)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return MkColors.softViolet;
          }
          return null;
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MkColors.primaryInk,
        contentTextStyle: MkTypography.body.copyWith(color: MkColors.pureWhite),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
