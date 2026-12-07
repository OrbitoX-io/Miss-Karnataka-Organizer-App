import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_parallax.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_crown_emblem.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/storage/secure_storage_service.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const _slides = [
    (
      eyebrow: 'DISCOVER THE CROWN',
      title: 'Karnataka’s Premier Cultural Stage',
      body:
          'Explore active pageant editions, official audition calendars, past titleholders, and curated announcements directly from the organizers.',
      icon: Icons.auto_awesome_rounded,
    ),
    (
      eyebrow: 'SEAMLESS APPLICATION',
      title: 'Guided Portfolio & Encrypted Verification',
      body:
          'Check edition eligibility, save your registration draft anytime, upload 4 studio portfolio frames, and protect your government ID with AES-256 encryption.',
      icon: Icons.verified_user_outlined,
    ),
    (
      eyebrow: 'REAL-TIME JOURNEY',
      title: 'Track Every Milestone & Live Stage',
      body:
          'Follow review updates, download official INR payment receipts, receive push alerts, and tune into officially supported live broadcasts.',
      icon: Icons.timeline_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeAndNavigate(String path) async {
    await ref.read(secureStorageProvider).setOnboardingSeen();
    if (mounted) context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MkGradients.royalPlum),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: MkGradients.crownSpotlight),
              ),
            ),
            const Positioned.fill(
              child: MkFloatingParticles(particleCount: 12),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(MkSpacing.lg),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const MkCrownEmblem(size: 32),
                        const SizedBox(width: MkSpacing.xs),
                        Text(
                          'MISS KARNATAKA',
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.goldLight,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _completeAndNavigate(RoutePaths.home),
                          child: Text(
                            'Explore First',
                            style: MkTypography.label.copyWith(
                              color: MkColors.champagneGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _slides.length,
                        onPageChanged: (i) => setState(() => _pageIndex = i),
                        itemBuilder: (context, index) {
                          final slide = _slides[index];
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 112,
                                    height: 112,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: MkColors.deepPlumElevated
                                          .withValues(alpha: 0.7),
                                      border: Border.all(
                                        color: MkColors.champagneGold
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Icon(
                                      slide.icon,
                                      size: 46,
                                      color: MkColors.champagneGold,
                                    ),
                                  ),
                                  const SizedBox(height: MkSpacing.xl),
                                  Text(
                                    slide.eyebrow,
                                    style: MkTypography.eyebrow.copyWith(
                                      color: MkColors.champagneGold,
                                    ),
                                  ),
                                  const SizedBox(height: MkSpacing.sm),
                                  Text(
                                    slide.title,
                                    textAlign: TextAlign.center,
                                    style: MkTypography.pageTitle.copyWith(
                                      color: MkColors.ivory,
                                      fontSize: 32,
                                    ),
                                  ),
                                  const SizedBox(height: MkSpacing.md),
                                  Text(
                                    slide.body,
                                    textAlign: TextAlign.center,
                                    style: MkTypography.body.copyWith(
                                      color: MkColors.inkOnDarkMuted,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final active = i == _pageIndex;
                        return AnimatedContainer(
                          duration: MkMotion.fast,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active
                                ? MkColors.champagneGold
                                : MkColors.deepPlumBorder,
                            borderRadius: MkRadii.pillAll,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: MkSpacing.xl),
                    MkPrimaryButton(
                      label: 'Sign In or Register',
                      onDark: true,
                      icon: Icons.login_rounded,
                      onPressed: () => _completeAndNavigate(RoutePaths.auth),
                    ),
                    const SizedBox(height: MkSpacing.sm),
                    MkSecondaryButton(
                      label: 'Browse Public Editions',
                      onDark: true,
                      onPressed: () => _completeAndNavigate(RoutePaths.home),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
