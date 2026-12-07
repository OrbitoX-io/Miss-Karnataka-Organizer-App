import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Linear step progress indicator for multi-step registration flows.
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
    final progress = totalSteps <= 0 ? 0.0 : (currentStep / totalSteps).clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: 'Step $currentStep of $totalSteps: $stepTitle',
      value: '${(progress * 100).round()}%',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'STEP $currentStep OF $totalSteps',
                style: MkTypography.eyebrow,
              ),
              const Spacer(),
              Text(
                stepTitle,
                style: MkTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: MkColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: MkSpacing.xs),
          ClipRRect(
            borderRadius: MkRadii.pillAll,
            child: Container(
              height: 6,
              color: MkColors.border,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: reduceMotion ? Duration.zero : MkMotion.normal,
                      curve: MkMotion.easeEditorial,
                      width: constraints.maxWidth * progress,
                      decoration: const BoxDecoration(
                        gradient: MkGradients.champagneGold,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
