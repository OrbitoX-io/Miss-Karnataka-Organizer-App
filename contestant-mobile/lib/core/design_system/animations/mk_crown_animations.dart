import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../tokens/mk_colors.dart';

/// Sweeps a soft champagne light gleam across gold borders, badges, or CTAs.
class GoldShimmer extends StatefulWidget {
  const GoldShimmer({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2200),
  });

  final Widget child;
  final Duration duration;

  @override
  State<GoldShimmer> createState() => _GoldShimmerState();
}

class _GoldShimmerState extends State<GoldShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(-1.5 + _controller.value * 3, -1),
                end: Alignment(-0.5 + _controller.value * 3, 1),
                colors: const [
                  Colors.transparent,
                  MkColors.champagneGlow,
                  Colors.transparent,
                ],
                stops: const [0.35, 0.5, 0.65],
              ).createShader(bounds);
            },
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Animated circular checkmark badge with spring-pop transition.
class DrawCheck extends StatelessWidget {
  const DrawCheck({
    super.key,
    required this.checked,
    this.size = 24,
  });

  final bool checked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? MkColors.success : Colors.transparent,
        border: Border.all(
          color: checked ? MkColors.success : MkColors.goldBorder,
          width: 1.5,
        ),
      ),
      child: AnimatedSwitcher(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
        transitionBuilder: (child, animation) {
          if (reduceMotion) return child;
          return ScaleTransition(
            scale: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutBack,
            ),
            child: child,
          );
        },
        child: checked
            ? Icon(
                Icons.check_rounded,
                key: const ValueKey<bool>(true),
                size: size * 0.65,
                color: Colors.white,
              )
            : const SizedBox.shrink(key: ValueKey<bool>(false)),
      ),
    );
  }
}

/// Declarative staggered fade + upward entrance powered by `flutter_animate`.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.delayStep = const Duration(milliseconds: 70),
  });

  final int index;
  final Widget child;
  final Duration delayStep;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final cappedIndex = index.clamp(0, 8);
    return Animate(
      effects: const [
        FadeEffect(
          duration: Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        ),
        MoveEffect(
          begin: Offset(0, 0.08),
          end: Offset.zero,
          duration: Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        ),
      ],
      delay: delayStep * cappedIndex,
      child: child,
    );
  }
}

/// Non-blocking golden sparkle burst overlay triggered upon application submission.
class GoldConfettiOverlay extends StatelessWidget {
  const GoldConfettiOverlay({
    super.key,
    required this.controller,
  });

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          if (controller.isDismissed) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            painter: _GoldSparklePainter(progress: controller.value),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _GoldSparklePainter extends CustomPainter {
  const _GoldSparklePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final colors = [
      MkColors.champagneGold,
      MkColors.champagneGlow,
      MkColors.royalGold,
      MkColors.goldLight,
    ];

    const count = 26;
    for (var i = 0; i < count; i++) {
      final seed = i * 1.37;
      final startX = ((math.sin(seed * 7) * 0.5 + 0.5) * size.width);
      final driftX = math.cos(seed * 3.1) * 48 * progress;
      final fallY =
          size.height * (0.1 + 0.55 * progress) + math.sin(seed * 5) * 30;
      final radius = 2.5 + (i % 4) * 1.4;
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity * 0.85)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(startX + driftX, fallY);
      canvas.rotate(progress * math.pi * 2 + seed);
      if (i.isEven) {
        canvas.drawCircle(Offset.zero, radius * 0.7, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: radius * 1.8,
            height: radius * 0.9,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_GoldSparklePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
