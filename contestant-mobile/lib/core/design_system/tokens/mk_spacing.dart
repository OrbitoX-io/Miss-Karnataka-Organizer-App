import 'package:flutter/material.dart';

/// Spacing, border radii, and icon sizing tokens matched to the editorial prototype.
@immutable
class MkSpacing {
  const MkSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double xxxl = 40;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 18,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(18);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(15);
}

@immutable
class MkRadii {
  const MkRadii._();

  static const double sm = 10;
  static const double md = 13;
  static const double lg = 15;
  static const double xl = 19;
  static const double xxl = 23;
  static const double pill = 999;

  static const Radius pebbleA = Radius.circular(40);
  static const Radius pebbleB = Radius.circular(12);

  static final BorderRadius smAll = BorderRadius.circular(sm);
  static final BorderRadius mdAll = BorderRadius.circular(md);
  static final BorderRadius lgAll = BorderRadius.circular(lg);
  static final BorderRadius xlAll = BorderRadius.circular(xl);
  static final BorderRadius xxlAll = BorderRadius.circular(xxl);
  static final BorderRadius pillAll = BorderRadius.circular(pill);

  static const BorderRadius organicTopLeft = BorderRadius.only(
    topLeft: pebbleA,
    topRight: pebbleB,
    bottomLeft: pebbleB,
    bottomRight: pebbleA,
  );
}

@immutable
class MkIconSize {
  const MkIconSize._();

  static const double xs = 14;
  static const double sm = 18;
  static const double md = 21;
  static const double lg = 26;
  static const double xl = 38;
}
