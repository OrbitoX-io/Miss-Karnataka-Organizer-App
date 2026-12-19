import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Clean horizontal animated progress bar matching Pastel Couture styling.
class MkProgressBar extends StatelessWidget {
  const MkProgressBar({
    super.key,
    required this.value,
    this.height = 7,
    this.trackColor,
    this.enableGlow = false,
  });

  final double value;
  final double height;
  final Color? trackColor;
  final bool enableGlow;

  @override
  Widget build(BuildContext context) {
    final safeValue = value.clamp(0.0, 1.0).toDouble();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: MkRadii.pillAll,
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor ?? MkColors.pearlLavender.withValues(alpha: 0.45),
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: reduceMotion ? Duration.zero : MkMotion.slow,
          curve: MkMotion.easeEditorial,
          widthFactor: safeValue,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  MkColors.softViolet,
                  Color(0xFFA68BD9),
                  MkColors.champagne,
                ],
              ),
              borderRadius: MkRadii.pillAll,
              boxShadow: enableGlow && safeValue > 0
                  ? [
                      BoxShadow(
                        color: MkColors.champagne.withValues(alpha: 0.45),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Linear step progress indicator for multi-step registration & KYC flows.
class MkStepProgressBar extends StatelessWidget {
  const MkStepProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTitle,
  });

  final int currentStep;
  final int totalSteps;
  final String stepTitle;

  @override
  Widget build(BuildContext context) {
    final progress =
        totalSteps <= 0 ? 0.0 : (currentStep / totalSteps).clamp(0.0, 1.0);

    return Semantics(
      label: 'Step $currentStep of $totalSteps: $stepTitle',
      value: '${(progress * 100).round()}%',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: MkColors.pearlLavender.withValues(alpha: 0.45),
                  borderRadius: MkRadii.pillAll,
                ),
                child: Text(
                  'STEP $currentStep OF $totalSteps',
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.softViolet,
                    fontSize: 9.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stepTitle,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: MkColors.primaryInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: MkSpacing.xs),
          MkProgressBar(value: progress, height: 6.5),
        ],
      ),
    );
  }
}
