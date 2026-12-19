import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_session.dart';
import '../../../../core/design_system/components/mk_floating_background.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

/// Pastel Couture Atelier launch experience with orbiting crest medallion,
/// aurora backdrop, live bootstrap, and non-blocking session routing.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.minimumDuration = const Duration(milliseconds: 900),
    this.logoAssetPath,
  });

  final Duration minimumDuration;
  final String? logoAssetPath;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _pulseController;
  late final AnimationController _entryController;
  late final AnimationController _progressController;
  late final AnimationController _exitController;

  static const List<String> _statusMessages = [
    'Verifying Miss Karnataka edition...',
    'Preparing your contestant atelier...',
    'Syncing stage academy & passes...',
    'Your stage is ready.',
  ];

  int _statusIndex = 0;
  bool _animationsStarted = false;

  @override
  void initState() {
    super.initState();

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: widget.minimumDuration,
    );

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _progressController.addListener(() {
      final p = _progressController.value;
      final nextIndex = (p * _statusMessages.length)
          .floor()
          .clamp(0, _statusMessages.length - 1);
      if (nextIndex != _statusIndex && mounted) {
        setState(() => _statusIndex = nextIndex);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _orbitController.stop();
      _pulseController.stop();
      _entryController.value = 1.0;
      _progressController.value = 1.0;
      _animationsStarted = true;
    } else if (!_animationsStarted) {
      _animationsStarted = true;
      _orbitController.repeat();
      _pulseController.repeat(reverse: true);
      _entryController.forward();
      _progressController.forward();
    }
  }

  Future<void> _initialize() async {
    final reduceMotion =
        mounted ? MediaQuery.disableAnimationsOf(context) : false;
    final minDelay = Future<void>.delayed(
      reduceMotion
          ? const Duration(milliseconds: 350)
          : widget.minimumDuration,
    );
    final restoreFuture = ref.read(authProvider.notifier).restoreSession();
    final homeLoadFuture = ref.read(homeViewModelProvider.notifier).load();
    final seenFuture = ref.read(secureStorageProvider).isOnboardingSeen();

    await Future.wait([minDelay, restoreFuture, homeLoadFuture]);
    final seenOnboarding = await seenFuture;
    if (!mounted) return;

    if (!reduceMotion) {
      HapticFeedback.lightImpact();
      await _exitController.forward();
      if (!mounted) return;
    }

    _orbitController.stop();
    _pulseController.stop();

    final currentPath = GoRouter.maybeOf(context)
        ?.routerDelegate
        .currentConfiguration
        .uri
        .path;
    if (currentPath != null && currentPath != RoutePaths.splash) {
      return;
    }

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
    _orbitController.dispose();
    _pulseController.dispose();
    _entryController.dispose();
    _progressController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeEdition =
        ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;
    final editionBadge = activeEdition != null
        ? '${activeEdition.editionLabel.toUpperCase()} · LUMINOUS ROYAL'
        : '2027 EDITION · LUMINOUS ROYAL';

    return Scaffold(
      backgroundColor: MkColors.canvas,
      body: AnimatedBuilder(
        animation: _exitController,
        builder: (context, child) {
          final exitCurve = CurvedAnimation(
            parent: _exitController,
            curve: Curves.easeInOutCubic,
          );
          final scale = 1.0 + (exitCurve.value * 0.06);
          final opacity = 1.0 - exitCurve.value;

          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          );
        },
        child: Stack(
          children: [
            _buildAurora(),
            _buildBackgroundHairlines(),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  _stagger(0, _buildCrestMedallion()),
                  const SizedBox(height: 34),
                  _stagger(1, _buildBrandTitle()),
                  const SizedBox(height: 12),
                  _stagger(2, _buildEditionPill(editionBadge)),
                  const Spacer(flex: 3),
                  _stagger(3, _buildProgressArea()),
                  SizedBox(height: 28 + MediaQuery.of(context).padding.bottom),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAurora() {
    return const MkFloatingBackground();
  }

  Widget _buildBackgroundHairlines() {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 340,
          height: 340,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: MkColors.softViolet.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCrestMedallion() {
    return SizedBox(
      width: 170,
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) {
              final v = _pulseController.value;
              return Container(
                width: 140 + (v * 28),
                height: 140 + (v * 28),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: MkColors.softViolet
                        .withValues(alpha: 0.22 - (v * 0.12)),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: MkColors.pearlLavender
                          .withValues(alpha: 0.35 + v * 0.15),
                      blurRadius: 34 + (v * 16),
                      spreadRadius: 4,
                    ),
                  ],
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _orbitController,
            builder: (_, __) {
              return Transform.rotate(
                angle: _orbitController.value * math.pi * 2,
                child: CustomPaint(
                  size: const Size(154, 154),
                  painter: _OrbitArcPainter(),
                ),
              );
            },
          ),
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                width: 122,
                height: 122,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MkColors.pureWhite.withValues(alpha: 0.72),
                  border: Border.all(
                    color: MkColors.pureWhite,
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: MkColors.softViolet.withValues(alpha: 0.18),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        MkColors.primaryInk,
                        Color(0xFF2A224E),
                        MkColors.royalViolet,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.primaryInk.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: widget.logoAssetPath != null
                      ? ClipOval(
                          child: Image.asset(
                            widget.logoAssetPath!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : CustomPaint(
                          painter: _PageantCrestPainter(),
                        ),
                ),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _orbitController,
            builder: (_, __) {
              final angle = _orbitController.value * math.pi * 2;
              const radius = 77.0;
              final dx = math.cos(angle) * radius;
              final dy = math.sin(angle) * radius;
              return Transform.translate(
                offset: Offset(dx, dy),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: MkColors.champagne,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.champagne.withValues(alpha: 0.8),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBrandTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(
            'MISS KARNATAKA',
            style: MkTypography.label.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: MkColors.softViolet,
              letterSpacing: 3.6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The Contestant Atelier',
            textAlign: TextAlign.center,
            style: MkTypography.serifDisplayFont(
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: MkColors.primaryInk,
              height: 1.12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditionPill(String editionBadge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: MkColors.pureWhite.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: MkColors.pureWhite, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: MkColors.softViolet.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: MkColors.champagne,
            size: 14,
          ),
          const SizedBox(width: 7),
          Text(
            editionBadge,
            style: MkTypography.label.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: MkColors.royalViolet,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressArea() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 44),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: Container(
              height: 5,
              width: double.infinity,
              color: MkColors.border.withValues(alpha: 0.75),
              child: AnimatedBuilder(
                animation: _progressController,
                builder: (_, __) {
                  final curved = CurvedAnimation(
                    parent: _progressController,
                    curve: Curves.easeInOutCubic,
                  );
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: curved.value.clamp(0.08, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(100),
                          gradient: const LinearGradient(
                            colors: [
                              MkColors.softViolet,
                              Color(0xFFA68BD9),
                              MkColors.champagne,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: MkColors.champagne.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            child: Text(
              _statusMessages[_statusIndex],
              key: ValueKey(_statusIndex),
              textAlign: TextAlign.center,
              style: MkTypography.body.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: MkColors.secondaryInk.withValues(alpha: 0.85),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'POWERED BY ORBITOX · BENGALURU',
            style: MkTypography.label.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: MkColors.secondaryInk.withValues(alpha: 0.45),
              letterSpacing: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stagger(int index, Widget child) {
    final delay = (index * 0.16).clamp(0.0, 0.65);
    final curved = CurvedAnimation(
      parent: _entryController,
      curve: Interval(delay, 1.0, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class _OrbitArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          MkColors.champagne.withValues(alpha: 0.0),
          MkColors.champagne.withValues(alpha: 0.9),
          MkColors.softViolet.withValues(alpha: 0.4),
          MkColors.champagne.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      math.pi * 1.35,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PageantCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final w = size.width;
    final h = size.height;

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          MkColors.pearlLavender.withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.45));
    canvas.drawCircle(center, w * 0.45, glowPaint);

    final petalPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          MkColors.pearlLavender,
          MkColors.champagne.withValues(alpha: 0.9),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.35));

    const petals = [-0.75, -0.38, 0.0, 0.38, 0.75];
    for (final angle in petals) {
      canvas.save();
      canvas.translate(center.dx, center.dy + h * 0.06);
      canvas.rotate(angle);
      final petalPath = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-w * 0.11, -h * 0.20, 0, -h * 0.34)
        ..quadraticBezierTo(w * 0.11, -h * 0.20, 0, 0)
        ..close();
      canvas.drawPath(petalPath, petalPaint);
      canvas.restore();
    }

    final jewelPaint = Paint()
      ..color = MkColors.champagne
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(center.dx, center.dy + h * 0.05),
      w * 0.055,
      jewelPaint,
    );

    final basePaint = Paint()
      ..color = MkColors.champagne.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final arcRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + h * 0.15),
      width: w * 0.52,
      height: h * 0.20,
    );
    canvas.drawArc(arcRect, math.pi * 0.12, math.pi * 0.76, false, basePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
