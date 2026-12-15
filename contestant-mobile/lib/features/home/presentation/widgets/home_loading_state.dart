import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_floating_background.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/errors/api_error.dart';

/// Bespoke Luminous Royal Home skeleton matching the atmospheric upper canopy,
/// Masthead, Edition Hero, translucent overlapping Status band, Quick Access
/// rail, and editorial Upcoming Events block.
class HomeLoadingState extends StatelessWidget {
  const HomeLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Stack(
        children: [
          const Positioned.fill(child: MkFloatingBackground()),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MkBreakpoints.maxContentWidth,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  MkSpacing.screenPadding.left,
                  topInset + 12,
                  MkSpacing.screenPadding.right,
                  32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 9,
                                width: 100,
                                decoration: BoxDecoration(
                                  color: MkColors.pearlLavender
                                      .withValues(alpha: 0.65),
                                  borderRadius: MkRadii.pillAll,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: 22,
                                width: 185,
                                decoration: BoxDecoration(
                                  color: MkColors.pearlLavender
                                      .withValues(alpha: 0.45),
                                  borderRadius: MkRadii.smAll,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color: MkColors.pureWhite,
                            shape: BoxShape.circle,
                            border: Border.all(color: MkColors.border),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color: MkColors.pureWhite,
                            shape: BoxShape.circle,
                            border: Border.all(color: MkColors.border),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 296,
                      decoration: BoxDecoration(
                        color: MkColors.pearlLavender.withValues(alpha: 0.45),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(44),
                          topRight: Radius.circular(18),
                          bottomLeft: Radius.circular(18),
                          bottomRight: Radius.circular(44),
                        ),
                        border: Border.all(color: MkColors.pureWhite),
                      ),
                    ),
                    const SizedBox(height: 14),
                    MkGlassSurface(
                      variant: MkGlassVariant.lightFrosted,
                      borderRadius: MkRadii.xlAll,
                      padding: const EdgeInsets.all(18),
                      shadows: MkShadows.floatingGlass,
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MkSkeletonBox(height: 12, width: 110),
                          SizedBox(height: 10),
                          MkSkeletonBox(height: 20, width: 200),
                          SizedBox(height: 10),
                          MkSkeletonBox(height: 38),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: MkSkeletonBox(
                              height: 54,
                              borderRadius: MkRadii.lgAll,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                    const MkSkeletonBox(height: 20, width: 160),
                    const SizedBox(height: 12),
                    MkSkeletonBox(
                      height: 78,
                      borderRadius: MkRadii.lgAll,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeErrorView extends StatelessWidget {
  const HomeErrorView({
    super.key,
    required this.title,
    required this.message,
    this.requestId,
    this.onRetry,
    this.isFatal = false,
    this.errorCode,
    this.onViewIssues,
    this.onSignIn,
  });

  final String title;
  final String message;
  final String? requestId;
  final VoidCallback? onRetry;
  final bool isFatal;
  final ApiErrorCode? errorCode;
  final VoidCallback? onViewIssues;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return MkErrorState(
      title: title,
      message: message,
      requestId: requestId,
      isFatal: isFatal,
      errorCode: errorCode,
      onRetry: isFatal ? null : onRetry,
      onViewIssues: onViewIssues,
      secondaryLabel: onSignIn != null ? 'Sign In' : null,
      onSecondaryAction: onSignIn,
    );
  }
}
