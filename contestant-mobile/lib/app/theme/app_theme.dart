import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design_system/tokens/mk_colors.dart';
import '../../core/design_system/tokens/mk_spacing.dart';
import '../../core/design_system/tokens/mk_typography.dart';

/// Central ThemeData constructed exclusively from Miss Karnataka design tokens.
class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: MkColors.deepPlum,
      brightness: Brightness.light,
      primary: MkColors.deepPlum,
      onPrimary: MkColors.pearlWhite,
      secondary: MkColors.champagneGold,
      onSecondary: MkColors.obsidian,
      surface: MkColors.ivory,
      onSurface: MkColors.ink,
      error: MkColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: MkColors.ivory,
      textTheme: MkTypography.buildTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: MkColors.ivory,
        foregroundColor: MkColors.ink,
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
        color: MkColors.pearlWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: MkRadii.xlAll,
          side: const BorderSide(color: MkColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MkColors.surfaceSubtle,
        selectedColor: MkColors.deepPlum,
        labelStyle: MkTypography.label,
        shape: RoundedRectangleBorder(borderRadius: MkRadii.pillAll),
        side: const BorderSide(color: MkColors.borderStrong),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MkColors.deepPlum,
        contentTextStyle: MkTypography.body.copyWith(color: MkColors.ivory),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
