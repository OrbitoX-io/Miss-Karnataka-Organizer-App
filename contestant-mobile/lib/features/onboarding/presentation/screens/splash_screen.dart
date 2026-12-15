import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_session.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_crown_emblem.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

/// Luminous Royal brand launch experience preserving all session bootstrap
/// and non-blocking navigation logic.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: MkMotion.heroEntrance,
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 900));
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
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: MkColors.midnightIndigo,
      body: MkAtmosphericBackdrop(
        animateAmbient: true,
        child: SafeArea(
          child: Center(
            child: MkContentWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MkSpacing.xl,
                  vertical: MkSpacing.lg,
                ),
                child: Column(
                  children: [
                    const Spacer(),
                    MkMaskedReveal(
                      duration: MkMotion.normal,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: MkShadows.luminousViolet,
                            ),
                            child: MkGlassSurface(
                              variant: MkGlassVariant.darkFrosted,
                              enableBlur: true,
                              blurSigma: 12,
                              borderRadius: BorderRadius.circular(56),
                              padding: EdgeInsets.zero,
                              child: Center(
                                child: Container(
                                  width: 82,
                                  height: 82,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: MkColors.champagne
                                          .withValues(alpha: 0.55),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Center(
                                    child: MkCrownEmblem(
                                      size: 42,
                                      color: MkColors.champagne,
                                      accentColor: MkColors.pearlLavender,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),
                          Text(
                            'OFFICIAL CONTESTANT COMPANION',
                            textAlign: TextAlign.center,
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagne,
                              fontSize: 10,
                              letterSpacing: 2.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Miss Karnataka',
                            textAlign: TextAlign.center,
                            style: MkTypography.serifDisplayFont(
                              color: MkColors.pureWhite,
                              fontSize: 40,
                              height: 1.05,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const MkFloatingPill(
                            label: 'HERITAGE · GRACE · CONFIDENCE',
                            onDark: true,
                            isChampagne: false,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 132,
                      height: 3,
                      child: ClipRRect(
                        borderRadius: MkRadii.pillAll,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(
                              color: MkColors.pearlLavender
                                  .withValues(alpha: 0.16),
                            ),
                            AnimatedBuilder(
                              animation: _progressController,
                              builder: (context, _) {
                                final factor = reduceMotion
                                    ? 1.0
                                    : CurvedAnimation(
                                        parent: _progressController,
                                        curve: MkMotion.easeLuminous,
                                      ).value;
                                return FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: factor.clamp(0.15, 1.0),
                                  child: const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          MkColors.softViolet,
                                          MkColors.champagne,
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: MkSpacing.md),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
