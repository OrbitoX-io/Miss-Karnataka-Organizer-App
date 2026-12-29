import 'dart:ui';
import 'package:flutter/material.dart';

/// Atmospheric Pastel Couture background matching the luminous soft-blue and
/// lavender aurora orbs from the app showcase (`#F6F8FD` -> `#F4F6FB` wash
/// with blurred ambient circles in `#C8D6FF` and `#F3D9FF`).
class MkFloatingBackground extends StatefulWidget {
  const MkFloatingBackground({
    super.key,
    this.child,
    this.animate = false,
    this.blobColors = defaultBlobColors,
  });

  static const List<Color> defaultBlobColors = [
    Color(0xFFC8D6FF),
    Color(0xFFF3D9FF),
  ];

  final Widget? child;
  final bool animate;
  final List<Color> blobColors;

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
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final primaryOrb = widget.blobColors.isNotEmpty
        ? widget.blobColors[0]
        : MkFloatingBackground.defaultBlobColors[0];
    final secondaryOrb = widget.blobColors.length > 1
        ? widget.blobColors[1]
        : MkFloatingBackground.defaultBlobColors[1];

    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFF6F8FD),
            primaryOrb.withValues(alpha: 0.45),
            secondaryOrb.withValues(alpha: 0.35),
            const Color(0xFFF4F6FB),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: -40 + (t * 20),
                      left: -60 + (t * 16),
                      child: RepaintBoundary(
                        child: _GlowCircle(
                          color: primaryOrb,
                          size: 280,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 120 - (t * 18),
                      right: -50 - (t * 16),
                      child: RepaintBoundary(
                        child: _GlowCircle(
                          color: secondaryOrb,
                          size: 240,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
    required this.color,
    required this.size,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}
