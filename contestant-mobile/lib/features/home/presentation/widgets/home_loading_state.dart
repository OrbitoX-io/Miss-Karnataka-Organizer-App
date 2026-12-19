import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/errors/api_error.dart';
import '../../../../core/theme/mk_context.dart';
import '../../../../core/theme/mk_tokens.dart';
import '../../../../core/theme/mk_widgets.dart';

/// Bespoke Luminous Royal Home skeleton matching the atmospheric upper canopy,
/// Masthead, Edition Hero, translucent overlapping Status band, Quick Access
/// rail, and editorial Upcoming Events block.
class HomeLoadingState extends StatelessWidget {
  const HomeLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final topInset = MediaQuery.paddingOf(context).top;

    return MKAurora(
      animate: false,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Center(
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
                              width: 108,
                              decoration: BoxDecoration(
                                color: c.lavender.withValues(alpha: 0.65),
                                borderRadius: MKRadius.pillAll,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 22,
                              width: 185,
                              decoration: BoxDecoration(
                                color: c.lavender.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 38,
                        width: 38,
                        decoration: BoxDecoration(
                          color: c.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.white, width: 1.2),
                          boxShadow: MKShadow.soft,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 38,
                        width: 38,
                        decoration: BoxDecoration(
                          color: c.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.white, width: 1.2),
                          boxShadow: MKShadow.soft,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 270,
                    decoration: BoxDecoration(
                      color: c.lavender.withValues(alpha: 0.45),
                      borderRadius: MKRadius.pebbleLg,
                      border: Border.all(color: c.white, width: 1.5),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: MKGlassCard(
                      borderRadius: MKRadius.cardAll,
                      padding: const EdgeInsets.all(16),
                      child: const Row(
                        children: [
                          MkSkeletonBox(
                            height: 54,
                            width: 54,
                            borderRadius: BorderRadius.all(Radius.circular(27)),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MkSkeletonBox(height: 10, width: 100),
                                SizedBox(height: 8),
                                MkSkeletonBox(height: 18, width: 170),
                                SizedBox(height: 6),
                                MkSkeletonBox(height: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const MkSkeletonBox(height: 20, width: 140),
                  const SizedBox(height: 12),
                  MkSkeletonBox(
                    height: 140,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  const SizedBox(height: 12),
                  MkSkeletonBox(
                    height: 76,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ],
              ),
            ),
          ),
        ),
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
