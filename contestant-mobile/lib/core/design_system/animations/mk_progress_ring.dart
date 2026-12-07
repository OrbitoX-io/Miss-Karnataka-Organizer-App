import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_typography.dart';

/// Animated champagne-gold radial progress ring for application completion tracking.
class MkProgressRing extends StatelessWidget {
  const MkProgressRing({
    super.key,
    required this.progress,
    this.size = 96,
    this.strokeWidth = 7,
    this.trackColor = MkColors.deepPlumBorder,
    this.progressColor = MkColors.champagneGold,
    this.centerLabel,
    this.centerCaption,
    this.onDark = true,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;
  final String? centerLabel;
  final String? centerCaption;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: clamped),
      duration: reduceMotion ? Duration.zero : MkMotion.slow,
      curve: MkMotion.easeEditorial,
      builder: (context, value, _) {
        final pct = (value * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  progress: value,
                  strokeWidth: strokeWidth,
                  trackColor: trackColor,
                  progressColor: progressColor,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerLabel ?? '$pct%',
                    style: MkTypography.displayFont(
                      fontSize: size * 0.25,
                      fontWeight: FontWeight.w700,
                      color: onDark ? MkColors.ivory : MkColors.ink,
                    ),
                  ),
                  if (centerCaption != null)
                    Text(
                      centerCaption!,
                      style: MkTypography.caption.copyWith(
                        fontSize: 10,
                        color: onDark
                            ? MkColors.inkOnDarkMuted
                            : MkColors.inkMuted,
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

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [
          MkColors.goldLight,
          progressColor,
          MkColors.royalGold,
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.progressColor != progressColor;
}
