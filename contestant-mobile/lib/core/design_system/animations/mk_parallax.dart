import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';

/// Layered parallax header wrapper driven by a [ScrollController].
class MkParallaxLayer extends StatelessWidget {
  const MkParallaxLayer({
    super.key,
    required this.scrollController,
    required this.child,
    this.speed = 0.32,
    this.maxOffset = 80,
  });

  final ScrollController scrollController;
  final Widget child;
  final double speed;
  final double maxOffset;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    return AnimatedBuilder(
      animation: scrollController,
      builder: (context, innerChild) {
        final offset = scrollController.hasClients
            ? (scrollController.offset * speed).clamp(-maxOffset, maxOffset)
            : 0.0;
        return Transform.translate(
          offset: Offset(0, -offset),
          child: innerChild,
        );
      },
      child: child,
    );
  }
}

/// Lightweight custom-painted floating gold dust particles for hero moments.
/// Wrapped in [RepaintBoundary] and disabled when reduced-motion is enabled.
class MkFloatingParticles extends StatefulWidget {
  const MkFloatingParticles({
    super.key,
    this.particleCount = 14,
    this.color = MkColors.champagneGold,
    this.active = true,
  });

  final int particleCount;
  final Color color;
  final bool active;

  @override
  State<MkFloatingParticles> createState() => _MkFloatingParticlesState();
}

class _MkFloatingParticlesState extends State<MkFloatingParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant MkFloatingParticles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.active || reduceMotion) {
      _controller.stop();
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
    if (!widget.active || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _ParticlesPainter(
                progress: _controller.value,
                count: widget.particleCount,
                color: widget.color,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  const _ParticlesPainter({
    required this.progress,
    required this.count,
    required this.color,
  });

  final double progress;
  final int count;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final seed = (i * 0.61803398875) % 1.0;
      final xFrac = ((seed * 1.7 + i * 0.13) % 1.0);
      final yCycle = (seed + progress * (0.45 + (i % 3) * 0.18)) % 1.0;
      final x = xFrac * size.width;
      final y = (1.0 - yCycle) * size.height;
      final radius = 1.2 + (i % 4) * 0.65;
      final alpha = (1.0 - (yCycle - 0.5).abs() * 2).clamp(0.08, 0.55);

      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
