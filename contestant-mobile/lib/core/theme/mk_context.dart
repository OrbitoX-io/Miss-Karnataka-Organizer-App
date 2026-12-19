import 'package:flutter/material.dart';
import 'mk_colors.dart';

extension MKContext on BuildContext {
  /// Semantic colors from the current theme (falls back to light palette if
  /// read from an overlay above the scoped theme).
  MKColors get mk =>
      Theme.of(this).extension<MKColors>() ?? MKColors.light();

  /// Shorthand for Theme.of(context).textTheme.
  TextTheme get mkText => Theme.of(this).textTheme;

  /// Serif style (headings). Applies Cormorant via headline slots.
  TextStyle get mkSerif => mkText.headlineMedium!;

  /// Sans style (body, labels).
  TextStyle get mkSans => mkText.bodyMedium!;

  /// Eyebrow style — small uppercase tracked label.
  TextStyle get mkEyebrow => mkText.labelSmall!.copyWith(
        color: mk.violet,
        letterSpacing: 1.6,
      );
}
