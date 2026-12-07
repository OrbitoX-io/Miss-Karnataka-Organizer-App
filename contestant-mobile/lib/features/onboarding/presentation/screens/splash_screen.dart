import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_session.dart';
import '../../../../core/design_system/animations/mk_parallax.dart';
import '../../../../core/design_system/components/mk_crown_emblem.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 950));
    final restoreFuture = ref.read(authProvider.notifier).restoreSession();
    final homeLoadFuture = ref.read(homeViewModelProvider.notifier).load();
    final seenFuture = ref.read(secureStorageProvider).isOnboardingSeen();

    await Future.wait([minDelay, restoreFuture, homeLoadFuture]);
    final seenOnboarding = await seenFuture;
    if (!mounted) return;

    final auth = ref.read(authProvider);
    if (auth.status == AuthStatus.lockedBiometric) {
      context.go(RoutePaths.biometricLock);
      return;
    }
    if (auth.isAuthenticated || seenOnboarding) {
      context.go(RoutePaths.home);
      return;
    }
    context.go(RoutePaths.onboarding);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = reduceMotion
        ? const AlwaysStoppedAnimation<double>(1.0)
        : Tween<double>(begin: 0.88, end: 1.0).animate(
            CurvedAnimation(parent: _controller, curve: MkMotion.easeEditorial),
          );
    final opacity = reduceMotion
        ? const AlwaysStoppedAnimation<double>(1.0)
        : CurvedAnimation(parent: _controller, curve: MkMotion.easeEditorial);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MkGradients.midnightVelvet),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(gradient: MkGradients.crownSpotlight),
            ),
            const MkFloatingParticles(particleCount: 16),
            Center(
              child: FadeTransition(
                opacity: opacity,
                child: ScaleTransition(
                  scale: scale,
                  child: Padding(
                    padding: const EdgeInsets.all(MkSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: MkColors.deepPlumElevated
                                .withValues(alpha: 0.65),
                            border: Border.all(
                              color: MkColors.champagneGold
                                  .withValues(alpha: 0.55),
                              width: 1.5,
                            ),
                            boxShadow: MkShadows.goldGlow,
                          ),
                          child: const Center(
                            child: MkCrownEmblem(size: 52),
                          ),
                        ),
                        const SizedBox(height: MkSpacing.lg),
                        Text(
                          'OFFICIAL CONTESTANT COMPANION',
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.champagneGold,
                            letterSpacing: 2.4,
                          ),
                        ),
                        const SizedBox(height: MkSpacing.xs),
                        Text(
                          'Miss Karnataka',
                          textAlign: TextAlign.center,
                          style: MkTypography.heroDisplay.copyWith(
                            color: MkColors.ivory,
                            fontSize: 40,
                          ),
                        ),
                        const SizedBox(height: MkSpacing.xs),
                        Text(
                          'Heritage • Grace • Confidence',
                          style: MkTypography.body.copyWith(
                            color: MkColors.inkOnDarkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
