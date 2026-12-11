import 'dart:async';
import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';

/// Fluid staggered fade + luminous upward reveal respecting reduced-motion settings.
class MkStaggeredEntrance extends StatefulWidget {
  const MkStaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.baseDelay = const Duration(milliseconds: 45),
    this.duration = MkMotion.normal,
    this.slideOffset = 12,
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
  Timer? _delayTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: MkMotion.easeLuminous,
    );
    _offset = Tween<Offset>(
      begin: Offset(0, widget.slideOffset),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: MkMotion.easeLuminous,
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

    final cappedIndex = widget.index.clamp(0, 6);
    final delay = widget.baseDelay * cappedIndex;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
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

/// Spring-responsive tactile press feedback (`150ms`) for cards and controls.
class MkPressScale extends StatefulWidget {
  const MkPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.pressedScale = 0.975,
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
      onTapCancel:
          widget.enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedScale(
        scale: scale,
        duration: reduceMotion ? Duration.zero : MkMotion.micro,
        curve: _pressed ? Curves.easeOut : MkMotion.easeSpring,
        child: widget.child,
      ),
    );
  }
}

/// Hero entrance masked reveal (`heroEntrance`, fade + gentle scale + clip veil).
class MkMaskedReveal extends StatefulWidget {
  const MkMaskedReveal({
    super.key,
    required this.child,
    this.duration = MkMotion.heroEntrance,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration duration;
  final Duration delay;

  @override
  State<MkMaskedReveal> createState() => _MkMaskedRevealState();
}

class _MkMaskedRevealState extends State<MkMaskedReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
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
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    final curved = CurvedAnimation(
      parent: _controller,
      curve: MkMotion.easeLuminous,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.25, end: 1.0).animate(curved),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Slow sinusoidal ambient glow drift isolated in a RepaintBoundary for low GPU cost.
/// Automatically disables continuous looping under reduced motion.
class MkAmbientGlow extends StatefulWidget {
  const MkAmbientGlow({
    super.key,
    this.enabled = true,
    this.primaryColor = MkColors.violetAmbient,
    this.secondaryColor = MkColors.champagneAmbient,
  });

  final bool enabled;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  State<MkAmbientGlow> createState() => _MkAmbientGlowState();
}

class _MkAmbientGlowState extends State<MkAmbientGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MkMotion.ambientCycle,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.enabled && !reduce) {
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
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final x1 = -0.35 + (t * 0.7);
          final y1 = -0.55 + (t * 0.25);
          final x2 = 0.55 - (t * 0.45);
          final y2 = 0.25 - (t * 0.3);
          return Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(x1, y1),
                    radius: 0.95,
                    colors: [widget.primaryColor, Colors.transparent],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(x2, y2),
                    radius: 0.85,
                    colors: [widget.secondaryColor, Colors.transparent],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Animated circular completion checkmark with spring pop transition.
class MkAnimatedCheck extends StatelessWidget {
  const MkAnimatedCheck({
    super.key,
    required this.checked,
    this.activeColor = MkColors.success,
    this.inactiveColor = MkColors.borderStrong,
    this.size = 24,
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
      curve: MkMotion.easeSpring,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? activeColor : Colors.transparent,
        border: Border.all(
          color: checked ? activeColor : inactiveColor,
          width: 1.5,
        ),
      ),
      child: AnimatedSwitcher(
        duration: reduceMotion ? Duration.zero : MkMotion.selection,
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: MkMotion.easeSpring),
          child: child,
        ),
        child: checked
            ? Icon(
                Icons.check_rounded,
                key: const ValueKey('checked'),
                size: size * 0.65,
                color: MkColors.surface,
              )
            : const SizedBox.shrink(key: ValueKey('unchecked')),
      ),
    );
  }
}
