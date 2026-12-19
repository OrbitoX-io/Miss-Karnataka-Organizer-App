import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================================
//  1. THEME TOKENS
// ============================================================================
class MK {
  // Surfaces
  static const mist = Color(0xFFF7F4FC);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1A1730);
  static const ink2 = Color(0xFF5E5776);
  static const muted = Color(0xFF8A84A6);
  static const faint = Color(0xFFB3AECB);

  // Brand
  static const violet = Color(0xFF7C5CFF);
  static const violetDeep = Color(0xFF2E2168);
  static const violetSoft = Color(0xFFEEE9FF);
  static const lavender = Color(0xFFDCCBFF);
  static const champagne = Color(0xFFD7B982);
  static const gold = Color(0xFFE8A23C);
  static const goldSoft = Color(0xFFFFF1D4);
  static const goldText = Color(0xFF9A6210);
  static const cyan = Color(0xFF5FD4FF);
  static const mint = Color(0xFF5EEAD4);
  static const blush = Color(0xFFFFB8D9);

  // Semantic
  static const emerald = Color(0xFF34B38A);
  static const emeraldSoft = Color(0xFFE9FBF3);
  static const crimson = Color(0xFFE4647A);
  static const crimsonSoft = Color(0xFFFFEAF0);

  static final line = ink.withOpacity(0.08);
  static final lineStrong = ink.withOpacity(0.16);

  // Text helpers
  static TextStyle serif({
    double size = 24,
    FontWeight weight = FontWeight.w700,
    Color color = ink,
    double height = 1.08,
  }) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle sans({
    double size = 13,
    FontWeight weight = FontWeight.w600,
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

  static TextStyle eyebrow({Color color = violet}) => sans(
        size: 9.5,
        weight: FontWeight.w800,
        color: color,
        spacing: 1.6,
      );

  static TextStyle label({
    double size = 10.5,
    FontWeight weight = FontWeight.w800,
    Color color = ink,
    double spacing = 0.3,
  }) =>
      sans(size: size, weight: weight, color: color, spacing: spacing);

  // Shadows
  static final softShadow = [
    BoxShadow(
      color: violet.withOpacity(0.14),
      blurRadius: 26,
      offset: const Offset(0, 12),
    ),
  ];
  static final liftedShadow = [
    BoxShadow(
      color: violet.withOpacity(0.24),
      blurRadius: 34,
      offset: const Offset(0, 16),
    ),
  ];
  static final goldShadow = [
    BoxShadow(
      color: gold.withOpacity(0.4),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
  static final emeraldShadow = [
    BoxShadow(
      color: emerald.withOpacity(0.34),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];

  // Gradients
  static const gradViolet = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B6DFF), Color(0xFF6C4CF5)],
  );
  static const gradGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFD37A), Color(0xFFE8A23C)],
  );
  static const gradEmerald = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4FD8B2), Color(0xFF2FA581)],
  );
  static const gradIridescent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C5CFF), Color(0xFF8F7BFF), Color(0xFF5FD4FF)],
    stops: [0, 0.38, 1],
  );
}

// ============================================================================
//  2. MODELS
// ============================================================================
class Sponsor {
  final String id;
  final String tier; // 'title' | 'gold' | 'category'
  final String tierLabel;
  final String name;
  final String monogram;
  final String category;
  final int orbIndex;
  final String story;
  final String offer;
  final String code;

  const Sponsor({
    required this.id,
    required this.tier,
    required this.tierLabel,
    required this.name,
    required this.monogram,
    required this.category,
    required this.orbIndex,
    required this.story,
    required this.offer,
    required this.code,
  });
}

class SeasonEvent {
  final String id;
  final String type;
  final String title;
  final String day;
  final String month;
  final String time;
  final String venue;
  final bool isLive;
  final String? imageUrl;

  const SeasonEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.day,
    required this.month,
    required this.time,
    required this.venue,
    this.isLive = false,
    this.imageUrl,
  });
}

// ============================================================================
//  3. SAMPLE DATA
// ============================================================================
const _sponsors = <Sponsor>[
  Sponsor(
    id: 'luxe',
    tier: 'title',
    tierLabel: 'Title Presenting Partner',
    name: 'Luxe Beauty India',
    monogram: 'LB',
    category: 'Official Makeup & Glam Partner',
    orbIndex: 0,
    story:
        'Luxe Beauty India returns as the title presenting partner for Miss Karnataka 2027, bringing runway-grade glam to every finalist and a dedicated backstage beauty suite at all city auditions.',
    offer: 'Complimentary glam session + 20% off at flagship stores',
    code: 'MK27LUXE20',
  ),
  Sponsor(
    id: 'tanishq',
    tier: 'gold',
    tierLabel: 'Gold Partner',
    name: 'Tanishq Jewels',
    monogram: 'TJ',
    category: 'Crown & Jewellery Partner',
    orbIndex: 1,
    story:
        'Tanishq Jewels crafts the official Miss Karnataka 2027 crown and curates the finale jewellery wardrobe for the final court.',
    offer: 'Crown fitting consultation for all finalists',
    code: 'MK27TJ',
  ),
  Sponsor(
    id: 'canva',
    tier: 'gold',
    tierLabel: 'Gold Partner',
    name: 'Canva India',
    monogram: 'CI',
    category: 'Design & Media Partner',
    orbIndex: 2,
    story:
        'Canva India powers contestant social templates, announcement kits, and the official pageant brand system.',
    offer: 'Free contestant social media template pack',
    code: 'MK27CANVA',
  ),
  Sponsor(
    id: 'mysore',
    tier: 'gold',
    tierLabel: 'Gold Partner',
    name: 'Mysore Silk House',
    monogram: 'MS',
    category: 'Wardrobe Partner',
    orbIndex: 3,
    story:
        'Mysore Silk House dresses the finalists in handwoven silk for the grand finale evening gown round.',
    offer: '10% off handwoven silk sarees for the finale',
    code: 'MK27SILK10',
  ),
  Sponsor(
    id: 'ayur',
    tier: 'category',
    tierLabel: 'Category Partner',
    name: 'AyurGlow Wellness',
    monogram: 'AG',
    category: 'Wellness Partner',
    orbIndex: 4,
    story:
        'AyurGlow Wellness keeps contestants rested and radiant with curated wellness kits through audition week.',
    offer: 'Complimentary wellness kit for every finalist',
    code: 'MK27GLOW',
  ),
  Sponsor(
    id: 'blend',
    tier: 'category',
    tierLabel: 'Category Partner',
    name: 'Blend Coffee Co.',
    monogram: 'BC',
    category: 'Hospitality Partner',
    orbIndex: 1,
    story:
        'Blend Coffee Co. runs the backstage brew lounge for crew, judges, and contestants across all live events.',
    offer: 'Free brew at the backstage lounge',
    code: 'MK27BREW',
  ),
  Sponsor(
    id: 'maxora',
    tier: 'category',
    tierLabel: 'Category Partner',
    name: 'Maxora Studios',
    monogram: 'MX',
    category: 'Production Partner',
    orbIndex: 0,
    story:
        'Maxora Studios produces behind-the-scenes films and editorial portraits for the official contestant gallery.',
    offer: 'Behind-the-scenes portrait session for finalists',
    code: 'MK27BTS',
  ),
];

const _seasonEvents = <SeasonEvent>[
  SeasonEvent(
    id: 'orientation',
    type: 'LIVE STAGE',
    title: 'Orientation & Q&A Session',
    day: '16',
    month: 'DEC',
    time: '4:00 PM',
    venue: 'Virtual · Live Stage A',
    isLive: true,
    imageUrl:
        'https://images.unsplash.com/photo-1549488344-1f9b8d2bd1f3?q=80&w=900&auto=format&fit=crop',
  ),
  SeasonEvent(
    id: 'audition-blr',
    type: 'AUDITION',
    title: 'Bengaluru City Auditions',
    day: '15',
    month: 'MAR',
    time: '9:30 AM',
    venue: 'Palace Grounds, Bengaluru',
  ),
  SeasonEvent(
    id: 'masterclass',
    type: 'WORKSHOP',
    title: 'Runway Walk Masterclass',
    day: '22',
    month: 'MAR',
    time: '2:00 PM',
    venue: 'ITC Gardenia, Bengaluru',
  ),
];

const _reigningCourt = <(String, String, String)>[
  (
    '01',
    '2026',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=300&auto=format&fit=crop'
  ),
  (
    '02',
    '2026',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?q=80&w=300&auto=format&fit=crop'
  ),
  (
    '03',
    '2026',
    'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=300&auto=format&fit=crop'
  ),
];

// ============================================================================
//  4. APP ENTRY
// ============================================================================
void main() {
  runApp(const MissKarnatakaApp());
}

class MissKarnatakaApp extends StatelessWidget {
  const MissKarnatakaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Miss Karnataka',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: MK.mist,
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      home: const HomeScreen(),
    );
  }
}

// ============================================================================
//  5. HOME SCREEN
// ============================================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _auroraController;
  late final AnimationController _shimmerController;
  late final AnimationController _entryController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _auroraController.dispose();
    _shimmerController.dispose();
    _entryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // -------- Actions --------
  void _toast(String msg, {MKToastTone tone = MKToastTone.success}) {
    MKToast.show(context, msg, tone: tone);
  }

  void _openSponsorSheet(Sponsor sponsor) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: MK.violetDeep.withOpacity(0.4),
      builder: (_) => _SponsorSheet(sponsor: sponsor),
    );
  }

  void _openInquirySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: MK.violetDeep.withOpacity(0.4),
      builder: (_) => _InquirySheet(
        onSuccess: () {
          Navigator.of(context).pop();
          _showSuccessDialog();
        },
      ),
    );
  }

  void _showSuccessDialog() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: MK.violetDeep.withOpacity(0.4),
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (_, __, ___) => const _SuccessDialog(),
      transitionBuilder: (_, anim, __, child) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
            ),
            child: child,
          ),
        );
      },
    );
  }

  // -------- Build --------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MK.mist,
      body: Stack(
        children: [
          _AuroraBackground(controller: _auroraController),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 130),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fadeIn(0, _HomeHeader(onToast: _toast)),
                  _fadeIn(
                      1,
                      _HeroCard(
                          onContinue: () => _toast('Resuming application…'))),
                  _fadeIn(
                      2, _JourneyCard(onTap: () => _toast('Opening Journey'))),
                  _fadeIn(
                      3,
                      _ReigningCourtStrip(
                          onTap: () => _toast('Viewing titleholders'))),
                  _fadeIn(
                      4,
                      _SeasonSection(
                        events: _seasonEvents,
                        onOpenEvent: (e) => _toast('${e.title} · ${e.time}'),
                        onViewAll: () => _toast('Opening all events'),
                      )),
                  _fadeIn(
                      5,
                      _SponsorsSection(
                        sponsors: _sponsors,
                        shimmerController: _shimmerController,
                        onSponsorTap: _openSponsorSheet,
                        onInquiry: _openInquirySheet,
                      )),
                ],
              ),
            ),
          ),
          _BottomNav(onTap: (i) => _toast('Tab $i')),
        ],
      ),
    );
  }

  Widget _fadeIn(int index, Widget child) {
    final delay = (index * 0.08).clamp(0.0, 0.55);
    final curved = CurvedAnimation(
      parent: _entryController,
      curve: Interval(delay, 1.0, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

// ============================================================================
//  6. AURORA BACKGROUND
// ============================================================================
class _AuroraBackground extends StatelessWidget {
  final AnimationController controller;
  const _AuroraBackground({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final t = controller.value;
        return Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: MK.mist)),
            Positioned(
              top: -140 + (t * 24),
              right: -120 - (t * 24),
              child: _blob(MK.lavender, 0.75, 380),
            ),
            Positioned(
              bottom: -160 - (t * 20),
              left: -140 + (t * 24),
              child: _blob(MK.champagne, 0.28, 420),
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
            stops: const [0, 0.7],
          ),
        ),
      );
}

// ============================================================================
//  7. HEADER
// ============================================================================
class _HomeHeader extends StatelessWidget {
  final void Function(String, {MKToastTone tone}) onToast;
  const _HomeHeader({required this.onToast});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MISS KARNATAKA 2027', style: MK.eyebrow()),
                const SizedBox(height: 4),
                Text('Namaskara, Ananya', style: MK.serif(size: 24)),
              ],
            ),
          ),
          _GlassIconButton(
            icon: Icons.notifications_none_rounded,
            hasPing: true,
            onTap: () => onToast('Notifications', tone: MKToastTone.info),
          ),
          const SizedBox(width: 8),
          ClipOval(
            child: Image.network(
              'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=120&auto=format&fit=crop',
              width: 38,
              height: 38,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 38,
                height: 38,
                color: MK.violetSoft,
                child: const Icon(Icons.person, size: 18, color: MK.violetDeep),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final bool hasPing;
  final VoidCallback? onTap;
  const _GlassIconButton(
      {required this.icon, this.hasPing = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: MK.white.withOpacity(0.86),
              shape: BoxShape.circle,
              border: Border.all(color: MK.white, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: MK.violet.withOpacity(0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, size: 18, color: MK.ink2),
          ),
          if (hasPing)
            Positioned(
              top: 8,
              right: 9,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: MK.crimson,
                  shape: BoxShape.circle,
                  border: Border.all(color: MK.white, width: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
//  8. HERO
// ============================================================================
class _HeroCard extends StatelessWidget {
  final VoidCallback onContinue;
  const _HeroCard({required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(38),
          topRight: Radius.circular(14),
          bottomLeft: Radius.circular(14),
          bottomRight: Radius.circular(38),
        ),
        child: SizedBox(
          height: 232,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                'https://images.unsplash.com/photo-1549488344-1f9b8d2bd1f3?q=80&w=900&auto=format&fit=crop',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [MK.violetDeep, MK.violet],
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
                      const Color(0xFF100A28).withOpacity(0.08),
                      const Color(0xFF100A28).withOpacity(0.32),
                      const Color(0xFF100A28).withOpacity(0.93),
                    ],
                    stops: const [0, 0.42, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OFFICIAL PAGEANT EDITION',
                      style: MK.eyebrow(color: MK.champagne),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Your stage\nis ready.',
                      style: MK.serif(
                        size: 30,
                        color: Colors.white,
                        height: 1.02,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Registration Open · Free Entry · Closes 30 Dec',
                      style: MK.sans(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: Colors.white.withOpacity(0.78),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: onContinue,
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: MK.gradGold,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: MK.goldShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Continue Application',
                              style: MK.sans(
                                size: 11.5,
                                weight: FontWeight.w800,
                                color: const Color(0xFF2E1B04),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: Color(0xFF2E1B04),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
//  9. JOURNEY CARD
// ============================================================================
class _JourneyCard extends StatelessWidget {
  final VoidCallback onTap;
  const _JourneyCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -32),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _GlassSurface(
          onTap: onTap,
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: CircularProgressIndicator(
                        value: 0.6,
                        strokeWidth: 6,
                        backgroundColor: MK.violet.withOpacity(0.14),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(MK.violet),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text('3/5', style: MK.serif(size: 15)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DRAFT IN PROGRESS', style: MK.eyebrow()),
                    const SizedBox(height: 2),
                    Text('Next: Portfolio', style: MK.serif(size: 19)),
                    const SizedBox(height: 2),
                    Text(
                      'Upload your best editorial shots.',
                      style: MK.sans(size: 10.5, color: MK.muted),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: MK.violetSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: MK.violetDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
//  10. REIGNING COURT
// ============================================================================
class _ReigningCourtStrip extends StatelessWidget {
  final VoidCallback onTap;
  const _ReigningCourtStrip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('THE REIGNING COURT', style: MK.eyebrow()),
                const SizedBox(height: 2),
                Text('Titleholders', style: MK.serif(size: 20)),
              ],
            ),
          ),
          SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              physics: const BouncingScrollPhysics(),
              itemCount: _reigningCourt.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (_, i) {
                final (rank, year, img) = _reigningCourt[i];
                return GestureDetector(
                  onTap: onTap,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 92,
                      decoration: BoxDecoration(
                        border: Border.all(color: MK.white, width: 1.5),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: MK.violet.withOpacity(0.14),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            img,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                Container(color: MK.lavender),
                          ),
                          Positioned(
                            left: 6,
                            bottom: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFF140C32).withOpacity(0.72),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$rank · $year',
                                style: MK.sans(
                                  size: 8,
                                  weight: FontWeight.w800,
                                  color: const Color(0xFFFFDF9E),
                                  spacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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
}

// ============================================================================
//  11. SEASON (EVENTS)
// ============================================================================
class _SeasonSection extends StatelessWidget {
  final List<SeasonEvent> events;
  final void Function(SeasonEvent) onOpenEvent;
  final VoidCallback onViewAll;
  const _SeasonSection({
    required this.events,
    required this.onOpenEvent,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final live = events.firstWhere(
      (e) => e.isLive,
      orElse: () => events.first,
    );
    final upcoming = events.where((e) => e.id != live.id).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            eyebrow: 'THE CALENDAR',
            title: 'This Season',
            actionLabel: 'View All',
            onAction: onViewAll,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _LiveBroadcastCard(
              event: live,
              onTap: () => onOpenEvent(live),
            ),
          ),
          const SizedBox(height: 12),
          if (upcoming.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: upcoming
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _EventRow(
                          event: e,
                          onTap: () => onOpenEvent(e),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveBroadcastCard extends StatelessWidget {
  final SeasonEvent event;
  final VoidCallback onTap;
  const _LiveBroadcastCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (event.imageUrl != null)
                Image.network(
                  event.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: MK.violetDeep),
                )
              else
                Container(color: MK.violetDeep),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.transparent,
                      const Color(0xFF100A28).withOpacity(0.9),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF7B8E), MK.crimson],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: MK.crimson.withOpacity(0.4),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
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
                              const SizedBox(width: 6),
                              Text(
                                'LIVE NOW',
                                style: MK.sans(
                                  size: 9,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                  spacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: MK.serif(size: 21, color: Colors.white),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${event.time} · ${event.venue}',
                          style: MK.sans(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: Colors.white.withOpacity(0.78),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.play_circle_fill_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Watch Live',
                                style: MK.sans(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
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
    );
  }
}

class _EventRow extends StatelessWidget {
  final SeasonEvent event;
  final VoidCallback onTap;
  const _EventRow({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: MK.white.withOpacity(0.86),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MK.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: MK.violet.withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF1ECFF), Color(0xFFE4F6FF)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MK.white, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: MK.violet.withOpacity(0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    event.month,
                    style: MK.sans(
                      size: 8.5,
                      weight: FontWeight.w800,
                      color: MK.violet,
                      spacing: 0.8,
                    ),
                  ),
                  Text(event.day, style: MK.serif(size: 21)),
                ],
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.type,
                    style: MK.sans(
                      size: 8.5,
                      weight: FontWeight.w800,
                      color: MK.muted,
                      spacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MK.sans(
                      size: 13,
                      weight: FontWeight.w800,
                      color: MK.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${event.time} · ${event.venue}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MK.sans(
                      size: 10.5,
                      weight: FontWeight.w600,
                      color: MK.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: MK.faint,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  12. SPONSORS & PARTNERS
// ============================================================================
class _SponsorsSection extends StatelessWidget {
  final List<Sponsor> sponsors;
  final AnimationController shimmerController;
  final void Function(Sponsor) onSponsorTap;
  final VoidCallback onInquiry;

  const _SponsorsSection({
    required this.sponsors,
    required this.shimmerController,
    required this.onSponsorTap,
    required this.onInquiry,
  });

  @override
  Widget build(BuildContext context) {
    final title = sponsors.firstWhere((s) => s.tier == 'title');
    final gold = sponsors.where((s) => s.tier == 'gold').toList();
    final cat = sponsors.where((s) => s.tier == 'category').toList();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            eyebrow: 'PATRONS & PARTNERS',
            title: 'Sponsors & Partners',
            actionLabel: 'Partner Inquiry',
            onAction: onInquiry,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _TitlePartnerCard(
              sponsor: title,
              shimmerController: shimmerController,
              onTap: () => onSponsorTap(title),
            ),
          ),
          const SizedBox(height: 14),
          if (gold.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'GOLD PARTNERS',
                style: MK.eyebrow(color: MK.muted),
              ),
            ),
            SizedBox(
              height: 130,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: gold.length,
                separatorBuilder: (_, __) => const SizedBox(width: 9),
                itemBuilder: (_, i) => _PartnerCard(
                  sponsor: gold[i],
                  onTap: () => onSponsorTap(gold[i]),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (cat.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'CATEGORY PARTNERS',
                style: MK.eyebrow(color: MK.muted),
              ),
            ),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: cat.length,
                separatorBuilder: (_, __) => const SizedBox(width: 9),
                itemBuilder: (_, i) => _PartnerCard(
                  sponsor: cat[i],
                  compact: true,
                  onTap: () => onSponsorTap(cat[i]),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _InquiryCard(onTap: onInquiry),
          ),
        ],
      ),
    );
  }
}

class _TitlePartnerCard extends StatelessWidget {
  final Sponsor sponsor;
  final AnimationController shimmerController;
  final VoidCallback onTap;
  const _TitlePartnerCard({
    required this.sponsor,
    required this.shimmerController,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(12),
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(28),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: MK.gradIridescent,
            boxShadow: [
              BoxShadow(
                color: MK.violet.withOpacity(0.32),
                blurRadius: 30,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Shimmer sweep
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: shimmerController,
                  builder: (_, __) {
                    final t = shimmerController.value;
                    return IgnorePointer(
                      child: Transform.translate(
                        offset: Offset(-80 + (t * 400), 0),
                        child: Transform(
                          transform: Matrix4.skewX(-0.32),
                          child: Container(
                            width: 80,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withOpacity(0.32),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.32),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.workspace_premium_rounded,
                                size: 11,
                                color: Color(0xFFFFDF9E),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'TITLE PRESENTING PARTNER',
                                style: MK.sans(
                                  size: 8,
                                  weight: FontWeight.w800,
                                  color: const Color(0xFFFFDF9E),
                                  spacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.22),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_outward_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _LogoOrb(
                          monogram: sponsor.monogram,
                          orbIndex: sponsor.orbIndex,
                          size: 54,
                          radius: 18,
                          fontSize: 18,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sponsor.name,
                                style: MK.serif(size: 22, color: Colors.white),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                sponsor.category,
                                style: MK.sans(
                                  size: 10.5,
                                  weight: FontWeight.w700,
                                  color: Colors.white.withOpacity(0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.26),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: Color(0xFFFFDF9E),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              sponsor.offer,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: MK.sans(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  final Sponsor sponsor;
  final bool compact;
  final VoidCallback onTap;
  const _PartnerCard({
    required this.sponsor,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: compact ? 118 : 142,
        padding: EdgeInsets.all(compact ? 11 : 12),
        decoration: BoxDecoration(
          color: MK.white.withOpacity(0.86),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MK.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: MK.violet.withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            if (!compact)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: MK.goldSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'GOLD',
                    style: MK.sans(
                      size: 7.5,
                      weight: FontWeight.w800,
                      color: MK.goldText,
                      spacing: 0.6,
                    ),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _LogoOrb(
                  monogram: sponsor.monogram,
                  orbIndex: sponsor.orbIndex,
                  size: compact ? 32 : 40,
                  radius: compact ? 10 : 13,
                  fontSize: compact ? 11 : 13,
                ),
                const SizedBox(height: 7),
                Text(
                  sponsor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MK.sans(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: MK.ink,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    sponsor.category,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MK.sans(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: MK.muted,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InquiryCard extends StatelessWidget {
  final VoidCallback onTap;
  const _InquiryCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MK.violet.withOpacity(0.12),
            MK.cyan.withOpacity(0.14),
            MK.blush.withOpacity(0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MK.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: MK.violet.withOpacity(0.1),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: MK.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: MK.violet.withOpacity(0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.handshake_outlined,
              size: 18,
              color: MK.violetDeep,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Interested in partnering?',
                  style: MK.sans(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: MK.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Reach 248+ contestants and a statewide audience.',
                  style: MK.sans(
                    size: 10,
                    weight: FontWeight.w600,
                    color: MK.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                gradient: MK.gradViolet,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: MK.violet.withOpacity(0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Get in touch',
                    style: MK.sans(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
//  13. SECTION HEADER
// ============================================================================
class _SectionHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SectionHeader({
    required this.eyebrow,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow, style: MK.eyebrow()),
                const SizedBox(height: 2),
                Text(title, style: MK.serif(size: 24)),
              ],
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: MK.white.withOpacity(0.82),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: MK.white),
                  boxShadow: [
                    BoxShadow(
                      color: MK.violet.withOpacity(0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: MK.sans(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: MK.violetDeep,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 12,
                      color: MK.violetDeep,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
//  14. SPONSOR DETAIL SHEET
// ============================================================================
class _SponsorSheet extends StatefulWidget {
  final Sponsor sponsor;
  const _SponsorSheet({required this.sponsor});

  @override
  State<_SponsorSheet> createState() => _SponsorSheetState();
}

class _SponsorSheetState extends State<_SponsorSheet> {
  bool _copied = false;

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.sponsor.code));
    if (!mounted) return;
    setState(() => _copied = true);
    MKToast.show(context, 'Offer code ${widget.sponsor.code} copied');
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sponsor;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFDFCFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: MK.lineStrong,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LogoOrb(
                  monogram: s.monogram,
                  orbIndex: s.orbIndex,
                  size: 64,
                  radius: 20,
                  fontSize: 22,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: MK.violetSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          s.tierLabel.toUpperCase(),
                          style: MK.sans(
                            size: 8.5,
                            weight: FontWeight.w800,
                            color: MK.violetDeep,
                            spacing: 0.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(s.name, style: MK.serif(size: 24)),
                      const SizedBox(height: 2),
                      Text(
                        s.category,
                        style: MK.sans(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: MK.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: MK.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: MK.line),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: MK.ink2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              s.story,
              style: MK.sans(
                size: 12,
                weight: FontWeight.w600,
                color: MK.ink2,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    MK.violet.withOpacity(0.1),
                    MK.cyan.withOpacity(0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: MK.white, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'CONTESTANT PERK',
                        style: MK.sans(
                          size: 8.5,
                          weight: FontWeight.w800,
                          color: MK.violetDeep,
                          spacing: 1.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Miss Karnataka 2027',
                        style: MK.sans(
                          size: 8.5,
                          weight: FontWeight.w800,
                          color: MK.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.offer,
                    style: MK.sans(
                      size: 13,
                      weight: FontWeight.w800,
                      color: MK.ink,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: MK.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: MK.violet.withOpacity(0.35),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            s.code,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.robotoMono(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: MK.violetDeep,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _copyCode,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: _copied ? MK.emerald : MK.violetDeep,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: MK.violetDeep.withOpacity(0.22),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _copied
                                    ? Icons.check_rounded
                                    : Icons.copy_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _copied ? 'Copied' : 'Copy',
                                style: MK.sans(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 11,
                        color: MK.muted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Show this code at the partner counter during the 2027 edition.',
                          style: MK.sans(
                            size: 9.5,
                            weight: FontWeight.w600,
                            color: MK.muted,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SheetButton(
                    label: 'Close',
                    primary: false,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SheetButton(
                    label: _copied ? 'Copied' : 'Copy offer code',
                    icon: _copied
                        ? Icons.check_rounded
                        : Icons.local_offer_outlined,
                    primary: true,
                    onTap: _copyCode,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  15. PARTNER INQUIRY SHEET
// ============================================================================
class _InquirySheet extends StatefulWidget {
  final VoidCallback onSuccess;
  const _InquirySheet({required this.onSuccess});

  @override
  State<_InquirySheet> createState() => _InquirySheetState();
}

class _InquirySheetState extends State<_InquirySheet> {
  final _brandCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _tier = 'Title Presenting Partner';

  bool _invalidBrand = false;
  bool _invalidName = false;
  bool _invalidEmail = false;
  bool _submitting = false;

  @override
  void dispose() {
    _brandCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final emailOk =
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_emailCtrl.text.trim());
    setState(() {
      _invalidBrand = _brandCtrl.text.trim().isEmpty;
      _invalidName = _nameCtrl.text.trim().isEmpty;
      _invalidEmail = !emailOk;
    });
    if (_invalidBrand || _invalidName || _invalidEmail) {
      MKToast.show(context, 'Please complete the required fields',
          tone: MKToastTone.warn);
      return;
    }
    setState(() => _submitting = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.onSuccess();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFDFCFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: MK.lineStrong,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PARTNER WITH US', style: MK.eyebrow()),
                      const SizedBox(height: 3),
                      Text('Partner Inquiry', style: MK.serif(size: 24)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: MK.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: MK.line),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: MK.ink2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Tell us about your brand and the partnership you have in mind for Miss Karnataka 2027.',
              style: MK.sans(
                size: 11,
                weight: FontWeight.w600,
                color: MK.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            _FormField(
              label: 'BRAND / COMPANY NAME *',
              hint: 'e.g., Luxe Beauty India',
              controller: _brandCtrl,
              invalid: _invalidBrand,
              onChanged: () => setState(() => _invalidBrand = false),
            ),
            const SizedBox(height: 10),
            _FormField(
              label: 'CONTACT PERSON *',
              hint: 'Full name',
              controller: _nameCtrl,
              invalid: _invalidName,
              onChanged: () => setState(() => _invalidName = false),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _FormField(
                    label: 'EMAIL *',
                    hint: 'name@brand.com',
                    controller: _emailCtrl,
                    invalid: _invalidEmail,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: () => setState(() => _invalidEmail = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FormField(
                    label: 'PHONE',
                    hint: '+91 98765 43210',
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _FormDropdown(
              label: 'PARTNERSHIP INTEREST',
              value: _tier,
              options: const [
                'Title Presenting Partner',
                'Gold Partner',
                'Category Partner',
                'Not sure yet',
              ],
              onChanged: (v) => setState(() => _tier = v ?? _tier),
            ),
            const SizedBox(height: 14),
            _SheetButton(
              label: _submitting ? 'Submitting…' : 'Submit inquiry',
              icon: _submitting ? null : Icons.send_rounded,
              primary: true,
              fullWidth: true,
              onTap: _submitting ? null : _submit,
            ),
            const SizedBox(height: 10),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 11,
                    color: MK.muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Your details are shared only with the partnerships team.',
                    style: MK.sans(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: MK.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  16. SUCCESS DIALOG (with confetti)
// ============================================================================
class _SuccessDialog extends StatefulWidget {
  const _SuccessDialog();

  @override
  State<_SuccessDialog> createState() => _SuccessDialogState();
}

class _SuccessDialogState extends State<_SuccessDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confettiController,
                builder: (_, __) => CustomPaint(
                  painter: _ConfettiPainter(_confettiController.value),
                ),
              ),
            ),
          ),
          Container(
            width: 320,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFDFCFF),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: MK.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: MK.violetDeep.withOpacity(0.34),
                  blurRadius: 60,
                  offset: const Offset(0, 24),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: MK.gradEmerald,
                    shape: BoxShape.circle,
                    boxShadow: MK.emeraldShadow,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 30,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text('Inquiry received', style: MK.serif(size: 23)),
                const SizedBox(height: 7),
                Text(
                  'Thank you for your interest in partnering with Miss Karnataka 2027. Our partnerships team will reach out within 48 hours.',
                  textAlign: TextAlign.center,
                  style: MK.sans(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: MK.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                _SheetButton(
                  label: 'Done',
                  primary: true,
                  fullWidth: true,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) return;
    const colors = [
      Color(0xFF7C5CFF),
      Color(0xFF5FD4FF),
      Color(0xFFFFB8D9),
      Color(0xFFFFD37A),
      Color(0xFF5EEAD4),
      Color(0xFFE4647A),
    ];
    for (var i = 0; i < 16; i++) {
      final seed = i * 13.37;
      final x = ((seed * 37) % 1) * size.width;
      final delay = (i % 5) * 0.05;
      final localT = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (localT <= 0) continue;
      final y = -14 + localT * 260;
      final opacity = (1 - localT).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = colors[i % colors.length].withOpacity(opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(localT * 8 + seed * 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3, -5, 6, 10),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}

// ============================================================================
//  17. SHARED WIDGETS
// ============================================================================
class _GlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const _GlassSurface({
    required this.child,
    this.radius = 24,
    this.padding = const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: MK.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: MK.white, width: 1.5),
        boxShadow: MK.softShadow,
      ),
      child: child,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: onTap == null
            ? content
            : Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(radius),
                  child: content,
                ),
              ),
      ),
    );
  }
}

class _LogoOrb extends StatelessWidget {
  final String monogram;
  final int orbIndex;
  final double size;
  final double radius;
  final double fontSize;
  const _LogoOrb({
    required this.monogram,
    required this.orbIndex,
    required this.size,
    required this.radius,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: _orbGradient(orbIndex),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: MK.white.withOpacity(0.75),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: MK.violetDeep.withOpacity(0.2),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text(
          monogram,
          style: MK.sans(
            size: fontSize,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool primary;
  final bool fullWidth;
  final VoidCallback? onTap;
  const _SheetButton({
    required this.label,
    this.icon,
    this.primary = false,
    this.fullWidth = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onTap == null ? 0.55 : 1,
        child: Container(
          height: 44,
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: primary ? null : MK.white,
            gradient: primary ? MK.gradViolet : null,
            borderRadius: BorderRadius.circular(999),
            border:
                primary ? null : Border.all(color: MK.lineStrong, width: 1.2),
            boxShadow: primary
                ? [
                    BoxShadow(
                      color: MK.violet.withOpacity(0.32),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: primary ? Colors.white : MK.ink,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: MK.sans(
                  size: 12,
                  weight: FontWeight.w800,
                  color: primary ? Colors.white : MK.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool invalid;
  final TextInputType? keyboardType;
  final VoidCallback? onChanged;
  const _FormField({
    required this.label,
    required this.hint,
    required this.controller,
    this.invalid = false,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: MK.sans(
            size: 9,
            weight: FontWeight.w800,
            color: MK.muted,
            spacing: 0.9,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: MK.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: invalid ? MK.crimson : MK.violet.withOpacity(0.16),
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            onChanged: (_) => onChanged?.call(),
            style: MK.sans(
              size: 12.5,
              weight: FontWeight.w600,
              color: MK.ink,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: MK.sans(
                size: 12.5,
                weight: FontWeight.w500,
                color: MK.faint,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: InputBorder.none,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: invalid ? MK.crimson : MK.violet,
                  width: 1.6,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  const _FormDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: MK.sans(
            size: 9,
            weight: FontWeight.w800,
            color: MK.muted,
            spacing: 0.9,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: MK.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: MK.violet.withOpacity(0.16),
              width: 1.5,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: MK.muted,
              ),
              style: MK.sans(
                size: 12.5,
                weight: FontWeight.w600,
                color: MK.ink,
              ),
              dropdownColor: MK.white,
              borderRadius: BorderRadius.circular(14),
              items: options
                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
//  18. BOTTOM NAV
// ============================================================================
class _BottomNav extends StatelessWidget {
  final void Function(int) onTap;
  const _BottomNav({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_rounded, true),
      (Icons.route_rounded, false),
      (Icons.calendar_month_rounded, false),
      (Icons.notifications_none_rounded, false),
      (Icons.person_outline_rounded, false),
    ];
    return Positioned(
      left: 16,
      right: 16,
      bottom: 14,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              color: MK.white.withOpacity(0.86),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: MK.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: MK.violet.withOpacity(0.2),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(items.length, (i) {
                final (icon, active) = items[i];
                return GestureDetector(
                  onTap: () => onTap(i),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: active
                        ? BoxDecoration(
                            color: MK.ink,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: MK.ink.withOpacity(0.3),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          )
                        : null,
                    child: Icon(
                      icon,
                      size: 19,
                      color: active ? Colors.white : MK.muted,
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
//  19. TOAST
// ============================================================================
enum MKToastTone { success, info, warn, error }

class MKToast {
  static OverlayEntry? _entry;

  static void show(
    BuildContext context,
    String message, {
    MKToastTone tone = MKToastTone.success,
  }) {
    _entry?.remove();
    final overlay = Overlay.of(context, rootOverlay: true);
    final entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 18,
        left: 32,
        right: 32,
        child: Center(child: _ToastBody(message: message, tone: tone)),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (_entry == entry) {
        entry.remove();
        _entry = null;
      }
    });
  }
}

class _ToastBody extends StatefulWidget {
  final String message;
  final MKToastTone tone;
  const _ToastBody({required this.message, required this.tone});

  @override
  State<_ToastBody> createState() => _ToastBodyState();
}

class _ToastBodyState extends State<_ToastBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tint) = switch (widget.tone) {
      MKToastTone.success => (
          Icons.check_circle_rounded,
          const Color(0xFF9BE7C4),
        ),
      MKToastTone.info => (Icons.info_rounded, const Color(0xFFB9A6FF)),
      MKToastTone.warn => (
          Icons.warning_amber_rounded,
          const Color(0xFFFFD37A),
        ),
      MKToastTone.error => (Icons.error_rounded, const Color(0xFFFFB3BB)),
    };

    return FadeTransition(
      opacity: _c,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.2),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: MK.violetDeep,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: MK.violetDeep.withOpacity(0.34),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: tint),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MK.sans(
                      size: 11,
                      weight: FontWeight.w700,
                      color: Colors.white,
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
}

// ============================================================================
//  20. HELPERS
// ============================================================================
LinearGradient _orbGradient(int idx) {
  switch (idx % 5) {
    case 0:
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB79DFF), Color(0xFF7C5CFF)],
      );
    case 1:
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFD37A), Color(0xFFE8A23C)],
      );
    case 2:
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF73DCFF), Color(0xFF44B8F0)],
      );
    case 3:
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFA8D8), Color(0xFFE4647A)],
      );
    default:
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7EE8C8), Color(0xFF34B38A)],
      );
  }
}
