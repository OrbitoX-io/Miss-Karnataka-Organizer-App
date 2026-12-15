import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';

/// Animated Pastel Couture atmospheric background with softly drifting
/// Pearl Lavender, Champagne, and Soft Violet radial glows over Mist (`#F7F4FC`).
class MkFloatingBackground extends StatefulWidget {
  const MkFloatingBackground({
    super.key,
    this.child,
    this.animate = false,
  });

  final Widget? child;
  final bool animate;

  @override
  State<MkFloatingBackground> createState() => _MkFloatingBackgroundState();
}

class _MkFloatingBackgroundState extends State<MkFloatingBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant MkFloatingBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.animate && !reduceMotion) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      _controller.stop();
      _controller.value = 0.35;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: MkColors.canvas,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -80 + (t * 30),
                right: -60 - (t * 30),
                child: _BlobGlow(
                  color: MkColors.pearlLavender,
                  opacity: 0.50,
                  size: 360,
                ),
              ),
              Positioned(
                bottom: 80 - (t * 40),
                left: -120 + (t * 40),
                child: _BlobGlow(
                  color: MkColors.champagne,
                  opacity: 0.12,
                  size: 440,
                ),
              ),
              Positioned(
                top: 320 + (t * 20),
                left: 40,
                child: _BlobGlow(
                  color: MkColors.softViolet,
                  opacity: 0.08,
                  size: 280,
                ),
              ),
              if (child != null) child,
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _BlobGlow extends StatelessWidget {
  const _BlobGlow({
    required this.color,
    required this.opacity,
    required this.size,
  });

  final Color color;
  final double opacity;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}
