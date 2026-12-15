import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_spacing.dart';
import 'mk_layout.dart';

/// Soft pulsing placeholder skeleton matching the warm editorial palette.
class MkSkeletonBox extends StatefulWidget {
  const MkSkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius,
  });

  final double width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<MkSkeletonBox> createState() => _MkSkeletonBoxState();
}

class _MkSkeletonBoxState extends State<MkSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: MkMotion.shimmer);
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
    final radius = widget.borderRadius ?? MkRadii.xlAll;
    if (MediaQuery.disableAnimationsOf(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: MkColors.softPlum,
          borderRadius: radius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          MkColors.softSurface,
          MkColors.border,
          _controller.value,
        )!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: radius,
          ),
        );
      },
    );
  }
}

class MkDashboardSkeleton extends StatelessWidget {
  const MkDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const MkPageScroll(
      child: Column(
        children: [
          MkSkeletonBox(height: 196),
          SizedBox(height: MkSpacing.md),
          MkSkeletonBox(height: 120),
          SizedBox(height: MkSpacing.md),
          MkSkeletonBox(height: 100),
          SizedBox(height: MkSpacing.md),
          MkSkeletonBox(height: 92),
        ],
      ),
    );
  }
}
