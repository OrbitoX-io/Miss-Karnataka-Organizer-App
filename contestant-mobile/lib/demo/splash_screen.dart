import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================
//  1. PASTEL COUTURE TOKENS
// ============================================================
class PCTokens {
  static const Color mistBg = Color(0xFFF7F4FC);
  static const Color ink = Color(0xFF1A1730);
  static const Color secondaryInk = Color(0xFF5E5776);
  static const Color softViolet = Color(0xFF8874CB);
  static const Color royalViolet = Color(0xFF51417F);
  static const Color pearlLavender = Color(0xFFDCCBFF);
  static const Color champagne = Color(0xFFD7B982);
  static const Color border = Color(0xFFE6DDF8);

  static TextStyle serif({
    double size = 30,
    FontWeight weight = FontWeight.w700,
    Color color = ink,
    double height = 1.12,
    double spacing = 0,
  }) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing,
      );

  static TextStyle sans({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = ink,
    double spacing = 0,
    double height = 1.4,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: spacing,
        height: height,
      );
}

// ============================================================
//  2. SPLASH SCREEN
// ============================================================
class MissKarnatakaSplashScreen extends StatefulWidget {
  final VoidCallback? onFinished;
  final Duration minimumDuration;
  final String? logoAssetPath;

  const MissKarnatakaSplashScreen({
    super.key,
    this.onFinished,
    this.minimumDuration = const Duration(milliseconds: 2800),
    this.logoAssetPath,
  });

  @override
  State<MissKarnatakaSplashScreen> createState() =>
      _MissKarnatakaSplashScreenState();
}

class _MissKarnatakaSplashScreenState extends State<MissKarnatakaSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _auroraController;
  late AnimationController _orbitController;
  late AnimationController _pulseController;
  late AnimationController _entryController;
  late AnimationController _progressController;
  late AnimationController _exitController;

  final List<String> _statusMessages = const [
    "Verifying Miss Karnataka 2027 edition...",
    "Preparing your contestant atelier...",
    "Syncing stage academy & passes...",
    "Your stage is ready.",
  ];

  int _statusIndex = 0;

  @override
  void initState() {
    super.initState();

    // Background aurora breathing
    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    // Rotating champagne orbit arc
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    // Medallion halo pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    // Staggered entrance
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();

    // Progress bar fill
    _progressController = AnimationController(
      vsync: this,
      duration: widget.minimumDuration,
    )..forward();

    // Exit scale/fade
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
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

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(widget.minimumDuration);
    if (!mounted) return;

    HapticFeedback.lightImpact();
    await _exitController.forward();
    if (!mounted) return;
    widget.onFinished?.call();
  }

  @override
  void dispose() {
    _auroraController.dispose();
    _orbitController.dispose();
    _pulseController.dispose();
    _entryController.dispose();
    _progressController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PCTokens.mistBg,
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
            // 1. Living Aurora Background
            _buildAurora(),

            // 2. Subtle decorative hairline rings
            _buildBackgroundHairlines(),

            // 3. Main Content
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Centerpiece Crest Medallion
                  _stagger(0, _buildCrestMedallion()),

                  const SizedBox(height: 34),

                  // Brand Title & Subtitle
                  _stagger(1, _buildBrandTitle()),
                  const SizedBox(height: 12),
                  _stagger(2, _buildEditionPill()),

                  const Spacer(flex: 3),

                  // Bottom Progress & Status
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

  // ============================================================
  //  AURORA BACKGROUND
  // ============================================================
  Widget _buildAurora() {
    return AnimatedBuilder(
      animation: _auroraController,
      builder: (_, __) {
        final t = _auroraController.value;
        return Stack(
          children: [
            Container(color: PCTokens.mistBg),
            Positioned(
              top: -110 + (t * 38),
              right: -80 - (t * 32),
              child: _blob(PCTokens.pearlLavender, 0.62, 420),
            ),
            Positioned(
              top: 280 - (t * 30),
              left: -140 + (t * 40),
              child: _blob(PCTokens.champagne, 0.16, 440),
            ),
            Positioned(
              bottom: -90 + (t * 28),
              right: -60 + (t * 20),
              child: _blob(PCTokens.softViolet, 0.14, 380),
            ),
          ],
        );
      },
    );
  }

  Widget _blob(Color color, double opacity, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(opacity), Colors.transparent],
          ),
        ),
      );

  Widget _buildBackgroundHairlines() {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 340,
          height: 340,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: PCTokens.softViolet.withOpacity(0.08),
              width: 1,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  CENTERPIECE CREST MEDALLION
  // ============================================================
  Widget _buildCrestMedallion() {
    return SizedBox(
      width: 170,
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulsing outer halo rings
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
                    color: PCTokens.softViolet.withOpacity(0.22 - (v * 0.12)),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          PCTokens.pearlLavender.withOpacity(0.35 + v * 0.15),
                      blurRadius: 34 + (v * 16),
                      spreadRadius: 4,
                    ),
                  ],
                ),
              );
            },
          ),

          // Rotating champagne orbit arc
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

          // Frosted glass outer ring
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                width: 122,
                height: 122,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.72),
                  border: Border.all(
                    color: Colors.white,
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: PCTokens.softViolet.withOpacity(0.18),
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
                        PCTokens.ink,
                        Color(0xFF2A224E),
                        PCTokens.royalViolet,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: PCTokens.ink.withOpacity(0.35),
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

          // Small orbiting champagne sparkle dot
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
                    color: PCTokens.champagne,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: PCTokens.champagne.withOpacity(0.8),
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

  // ============================================================
  //  BRAND TITLE & EDITION PILL
  // ============================================================
  Widget _buildBrandTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(
            "MISS KARNATAKA",
            style: PCTokens.sans(
              size: 11,
              weight: FontWeight.w800,
              color: PCTokens.softViolet,
              spacing: 3.6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "The Contestant Atelier",
            textAlign: TextAlign.center,
            style: PCTokens.serif(
              size: 38,
              weight: FontWeight.w700,
              color: PCTokens.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditionPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: PCTokens.softViolet.withOpacity(0.10),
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
            color: PCTokens.champagne,
            size: 14,
          ),
          const SizedBox(width: 7),
          Text(
            "2027 EDITION · LUMINOUS ROYAL",
            style: PCTokens.sans(
              size: 10,
              weight: FontWeight.w800,
              color: PCTokens.royalViolet,
              spacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  BOTTOM PROGRESS & STATUS
  // ============================================================
  Widget _buildProgressArea() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 44),
      child: Column(
        children: [
          // Animated Shimmer Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: Container(
              height: 5,
              width: double.infinity,
              color: PCTokens.border.withOpacity(0.75),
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
                      widthFactor: curved.value,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(100),
                          gradient: const LinearGradient(
                            colors: [
                              PCTokens.softViolet,
                              Color(0xFFA68BD9),
                              PCTokens.champagne,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: PCTokens.champagne.withOpacity(0.5),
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

          // Cycling Status Text
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            child: Text(
              _statusMessages[_statusIndex],
              key: ValueKey(_statusIndex),
              style: PCTokens.sans(
                size: 12.5,
                weight: FontWeight.w600,
                color: PCTokens.secondaryInk.withOpacity(0.85),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Footer micro-brand
          Text(
            "POWERED BY ORBITOX · BENGALURU",
            style: PCTokens.sans(
              size: 9,
              weight: FontWeight.w700,
              color: PCTokens.secondaryInk.withOpacity(0.45),
              spacing: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  STAGGERED ENTRY
  // ============================================================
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

// ============================================================
//  3. CUSTOM PAINTERS
// ============================================================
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
          PCTokens.champagne.withOpacity(0.0),
          PCTokens.champagne.withOpacity(0.9),
          PCTokens.softViolet.withOpacity(0.4),
          PCTokens.champagne.withOpacity(0.0),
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

/// Geometric Lotus + Crown Crest so the splash works without external assets
class _PageantCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final w = size.width;
    final h = size.height;

    // Subtle inner radial glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          PCTokens.pearlLavender.withOpacity(0.45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.45));
    canvas.drawCircle(center, w * 0.45, glowPaint);

    // Lotus petals (5 layered)
    final petalPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          PCTokens.pearlLavender,
          PCTokens.champagne.withOpacity(0.9),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.35));

    final petals = [-0.75, -0.38, 0.0, 0.38, 0.75];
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

    // Center jewel
    final jewelPaint = Paint()
      ..color = PCTokens.champagne
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(center.dx, center.dy + h * 0.05),
      w * 0.055,
      jewelPaint,
    );

    // Base arc wave
    final basePaint = Paint()
      ..color = PCTokens.champagne.withOpacity(0.85)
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
