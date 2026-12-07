import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_spacing.dart';

/// Lightweight shimmer skeleton block for loading placeholders.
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
    final radius = widget.borderRadius ?? MkRadii.mdAll;
    if (MediaQuery.disableAnimationsOf(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: MkColors.border,
          borderRadius: radius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          MkColors.border,
          MkColors.softLavender,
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
    return ListView(
      padding: MkSpacing.screenPadding,
      children: const [
        MkSkeletonBox(height: 170),
        SizedBox(height: MkSpacing.md),
        MkSkeletonBox(height: 110),
        SizedBox(height: MkSpacing.md),
        MkSkeletonBox(height: 140),
        SizedBox(height: MkSpacing.md),
        MkSkeletonBox(height: 96),
      ],
    );
  }
}
