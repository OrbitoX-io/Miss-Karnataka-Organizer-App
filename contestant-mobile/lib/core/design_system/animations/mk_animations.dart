import 'package:flutter/material.dart';
import '../tokens/mk_motion.dart';

/// Staggered fade + subtle upward slide entry animation respecting reduced motion.
class MkStaggeredEntrance extends StatefulWidget {
  const MkStaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.baseDelay = const Duration(milliseconds: 45),
    this.duration = MkMotion.normal,
    this.slideOffset = 14,
  });

  final Widget child;
  final int index;
  final Duration baseDelay;
  final Duration duration;
  final double slideOffset;

  @override
  State<MkStaggeredEntrance> createState() => _MkStaggeredEntranceState();
}

class _MkStaggeredEntranceState extends State<MkStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: MkMotion.easeEditorial,
    );
    _offset = Tween<Offset>(
      begin: Offset(0, widget.slideOffset),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: MkMotion.easeEditorial,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }

    final cappedIndex = widget.index.clamp(0, 8);
    final delay = widget.baseDelay * cappedIndex;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) _controller.forward();
      });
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

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: _offset.value,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Tactile press scale feedback for buttons and interactive cards.
class MkPressScale extends StatefulWidget {
  const MkPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.pressedScale = 0.97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double pressedScale;

  @override
  State<MkPressScale> createState() => _MkPressScaleState();
}

class _MkPressScaleState extends State<MkPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = (!reduceMotion && _pressed && widget.enabled)
        ? widget.pressedScale
        : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedScale(
        scale: scale,
        duration: MkMotion.micro,
        curve: MkMotion.easeEditorial,
        child: widget.child,
      ),
    );
  }
}

/// Animated checklist check mark reveal with spring scale.
class MkAnimatedCheck extends StatelessWidget {
  const MkAnimatedCheck({
    super.key,
    required this.checked,
    required this.activeColor,
    required this.inactiveColor,
    this.size = 22,
  });

  final bool checked;
  final Color activeColor;
  final Color inactiveColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : MkMotion.fast,
      curve: MkMotion.easeEditorial,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? activeColor : Colors.transparent,
        border: Border.all(
          color: checked ? activeColor : inactiveColor,
          width: 1.8,
        ),
      ),
      child: AnimatedScale(
        scale: checked ? 1.0 : 0.0,
        duration: reduceMotion ? Duration.zero : MkMotion.fast,
        curve: MkMotion.easeSpring,
        child: Icon(
          Icons.check_rounded,
          size: size * 0.65,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Subtle animated gradient shimmer surface for spotlight banners.
class MkAnimatedGradientBackdrop extends StatefulWidget {
  const MkAnimatedGradientBackdrop({
    super.key,
    required this.child,
    required this.colors,
    this.borderRadius,
  });

  final Widget child;
  final List<Color> colors;
  final BorderRadius? borderRadius;

  @override
  State<MkAnimatedGradientBackdrop> createState() =>
      _MkAnimatedGradientBackdropState();
}

class _MkAnimatedGradientBackdropState extends State<MkAnimatedGradientBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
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
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.colors,
          ),
        ),
        child: widget.child,
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              gradient: LinearGradient(
                begin: Alignment(-1 + t * 0.4, -1),
                end: Alignment(1, 1 - t * 0.35),
                colors: widget.colors,
              ),
            ),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
