import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================
//  PASTEL COUTURE TOKENS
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
  static const Color success = Color(0xFF2E7D64);
  static const Color successBg = Color(0xFFE4F4EE);
  static const Color coral = Color(0xFFF26B5E);

  static const BorderRadius pebble = BorderRadius.only(
    topLeft: Radius.circular(42),
    topRight: Radius.circular(14),
    bottomLeft: Radius.circular(14),
    bottomRight: Radius.circular(42),
  );

  static const BorderRadius pebbleAlt = BorderRadius.only(
    topLeft: Radius.circular(14),
    topRight: Radius.circular(42),
    bottomLeft: Radius.circular(42),
    bottomRight: Radius.circular(14),
  );

  static const BorderRadius card = BorderRadius.all(Radius.circular(24));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));

  static TextStyle serif({
    double size = 30,
    FontWeight weight = FontWeight.w700,
    Color color = ink,
    double height = 1.12,
  }) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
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

  static TextStyle eyebrow({Color color = softViolet}) => sans(
        size: 9.5,
        weight: FontWeight.w800,
        color: color,
        spacing: 2.0,
      );
}

// ============================================================
//  INTRO PAGE MODEL
// ============================================================
class IntroPageData {
  final String eyebrow;
  final String title;
  final String subtitle;
  final String badge;

  const IntroPageData({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.badge,
  });
}

// ============================================================
//  INTRO SCREEN
// ============================================================
class MissKarnatakaIntroScreen extends StatefulWidget {
  final VoidCallback? onFinish;
  final VoidCallback? onGuest;
  final VoidCallback? onSignIn;

  const MissKarnatakaIntroScreen({
    super.key,
    this.onFinish,
    this.onGuest,
    this.onSignIn,
  });

  @override
  State<MissKarnatakaIntroScreen> createState() =>
      _MissKarnatakaIntroScreenState();
}

class _MissKarnatakaIntroScreenState extends State<MissKarnatakaIntroScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _auroraController;
  late AnimationController _entryController;

  int _currentPage = 0;
  double _pageOffset = 0.0;

  final List<IntroPageData> _pages = const [
    IntroPageData(
      eyebrow: "MISS KARNATAKA 2027",
      title: "Enter the\nReigning World.",
      subtitle:
          "Step onto Karnataka's most prestigious stage. Where grace, presence, and ambition meet editorial elegance.",
      badge: "REGISTRATION OPEN · FREE ENTRY",
    ),
    IntroPageData(
      eyebrow: "YOUR PERSONAL ATELIER",
      title: "Curate Your\nPortfolio & KYC.",
      subtitle:
          "Upload 4 approved editorial frames, verify your identity vault, and track every review milestone in real time.",
      badge: "VERIFIED IN 4 STAGES",
    ),
    IntroPageData(
      eyebrow: "THE SEASON AWAITS",
      title: "Live Stage,\nAuditions & Court.",
      subtitle:
          "Watch masterclasses in-app, reserve your entry pass, and follow every official dispatch as the crown nears.",
      badge: "LIVE STAGE & PASSES",
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _pageController.addListener(_onScroll);

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
  }

  void _onScroll() {
    if (!_pageController.hasClients) return;
    setState(() {
      _pageOffset = _pageController.page ?? 0.0;
    });
  }

  @override
  void dispose() {
    _pageController.removeListener(_onScroll);
    _pageController.dispose();
    _auroraController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinish?.call();
    }
  }

  void _skipToEnd() {
    HapticFeedback.lightImpact();
    _pageController.animateToPage(
      _pages.length - 1,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: PCTokens.mistBg,
      body: Stack(
        children: [
          // 1. Living Parallax Aurora
          _buildAurora(),

          // 2. Main Content
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildTopBar(),

                // Carousel
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _pages.length,
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _currentPage = i);
                    },
                    itemBuilder: (context, index) {
                      final delta = (index - _pageOffset).clamp(-1.0, 1.0);
                      final scale = 1.0 - (delta.abs() * 0.06);
                      final translateY = delta.abs() * 18.0;

                      return Transform.translate(
                        offset: Offset(0, translateY),
                        child: Transform.scale(
                          scale: scale,
                          child: _buildPageCard(index, _pages[index]),
                        ),
                      );
                    },
                  ),
                ),

                // Pagination Dots + Bottom Glass Dock
                _buildBottomDock(isLast),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  AURORA BACKGROUND WITH PARALLAX
  // ============================================================
  Widget _buildAurora() {
    return AnimatedBuilder(
      animation: _auroraController,
      builder: (_, __) {
        final t = _auroraController.value;
        final p = _pageOffset;
        return Stack(
          children: [
            Container(color: PCTokens.mistBg),
            Positioned(
              top: -90 + (t * 32) - (p * 24),
              right: -70 - (t * 30) + (p * 28),
              child: _blob(PCTokens.pearlLavender, 0.58, 400),
            ),
            Positioned(
              top: 300 - (t * 26) + (p * 20),
              left: -130 + (t * 36) - (p * 30),
              child: _blob(PCTokens.champagne, 0.16, 420),
            ),
            Positioned(
              bottom: -40 + (t * 20),
              right: -90 + (p * 40),
              child: _blob(PCTokens.softViolet, 0.12, 360),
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

  // ============================================================
  //  TOP BAR
  // ============================================================
  Widget _buildTopBar() {
    return FadeTransition(
      opacity: _entryController,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Brand Eyebrow
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: PCTokens.ink,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: PCTokens.ink.withOpacity(0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: PCTokens.champagne,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "MISS KARNATAKA",
                      style: PCTokens.sans(
                        size: 10,
                        weight: FontWeight.w800,
                        color: PCTokens.ink,
                        spacing: 1.6,
                      ),
                    ),
                    Text(
                      "Contestant Atelier",
                      style: PCTokens.sans(
                        size: 10.5,
                        weight: FontWeight.w600,
                        color: PCTokens.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Skip Pill
            if (_currentPage < _pages.length - 1)
              _Pressable(
                onTap: _skipToEnd,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.82),
                    borderRadius: PCTokens.pill,
                    border: Border.all(color: Colors.white, width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: PCTokens.softViolet.withOpacity(0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    "Skip",
                    style: PCTokens.sans(
                      size: 12,
                      weight: FontWeight.w700,
                      color: PCTokens.royalViolet,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  //  CAROUSEL PAGE CARD
  // ============================================================
  Widget _buildPageCard(int index, IntroPageData data) {
    final isActive = index == _currentPage;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: ClipRRect(
        borderRadius: PCTokens.pebble,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.84),
              borderRadius: PCTokens.pebble,
              border: Border.all(color: Colors.white, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: PCTokens.softViolet.withOpacity(0.14),
                  blurRadius: 36,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              children: [
                // Top Visual Area (60%)
                Expanded(
                  flex: 6,
                  child: _buildVisualForPage(index),
                ),

                // Bottom Text Area (40%)
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: PCTokens.pearlLavender.withOpacity(0.35),
                                borderRadius: PCTokens.pill,
                              ),
                              child: Text(
                                data.badge,
                                style: PCTokens.sans(
                                  size: 8.5,
                                  weight: FontWeight.w800,
                                  color: PCTokens.royalViolet,
                                  spacing: 1.0,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              "0${index + 1} / 0${_pages.length}",
                              style: PCTokens.sans(
                                size: 11,
                                weight: FontWeight.w700,
                                color: PCTokens.champagne,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          data.eyebrow,
                          style: PCTokens.eyebrow(),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: PCTokens.serif(size: 32),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Text(
                            data.subtitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: PCTokens.sans(
                              size: 13.5,
                              color: PCTokens.secondaryInk,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  VISUALS PER PAGE
  // ============================================================
  Widget _buildVisualForPage(int index) {
    switch (index) {
      case 0:
        return _buildPage0Visual();
      case 1:
        return _buildPage1Visual();
      default:
        return _buildPage2Visual();
    }
  }

  // PAGE 0 — Edition Hero
  Widget _buildPage0Visual() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          'https://images.unsplash.com/photo-1519741497674-611481863552?q=80&w=1600&auto=format&fit=crop',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [PCTokens.ink, PCTokens.royalViolet],
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                PCTokens.ink.withOpacity(0.78),
              ],
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: PCTokens.champagne,
                      size: 12,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "2027 EDITION",
                      style: PCTokens.sans(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: Colors.white,
                        spacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          left: 20,
          right: 20,
          child: Row(
            children: [
              _glassBadge(Icons.verified_rounded, "Official Entry"),
              const SizedBox(width: 8),
              _glassBadge(Icons.videocam_rounded, "Live Auditions"),
            ],
          ),
        ),
      ],
    );
  }

  Widget _glassBadge(IconData icon, String label) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: PCTokens.champagne, size: 13),
              const SizedBox(width: 5),
              Text(
                label,
                style: PCTokens.sans(
                  size: 10,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // PAGE 1 — Atelier Bento Preview
  Widget _buildPage1Visual() {
    return Container(
      color: PCTokens.mistBg.withOpacity(0.5),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          // Top Row: Progress + KYC
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: PCTokens.ink,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: PCTokens.ink.withOpacity(0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "APPLICATION\nSTRENGTH",
                          style: PCTokens.sans(
                            size: 8.5,
                            weight: FontWeight.w800,
                            color: PCTokens.champagne,
                            spacing: 1.0,
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              "85%",
                              style: PCTokens.serif(
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(100),
                                child: LinearProgressIndicator(
                                  value: 0.85,
                                  minHeight: 6,
                                  backgroundColor:
                                      Colors.white.withOpacity(0.15),
                                  valueColor: const AlwaysStoppedAnimation(
                                    PCTokens.champagne,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: PCTokens.successBg,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: PCTokens.success.withOpacity(0.25),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          color: PCTokens.success,
                          size: 26,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "KYC\nVerified",
                          textAlign: TextAlign.center,
                          style: PCTokens.sans(
                            size: 11.5,
                            weight: FontWeight.w800,
                            color: PCTokens.success,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Bottom Row: 4 Portfolio Frames
          Expanded(
            child: Row(
              children: [
                _miniPhoto(
                  'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=500',
                ),
                const SizedBox(width: 8),
                _miniPhoto(
                  'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=500',
                ),
                const SizedBox(width: 8),
                _miniPhoto(
                  'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?q=80&w=500',
                ),
                const SizedBox(width: 8),
                _miniPhoto(
                  'https://images.unsplash.com/photo-1519741497674-611481863552?q=80&w=500',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPhoto(String url) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Container(color: PCTokens.pearlLavender),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: PCTokens.success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // PAGE 2 — Season / Live Stage
  Widget _buildPage2Visual() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          'https://images.unsplash.com/photo-1549488344-1f9b8d2bd1f3?q=80&w=1400&auto=format&fit=crop',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: PCTokens.ink),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PCTokens.ink.withOpacity(0.2),
                PCTokens.ink.withOpacity(0.85),
              ],
            ),
          ),
        ),
        Positioned(
          top: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: PCTokens.coral,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "LIVE STAGE",
                  style: PCTokens.sans(
                    size: 9,
                    weight: FontWeight.w800,
                    color: Colors.white,
                    spacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.32),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: PCTokens.champagne,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Reigning Court & Auditions",
                            style: PCTokens.sans(
                              size: 13,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            "Palace Grounds · 15 Mar · 9:30 AM",
                            style: PCTokens.sans(
                              size: 11,
                              weight: FontWeight.w500,
                              color: Colors.white.withOpacity(0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  //  BOTTOM DOCK + PAGINATION + CTA
  // ============================================================
  Widget _buildBottomDock(bool isLast) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            24,
            18,
            24,
            22 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.86),
            border: Border(
              top: BorderSide(
                color: Colors.white.withOpacity(0.9),
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: PCTokens.softViolet.withOpacity(0.10),
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated Pagination Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? PCTokens.softViolet : PCTokens.border,
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: PCTokens.softViolet.withOpacity(0.35),
                                blurRadius: 8,
                              ),
                            ]
                          : [],
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // Primary CTA
              _Pressable(
                onTap: _nextPage,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  height: 56,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isLast ? PCTokens.champagne : PCTokens.ink,
                    borderRadius: PCTokens.pill,
                    boxShadow: [
                      BoxShadow(
                        color: (isLast ? PCTokens.champagne : PCTokens.ink)
                            .withOpacity(0.34),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      isLast ? "Begin Your Journey" : "Continue",
                      style: PCTokens.sans(
                        size: 14.5,
                        weight: FontWeight.w800,
                        color: isLast ? PCTokens.ink : Colors.white,
                        spacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Secondary Entry Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Pressable(
                    onTap: widget.onSignIn,
                    child: Text(
                      "Sign In",
                      style: PCTokens.sans(
                        size: 13,
                        weight: FontWeight.w700,
                        color: PCTokens.royalViolet,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      "•",
                      style: PCTokens.sans(
                        size: 13,
                        color: PCTokens.secondaryInk.withOpacity(0.5),
                      ),
                    ),
                  ),
                  _Pressable(
                    onTap: widget.onGuest,
                    child: Text(
                      "Explore as Guest",
                      style: PCTokens.sans(
                        size: 13,
                        weight: FontWeight.w600,
                        color: PCTokens.secondaryInk,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  TACTILE PRESSABLE WRAPPER
// ============================================================
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Pressable({required this.child, this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 130),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
