import 'dart:ui';
import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

enum MkGlassVariant { darkFrosted, lightFrosted, mistTranslucent, pastelFrosted }

enum MkGradientVariant { luminousNight, royalSilk, champagneAccent, mistCard }

/// Selective translucent glass container with Pearl Lavender rim illumination.
/// Blur (`enableBlur`) defaults to `false` for 60fps scrolling performance and
/// is enabled selectively on hero overlays and floating glass badges.
class MkGlassSurface extends StatelessWidget {
  const MkGlassSurface({
    super.key,
    required this.child,
    this.variant = MkGlassVariant.darkFrosted,
    this.borderRadius,
    this.padding,
    this.enableBlur = false,
    this.blurSigma = 24,
    this.onTap,
    this.shadows,
    this.borderColor,
  });

  final Widget child;
  final MkGlassVariant variant;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool enableBlur;
  final double blurSigma;
  final VoidCallback? onTap;
  final List<BoxShadow>? shadows;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? MkRadii.xlAll;
    final (fillColor, defaultBorderColor, defaultShadows) = switch (variant) {
      MkGlassVariant.darkFrosted => (
          MkColors.glassDark,
          MkColors.glassBorderDark,
          null,
        ),
      MkGlassVariant.lightFrosted => (
          MkColors.glassLight,
          MkColors.glassBorderLight,
          MkShadows.floatingGlass,
        ),
      MkGlassVariant.mistTranslucent => (
          MkColors.glassMist,
          MkColors.border,
          MkShadows.card,
        ),
      MkGlassVariant.pastelFrosted => (
          MkColors.pureWhite.withValues(alpha: 0.85),
          MkColors.pureWhite,
          [
            BoxShadow(
              color: MkColors.softViolet.withValues(alpha: 0.08),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
    };

    final borderWidth =
        variant == MkGlassVariant.pastelFrosted ? 1.5 : 1.0;

    Widget body = Container(
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? defaultBorderColor,
          width: borderWidth,
        ),
        boxShadow: shadows ?? defaultShadows,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(MkSpacing.md),
            child: child,
          ),
        ),
      ),
    );

    if (enableBlur) {
      body = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: body,
        ),
      );
    }

    if (onTap == null) return body;
    return MkPressScale(onTap: onTap, child: body);
  }
}

/// Multi-stop dimensional gradient surface with subtle top rim illumination.
class MkGradientSurface extends StatelessWidget {
  const MkGradientSurface({
    super.key,
    required this.child,
    this.variant = MkGradientVariant.luminousNight,
    this.borderRadius,
    this.padding,
    this.onTap,
  });

  final Widget child;
  final MkGradientVariant variant;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? MkRadii.xlAll;
    final (gradient, borderColor, shadows) = switch (variant) {
      MkGradientVariant.luminousNight => (
          MkGradients.luminousNight,
          MkColors.glassBorderDark,
          MkShadows.elevated,
        ),
      MkGradientVariant.royalSilk => (
          MkGradients.violetSilk,
          MkColors.lavenderGlow.withValues(alpha: 0.45),
          MkShadows.luminousViolet,
        ),
      MkGradientVariant.champagneAccent => (
          MkGradients.champagneGold,
          MkColors.goldBorder,
          MkShadows.card,
        ),
      MkGradientVariant.mistCard => (
          MkGradients.lavenderMist,
          MkColors.border,
          MkShadows.card,
        ),
    };

    final box = DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: shadows,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: padding ?? MkSpacing.cardPadding,
            child: child,
          ),
        ),
      ),
    );

    if (onTap == null) return box;
    return MkPressScale(onTap: onTap, child: box);
  }
}

/// Multi-layer atmospheric Midnight Indigo & Royal Violet backdrop with flowing
/// translucent silk ribbon curves and soft ambient light fields.
class MkAtmosphericBackdrop extends StatelessWidget {
  const MkAtmosphericBackdrop({
    super.key,
    this.child,
    this.animateAmbient = false,
  });

  final Widget? child;
  final bool animateAmbient;

  @override
  Widget build(BuildContext context) {
    if (child == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: MkGradients.royalHorizon),
            ),
          ),
          MkAmbientGlow(enabled: animateAmbient),
          const RepaintBoundary(
            child: CustomPaint(painter: _LuminousWavePainter()),
          ),
        ],
      );
    }

    return Stack(
      fit: StackFit.passthrough,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: MkGradients.royalHorizon),
            ),
          ),
        ),
        Positioned.fill(child: MkAmbientGlow(enabled: animateAmbient)),
        const Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _LuminousWavePainter()),
          ),
        ),
        child!,
      ],
    );
  }
}

class _LuminousWavePainter extends CustomPainter {
  const _LuminousWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ribbon = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.62)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.36,
        size.width * 0.68,
        size.height * 0.72,
        size.width * 1.1,
        size.height * 0.34,
      )
      ..lineTo(size.width * 1.1, size.height)
      ..lineTo(-size.width * 0.1, size.height)
      ..close();

    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x368874CB),
            Color(0x1E29204B),
            Color(0x0011132B),
          ],
        ).createShader(rect),
    );

    final edgePath = Path()
      ..moveTo(-size.width * 0.05, size.height * 0.62)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.36,
        size.width * 0.68,
        size.height * 0.72,
        size.width * 1.05,
        size.height * 0.34,
      );

    canvas.drawPath(
      edgePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = const LinearGradient(
          colors: [
            Colors.transparent,
            Color(0x66D7B982),
            Color(0x52DCCBFF),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Soft radially illuminated icon housing (`onDark` or `onLight` Mist).
class MkIlluminatedIcon extends StatelessWidget {
  const MkIlluminatedIcon({
    super.key,
    required this.icon,
    this.size = 42,
    this.iconSize = 19,
    this.onDark = false,
    this.accent = false,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final bool onDark;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final bg = onDark
        ? (accent
            ? MkColors.champagne.withValues(alpha: 0.18)
            : MkColors.softViolet.withValues(alpha: 0.24))
        : (accent ? MkColors.softGold : MkColors.softPlum);
    final fg = onDark
        ? (accent ? MkColors.champagne : MkColors.pearlLavender)
        : (accent ? MkColors.goldText : MkColors.royalViolet);
    final border = onDark
        ? MkColors.glassBorderDark
        : (accent ? MkColors.goldBorder : MkColors.pearlLavender);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: border),
        boxShadow: accent && onDark ? MkShadows.luminousViolet : null,
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Compact floating glass capsule for overlays, navigation aids, and tags.
class MkFloatingPill extends StatelessWidget {
  const MkFloatingPill({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.onDark = true,
    this.isChampagne = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool onDark;
  final bool isChampagne;

  @override
  Widget build(BuildContext context) {
    final fg = isChampagne
        ? MkColors.champagne
        : onDark
            ? MkColors.pureWhite
            : MkColors.royalViolet;

    return MkGlassSurface(
      variant:
          onDark ? MkGlassVariant.darkFrosted : MkGlassVariant.lightFrosted,
      borderRadius: MkRadii.pillAll,
      enableBlur: onDark,
      blurSigma: 8,
      padding: EdgeInsets.symmetric(
        horizontal: 11,
        vertical: onTap != null ? 8 : 5,
      ),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.5, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.caption.copyWith(
                color: fg,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
