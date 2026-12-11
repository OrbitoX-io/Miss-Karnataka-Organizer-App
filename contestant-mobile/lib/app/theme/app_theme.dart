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
      seedColor: MkColors.primaryPlum,
      brightness: Brightness.light,
      primary: MkColors.primaryPlum,
      onPrimary: MkColors.surface,
      secondary: MkColors.mutedGold,
      onSecondary: MkColors.surface,
      surface: MkColors.surface,
      onSurface: MkColors.primaryInk,
      error: MkColors.error,
      onError: MkColors.surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: MkColors.canvas,
      dividerColor: MkColors.border,
      splashFactory: InkSparkle.splashFactory,
      textTheme: MkTypography.buildTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: MkColors.canvas,
        foregroundColor: MkColors.primaryInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: MkTypography.sectionTitle,
      ),
      dividerTheme: const DividerThemeData(
        color: MkColors.border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: MkColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: MkRadii.xlAll,
          side: const BorderSide(color: MkColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MkColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: MkTypography.body.copyWith(
          color: MkColors.inkSubtle,
          fontSize: 14,
        ),
        labelStyle: MkTypography.label.copyWith(color: MkColors.secondaryInk),
        border: OutlineInputBorder(
          borderRadius: MkRadii.lgAll,
          borderSide: const BorderSide(color: MkColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: MkRadii.lgAll,
          borderSide: const BorderSide(color: MkColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MkRadii.lgAll,
          borderSide: const BorderSide(color: MkColors.primaryPlum, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: MkRadii.lgAll,
          borderSide: const BorderSide(color: MkColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: MkRadii.lgAll,
          borderSide: const BorderSide(color: MkColors.error, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MkColors.primaryPlum,
          foregroundColor: MkColors.surface,
          elevation: 0,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: MkRadii.lgAll),
          textStyle: MkTypography.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MkColors.primaryPlum,
          side: const BorderSide(color: MkColors.lavender),
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(borderRadius: MkRadii.lgAll),
          textStyle: MkTypography.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MkColors.primaryPlum,
          textStyle: MkTypography.label.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: MkColors.surface,
        shape: RoundedRectangleBorder(borderRadius: MkRadii.xxlAll),
        titleTextStyle: MkTypography.sectionTitle,
        contentTextStyle: MkTypography.body.copyWith(
          color: MkColors.secondaryInk,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: MkColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MkColors.surface,
        selectedColor: MkColors.primaryPlum,
        labelStyle: MkTypography.label,
        shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
        side: const BorderSide(color: MkColors.border),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return MkColors.primaryPlum;
          }
          return null;
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MkColors.deepPlum,
        contentTextStyle: MkTypography.body.copyWith(color: MkColors.inkOnDark),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: MkRadii.mdAll),
      ),
    );
  }
}
