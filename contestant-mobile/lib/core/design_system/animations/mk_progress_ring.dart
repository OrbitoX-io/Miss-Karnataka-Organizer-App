import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_typography.dart';

/// Restrained muted-gold radial progress ring aligned to the editorial reference.
class MkProgressRing extends StatelessWidget {
  const MkProgressRing({
    super.key,
    required this.progress,
    this.size = 92,
    this.strokeWidth = 7,
    this.trackColor,
    this.progressColor = MkColors.mutedGold,
    this.centerLabel,
    this.centerCaption,
    this.onDark = false,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? trackColor;
  final Color progressColor;
  final String? centerLabel;
  final String? centerCaption;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0).toDouble();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final resolvedTrack = trackColor ??
        (onDark ? MkColors.surface.withValues(alpha: 0.16) : MkColors.softPlum);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: clamped),
      duration: reduceMotion ? Duration.zero : MkMotion.ring,
      curve: MkMotion.easeEditorial,
      builder: (context, value, _) {
        final pct = (value * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.square(
                dimension: size,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  backgroundColor: resolvedTrack,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerLabel ?? '$pct%',
                    style: MkTypography.cardTitle.copyWith(
                      fontSize: size * 0.21,
                      fontWeight: FontWeight.w800,
                      color: onDark ? MkColors.inkOnDark : MkColors.primaryPlum,
                    ),
                  ),
                  if (centerCaption != null)
                    Text(
                      centerCaption!,
                      style: MkTypography.caption.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: onDark
                            ? MkColors.inkOnDarkMuted
                            : MkColors.secondaryInk,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
