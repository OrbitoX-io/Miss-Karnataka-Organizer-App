import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================================
// BRAND TOKENS — Luminous Royal + Pearl Edition
// ============================================================================
class MKColors {
  static const Color midnight = Color(0xFF11132B);
  static const Color plum = Color(0xFF29204B);
  static const Color royalViolet = Color(0xFF51417F);
  static const Color softViolet = Color(0xFF8874CB);
  static const Color lavenderGlow = Color(0xFFA58BE2);
  static const Color pearl = Color(0xFFDCCBFF);
  static const Color mist = Color(0xFFF4EEFF);
  static const Color canvas = Color(0xFFF9F6FE);
  static const Color blush = Color(0xFFFCEFE9);
  static const Color champagne = Color(0xFFD7B982);
  static const Color ink = Color(0xFF1A1730);
  static const Color inkSecondary = Color(0xFF5E5776);
  static const Color success = Color(0xFF2E7D64);
  static const Color successBg = Color(0xFFE4F4EE);
  static const Color coral = Color(0xFFF26B5E);
}

// ============================================================================
// APPLICATION STATES (All 9 Production States)
// ============================================================================
enum ApplicationStage {
  guest,
  noApplication,
  draft,
  manualReview,
  readyToSubmit,
  paymentRequired,
  submitted,
  reuploadRequested,
  withdrawn,
}

extension ApplicationStageX on ApplicationStage {
  String get badge => switch (this) {
        ApplicationStage.guest => 'APPLICANTS',
        ApplicationStage.noApplication => 'GET STARTED',
        ApplicationStage.draft => 'DRAFT · STEP 3 OF 5',
        ApplicationStage.manualReview => 'MANUAL REVIEW',
        ApplicationStage.readyToSubmit => 'READY TO SUBMIT',
        ApplicationStage.paymentRequired => 'PAYMENT DUE',
        ApplicationStage.submitted => 'SUBMITTED',
        ApplicationStage.reuploadRequested => 'ACTION NEEDED',
        ApplicationStage.withdrawn => 'WITHDRAWN',
      };

  String get headline => switch (this) {
        ApplicationStage.guest => 'Begin your\ncontestant entry',
        ApplicationStage.noApplication => 'Check eligibility\nin 2 minutes',
        ApplicationStage.draft => 'Next: Portfolio\nEditorial Shoot',
        ApplicationStage.manualReview => 'Eligibility\nverification pending',
        ApplicationStage.readyToSubmit => 'Ready to lock\n& submit',
        ApplicationStage.paymentRequired => 'Complete your\nregistration fee',
        ApplicationStage.submitted => 'Application\nunder review',
        ApplicationStage.reuploadRequested => 'Media update\nrequested',
        ApplicationStage.withdrawn => 'Application\nwithdrawn',
      };

  String get subtext => switch (this) {
        ApplicationStage.guest =>
          'Sign in to track your Miss Karnataka 2027 journey.',
        ApplicationStage.noApplication =>
          'Verify your age, domicile and category first.',
        ApplicationStage.draft =>
          'Add 4 editorial portraits to complete 80% of your portfolio.',
        ApplicationStage.manualReview =>
          'Organizer is reviewing your domicile proof.',
        ApplicationStage.readyToSubmit =>
          'All 5 sections complete. Free entry (₹0 waived).',
        ApplicationStage.paymentRequired =>
          'Registration fee ₹1,500 pending to unlock submission.',
        ApplicationStage.submitted =>
          '5/5 completed · MK27-A98C2D · Review in progress.',
        ApplicationStage.reuploadRequested =>
          'Organizer asked for a clearer full-length photo.',
        ApplicationStage.withdrawn =>
          'Your withdrawal request has been recorded.',
      };

  String get cta => switch (this) {
        ApplicationStage.guest => 'Sign In / Register',
        ApplicationStage.noApplication => 'Check Eligibility & Begin',
        ApplicationStage.draft => 'Continue Application',
        ApplicationStage.manualReview => 'View Review Status',
        ApplicationStage.readyToSubmit => 'Review & Submit',
        ApplicationStage.paymentRequired => 'Pay Registration Fee',
        ApplicationStage.submitted => 'Track Journey',
        ApplicationStage.reuploadRequested => 'Update Media Now',
        ApplicationStage.withdrawn => 'View Timeline',
      };

  double get progress => switch (this) {
        ApplicationStage.guest || ApplicationStage.noApplication => 0.0,
        ApplicationStage.draft => 0.6,
        ApplicationStage.manualReview => 0.4,
        ApplicationStage.readyToSubmit ||
        ApplicationStage.paymentRequired =>
          0.85,
        ApplicationStage.submitted ||
        ApplicationStage.reuploadRequested ||
        ApplicationStage.withdrawn =>
          1.0,
      };

  String get progressLabel => switch (this) {
        ApplicationStage.guest || ApplicationStage.noApplication => '0/5',
        ApplicationStage.draft => '3/5',
        ApplicationStage.manualReview => '2/5',
        ApplicationStage.readyToSubmit ||
        ApplicationStage.paymentRequired =>
          '5/5',
        ApplicationStage.submitted ||
        ApplicationStage.reuploadRequested ||
        ApplicationStage.withdrawn =>
          '5/5',
      };
}

// ============================================================================
// MAIN HOME SCREEN
// ============================================================================
class MissKarnatakaPearlHomeScreen extends StatefulWidget {
  const MissKarnatakaPearlHomeScreen({super.key});

  @override
  State<MissKarnatakaPearlHomeScreen> createState() =>
      _MissKarnatakaPearlHomeScreenState();
}

class _MissKarnatakaPearlHomeScreenState
    extends State<MissKarnatakaPearlHomeScreen> with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _introController;

  double _scrollOffset = 0.0;
  int _selectedFilter = 0;
  int _navIndex = 0;

  // Interactive state preview (in production, driven by Riverpod/Bloc)
  ApplicationStage _currentStage = ApplicationStage.draft;

  final List<String> _filters = const [
    'Overview',
    'Journey',
    'Portfolio',
    'Live Stage',
  ];

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _introController.dispose();
    super.dispose();
  }

  void _cycleStage() {
    setState(() {
      final values = ApplicationStage.values;
      _currentStage = values[(_currentStage.index + 1) % values.length];
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 360;
    final maxContentWidth = 600.0;
    final horizontalPad = isCompact ? 16.0 : 20.0;

    return Scaffold(
      backgroundColor: MKColors.mist,
      extendBody: true,
      body: Stack(
        children: [
          // 1. Luminous Pearl-Aurora Mesh Background
          _buildPearlMeshBackground(),

          // 2. Main Scroll Content
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  // Top Floating Masthead
                  SliverToBoxAdapter(
                    child: _buildFloatingMasthead(horizontalPad),
                  ),

                  // Editorial Oversized Greeting & Date Spine (Image 5 + Image 1)
                  SliverToBoxAdapter(
                    child: _buildEditorialGreeting(horizontalPad),
                  ),

                  // Spatial Overlapping Collage Hero (Act I + Act II)
                  SliverToBoxAdapter(
                    child: _buildOverlappingCollageHero(horizontalPad),
                  ),

                  // Floating Capsule Filter Row (Image 3)
                  SliverToBoxAdapter(
                    child: _buildFilterCapsules(horizontalPad),
                  ),

                  // Beauty-Tech Asymmetric Bento Grid (Image 3)
                  SliverToBoxAdapter(
                    child: _buildBentoGrid(horizontalPad),
                  ),

                  // Live Broadcast & Season Collage Feed (Act III)
                  SliverToBoxAdapter(
                    child: _buildSeasonSection(horizontalPad),
                  ),

                  // Reigning Court Horizontal Chrome/Portrait Strip
                  SliverToBoxAdapter(
                    child: _buildReigningCourt(horizontalPad),
                  ),

                  // Footer Credit
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: Center(
                        child: Text(
                          'POWERED BY HTCL TECHNOLOGIES',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6,
                            color:
                                MKColors.inkSecondary.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom breathing room for floating nav dock
                  const SliverToBoxAdapter(child: SizedBox(height: 130)),
                ],
              ),
            ),
          ),

          // 3. Floating Frosted Bottom Dock (Image 3 & 4 inspired)
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _buildFloatingBottomDock(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // 1. PEARL MESH BACKGROUND (Soft Lavender + Warm Blush + Glowing Orbs)
  // ==========================================================================
  Widget _buildPearlMeshBackground() {
    final parallaxY = _scrollOffset * 0.12;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF3ECFF),
            Color(0xFFF9F5FF),
            Color(0xFFFDF3EE),
            Color(0xFFF5EEFF),
          ],
          stops: [0.0, 0.35, 0.72, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Top-right glowing lavender orb
          Positioned(
            top: -80 - parallaxY * 0.4,
            right: -90,
            child: _GlowOrb(
              size: 360,
              color: MKColors.lavenderGlow.withOpacity(0.45),
            ),
          ),
          // Mid-left warm champagne/peach orb (Image 5 warmth)
          Positioned(
            top: 280 - parallaxY * 0.2,
            left: -120,
            child: _GlowOrb(
              size: 340,
              color: const Color(0xFFF4C7B8).withOpacity(0.42),
            ),
          ),
          // Bottom-right pearl violet orb
          Positioned(
            bottom: 40 + parallaxY * 0.3,
            right: -100,
            child: _GlowOrb(
              size: 420,
              color: MKColors.softViolet.withOpacity(0.25),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // 2. FLOATING TOP MASTHEAD (Image 1 & 3)
  // ==========================================================================
  Widget _buildFloatingMasthead(double pad) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, 12, pad, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Brand Crest + Edition Pill
            GestureDetector(
              onTap: _cycleStage,
              child: _PearlGlassPill(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [MKColors.royalViolet, MKColors.lavenderGlow],
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'MISS KARNATAKA',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: MKColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Right: Live Timer Pill + Notification Orb + Avatar Orb
            Row(
              children: [
                _PearlGlassPill(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: MKColors.royalViolet,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '52d left',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: MKColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _PearlCircleButton(
                  icon: Icons.notifications_none_rounded,
                  hasBadge: true,
                  onTap: () {},
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [MKColors.champagne, MKColors.softViolet],
                      ),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: MKColors.softViolet.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'A',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // 3. EDITORIAL OVERSIZED GREETING + GIANT DATE NUMERAL (Image 5 + Image 1)
  // ==========================================================================
  Widget _buildEditorialGreeting(double pad) {
    final fadeOpacity = (1.0 - (_scrollOffset / 260)).clamp(0.0, 1.0);

    return Opacity(
      opacity: fadeOpacity,
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, 14, pad, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Left: Oversized soft-gradient serif greeting
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Namaskara,',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: MKColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF3B286B),
                        Color(0xFF9B82DE),
                        Color(0xFFD9C7FF),
                      ],
                    ).createShader(bounds),
                    child: Text(
                      'Ananya',
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 46,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                        letterSpacing: -0.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Right: Giant Editorial Date Spine (Image 1 "Oct 22")
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'EDITION 2027',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: MKColors.royalViolet.withOpacity(0.8),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '15',
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 42,
                        fontWeight: FontWeight.w600,
                        height: 0.95,
                        color: MKColors.ink,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'MAR',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: MKColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Closes 11:59 PM',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    color: MKColors.inkSecondary.withOpacity(0.75),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // 4. SPATIAL OVERLAPPING COLLAGE HERO (Image 3 + Image 5)
  // ==========================================================================
  Widget _buildOverlappingCollageHero(double pad) {
    // Parallax & un-rotation based on scroll
    final scrollFactor = (_scrollOffset / 220).clamp(0.0, 1.0);
    final heroScale = (1.0 - scrollFactor * 0.05).clamp(0.95, 1.0);
    final heroTranslateY = _scrollOffset * 0.14;

    // Sticky card starts slightly tilted (-4.5°) and straightens as user scrolls
    final cardAngle = math.sin((1.0 - scrollFactor) * -0.075);
    final stickyCardLift = -28.0 - (_scrollOffset * 0.04).clamp(0, 18);

    return AnimatedBuilder(
      animation: _introController,
      builder: (context, child) {
        final curve = CurvedAnimation(
          parent: _introController,
          curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: curve,
          child: Transform.translate(
            offset: Offset(0, (1 - curve.value) * 28),
            child: child,
          ),
        );
      },
      child: SizedBox(
        height: 415,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // LAYER 1: Full-width Campaign Cover Card
            Positioned(
              top: 0,
              left: pad,
              right: pad,
              height: 340,
              child: Transform.translate(
                offset: Offset(0, -heroTranslateY * 0.15),
                child: Transform.scale(
                  scale: heroScale,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(34),
                      boxShadow: [
                        BoxShadow(
                          color: MKColors.royalViolet.withOpacity(0.24),
                          blurRadius: 34,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Campaign visual (Unsplash + fallback gradient)
                          Image.network(
                            'https://images.unsplash.com/photo-1583939003579-730e3918a45a?q=80&w=1200&auto=format&fit=crop',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    MKColors.royalViolet,
                                    MKColors.plum,
                                    Color(0xFFB58E7D),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Soft silk scrim
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withOpacity(0.05),
                                  Colors.transparent,
                                  MKColors.midnight.withOpacity(0.82),
                                ],
                                stops: const [0.0, 0.45, 1.0],
                              ),
                            ),
                          ),

                          // Top-right Edition Switch Pill (only if 2+ editions)
                          Positioned(
                            top: 16,
                            right: 16,
                            child: _PearlGlassPill(
                              backgroundColor: Colors.white.withOpacity(0.18),
                              borderColor: Colors.white.withOpacity(0.35),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '2027 Edition',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Bottom overlaid title content
                          Positioned(
                            left: 22,
                            right: 22,
                            bottom:
                                66, // Leave space for overlapping journey card
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MKColors.champagne.withOpacity(0.25),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color:
                                          MKColors.champagne.withOpacity(0.6),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    'REGISTRATION OPEN',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.4,
                                      color: const Color(0xFFFDE6BA),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Miss Karnataka 2027',
                                  style: GoogleFonts.cormorantGaramond(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w600,
                                    height: 1.05,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Official State Pageant · Free Entry',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: Colors.white.withOpacity(0.82),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // LAYER 2: Overlapping Sticky-Glass Journey Card (Image 5 Collage)
            Positioned(
              left: pad + 4,
              right: pad + 4,
              bottom: 0,
              child: Transform.translate(
                offset: Offset(0, stickyCardLift),
                child: Transform.rotate(
                  angle: cardAngle,
                  alignment: Alignment.center,
                  child: _SculptedMilkGlassCard(
                    borderRadius: 26,
                    padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            // Left: Status & Headline
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              MKColors.pearl.withOpacity(0.55),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _currentStage.badge,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.0,
                                            color: MKColors.royalViolet,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      GestureDetector(
                                        onTap: _cycleStage,
                                        child: Text(
                                          'Switch state ↻',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                            color: MKColors.softViolet,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _currentStage.headline,
                                    style: GoogleFonts.cormorantGaramond(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      height: 1.08,
                                      color: MKColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _currentStage.subtext,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      height: 1.35,
                                      color: MKColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),

                            // Right: Animated Progress Ring (Image 3 Beauty-Tech Ring)
                            _AnimatedProgressRing(
                              progress: _currentStage.progress,
                              label: _currentStage.progressLabel,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Single Primary CTA + Micro link
                        Row(
                          children: [
                            Expanded(
                              child: _TactilePrimaryButton(
                                label: _currentStage.cta,
                                onTap: _cycleStage,
                              ),
                            ),
                          ],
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

  // ==========================================================================
  // 5. FLOATING CAPSULE FILTER ROW (Image 3 "Summary / Progress / History")
  // ==========================================================================
  Widget _buildFilterCapsules(double pad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 6, pad, 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: List.generate(_filters.length, (index) {
            final isSelected = _selectedFilter == index;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => setState(() => _selectedFilter = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? MKColors.ink
                        : Colors.white.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected
                          ? MKColors.ink
                          : Colors.white.withOpacity(0.9),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? MKColors.ink.withOpacity(0.22)
                            : MKColors.softViolet.withOpacity(0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Text(
                    _filters[index],
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : MKColors.inkSecondary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ==========================================================================
  // 6. BEAUTY-TECH ASYMMETRIC BENTO GRID (Image 3)
  // ==========================================================================
  Widget _buildBentoGrid(double pad) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: Column(
        children: [
          // Row 1: Portrait Scan Card (Left) + Two Stacked Metric Tiles (Right)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Editorial Portfolio Scan Card
              Expanded(
                flex: 11,
                child: _TactileCard(
                  onTap: () {},
                  borderRadius: 26,
                  padding: EdgeInsets.zero,
                  child: SizedBox(
                    height: 196,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: Image.network(
                            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=800&auto=format&fit=crop',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: MKColors.pearl,
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                MKColors.midnight.withOpacity(0.78),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Portfolio Scan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '4 of 6 editorial shots uploaded',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10.5,
                                  color: Colors.white.withOpacity(0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Right: 2 Stacked Bento Tiles (Profile AI + ID Vault)
              Expanded(
                flex: 9,
                child: Column(
                  children: [
                    // Top tile: Stage Presence / Readiness
                    _TactileCard(
                      onTap: () {},
                      borderRadius: 24,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: MKColors.pearl.withOpacity(0.6),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 14,
                                  color: MKColors.royalViolet,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Stage Readiness',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: MKColors.ink,
                                      ),
                                    ),
                                    Text(
                                      'AI profile score',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9.5,
                                        color: MKColors.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _MiniMetricPill(
                                  value: '84%',
                                  label: 'Strength',
                                  accent: MKColors.royalViolet,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _MiniMetricPill(
                                  value: '4/6',
                                  label: 'Photos',
                                  accent: MKColors.success,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Bottom tile: ID Vault verified
                    _TactileCard(
                      onTap: () {},
                      borderRadius: 24,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: MKColors.successBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.verified_user_rounded,
                              size: 19,
                              color: MKColors.success,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ID Vault',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: MKColors.ink,
                                  ),
                                ),
                                Text(
                                  'KYC verified',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    color: MKColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: MKColors.inkSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Wide "Today's Stage Routine / Live Stage" Card (Image 3 bottom wide card)
          _TactileCard(
            onTap: () {},
            borderRadius: 26,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Soft flowing silk gradient preview
                Container(
                  width: 92,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFE8D9FF),
                        Color(0xFFF8E5DF),
                        Color(0xFFCBB8FA),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 32,
                      color: MKColors.royalViolet,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Stage & Auditions',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MKColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Orientation walkthrough · Today 10:00 AM',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: MKColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: MKColors.mist,
                    shape: BoxShape.circle,
                    border: Border.all(color: MKColors.pearl),
                  ),
                  child: const Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: MKColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // 7. LIVE BROADCAST & UPCOMING EVENTS FEED
  // ==========================================================================
  Widget _buildSeasonSection(double pad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 28, pad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'THE SEASON · CALENDAR',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                  color: MKColors.royalViolet,
                ),
              ),
              Text(
                'View All →',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: MKColors.softViolet,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Live Broadcast Card (Conditional module)
          _TactileCard(
            onTap: () {},
            borderRadius: 26,
            padding: EdgeInsets.zero,
            child: Container(
              height: 170,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF231942),
                    Color(0xFF4A357E),
                    Color(0xFF876FC4),
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // Ambient glow orb inside card
                  Positioned(
                    right: -30,
                    top: -30,
                    child: _GlowOrb(
                      size: 180,
                      color: MKColors.champagne.withOpacity(0.28),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: MKColors.coral,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'LIVE NOW',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Stage Broadcast',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                color: Colors.white.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Orientation &\nAudition Briefing',
                                    style: GoogleFonts.cormorantGaramond(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                      height: 1.05,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Watch Live Stage · Miss Karnataka 2027',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: MKColors.champagne,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Upcoming Event Row (Image 5 overlapping date tile style)
          _TactileCard(
            onTap: () {},
            borderRadius: 24,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 58,
                  decoration: BoxDecoration(
                    color: MKColors.mist,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MKColors.pearl),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'MAR',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: MKColors.royalViolet,
                        ),
                      ),
                      Text(
                        '15',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          color: MKColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AUDITION · BENGALURU',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: MKColors.softViolet,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'State Audition Round 1',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MKColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '9:30 AM · Palace Grounds, Bengaluru',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: MKColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: MKColors.inkSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // 8. REIGNING COURT / TITLEHOLDERS HORIZONTAL STRIP
  // ==========================================================================
  Widget _buildReigningCourt(double pad) {
    final winners = [
      ('01', 'Ananya Rao', 'Miss Karnataka 2026'),
      ('02', 'Kavya Shetty', '1st Runner Up'),
      ('03', 'Meghana Kulkarni', '2nd Runner Up'),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 28, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(right: pad),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'THE REIGNING COURT',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: MKColors.royalViolet,
                  ),
                ),
                Text(
                  'Meet Titleholders →',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: MKColors.softViolet,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 176,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(right: pad),
              itemCount: winners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final w = winners[index];
                return _TactileCard(
                  onTap: () {},
                  borderRadius: 22,
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: 124,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Portrait / Monogram fallback area
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: index == 0
                                    ? [
                                        const Color(0xFFE5D4FF),
                                        const Color(0xFFF8E3D4),
                                      ]
                                    : [
                                        MKColors.mist,
                                        MKColors.pearl.withOpacity(0.7),
                                      ],
                              ),
                            ),
                            child: Center(
                              child: Text(
                                w.$1,
                                style: GoogleFonts.cormorantGaramond(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w700,
                                  color: MKColors.royalViolet.withOpacity(0.65),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          w.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: MKColors.ink,
                          ),
                        ),
                        Text(
                          w.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            color: MKColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // 9. FLOATING FROSTED BOTTOM DOCK (Image 3 & 4)
  // ==========================================================================
  Widget _buildFloatingBottomDock() {
    final icons = [
      Icons.home_rounded,
      Icons.auto_stories_rounded,
      Icons.event_available_rounded,
      Icons.notifications_active_outlined,
      Icons.person_outline_rounded,
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.82),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withOpacity(0.95),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: MKColors.royalViolet.withOpacity(0.18),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(icons.length, (index) {
              final isActive = _navIndex == index;
              return GestureDetector(
                onTap: () => setState(() => _navIndex = index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutBack,
                  padding: EdgeInsets.symmetric(
                    horizontal: isActive ? 18 : 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? MKColors.royalViolet : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: MKColors.royalViolet.withOpacity(0.45),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ]
                        : null,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        icons[index],
                        size: 21,
                        color: isActive
                            ? Colors.white
                            : MKColors.inkSecondary.withOpacity(0.75),
                      ),
                      if (index == 3)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: MKColors.coral,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// REUSABLE SCULPTED UI COMPONENTS
// ============================================================================

class _SculptedMilkGlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const _SculptedMilkGlassCard({
    required this.child,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: MKColors.royalViolet.withOpacity(0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: MKColors.champagne.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TactileCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const _TactileCard({
    required this.child,
    this.onTap,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  State<_TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<_TactileCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: _SculptedMilkGlassCard(
          borderRadius: widget.borderRadius,
          padding: widget.padding,
          child: widget.child,
        ),
      ),
    );
  }
}

class _PearlGlassPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  const _PearlGlassPill({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withOpacity(0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: borderColor ?? Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: MKColors.softViolet.withOpacity(0.12),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PearlCircleButton extends StatelessWidget {
  final IconData icon;
  final bool hasBadge;
  final VoidCallback? onTap;

  const _PearlCircleButton({
    required this.icon,
    this.hasBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.78),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: MKColors.softViolet.withOpacity(0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: MKColors.ink),
          ),
          if (hasBadge)
            Positioned(
              right: 9,
              top: 9,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: MKColors.coral,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AnimatedProgressRing extends StatelessWidget {
  final double progress;
  final String label;

  const _AnimatedProgressRing({
    required this.progress,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: 68,
          height: 68,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 6.5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: MKColors.mist,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    MKColors.royalViolet,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: MKColors.ink,
                    ),
                  ),
                  Text(
                    'STEPS',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: MKColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TactilePrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _TactilePrimaryButton({
    required this.label,
    required this.onTap,
  });

  @override
  State<_TactilePrimaryButton> createState() => _TactilePrimaryButtonState();
}

class _TactilePrimaryButtonState extends State<_TactilePrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 140),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              colors: [
                MKColors.midnight,
                MKColors.plum,
                MKColors.royalViolet,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: MKColors.royalViolet.withOpacity(0.38),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: MKColors.pearl,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  final String value;
  final String label;
  final Color accent;

  const _MiniMetricPill({
    required this.value,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: MKColors.mist.withOpacity(0.85),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 9.5,
              color: MKColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}
