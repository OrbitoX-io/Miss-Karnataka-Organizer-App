import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/mk_context.dart';
import '../core/theme/mk_overlays.dart';
import '../core/theme/mk_theme.dart';
import '../core/theme/mk_tokens.dart';
import '../core/theme/mk_widgets.dart';

// ============================================================
//  MODELS
// ============================================================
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
  final String dateDay;
  final String dateMonth;
  final String time;
  final String venue;
  final bool isLive;
  final String? imageUrl;

  const SeasonEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.dateDay,
    required this.dateMonth,
    required this.time,
    required this.venue,
    this.isLive = false,
    this.imageUrl,
  });
}

// ============================================================
//  DATA
// ============================================================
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
    dateDay: '16',
    dateMonth: 'DEC',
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
    dateDay: '15',
    dateMonth: 'MAR',
    time: '9:30 AM',
    venue: 'Palace Grounds, Bengaluru',
  ),
  SeasonEvent(
    id: 'masterclass',
    type: 'WORKSHOP',
    title: 'Runway Walk Masterclass',
    dateDay: '22',
    dateMonth: 'MAR',
    time: '2:00 PM',
    venue: 'ITC Gardenia, Bengaluru',
  ),
];

// ============================================================
//  HOME SCREEN
// ============================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _shimmerController;
  late final AnimationController _entryController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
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
    _shimmerController.dispose();
    _entryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: MKTheme.light(),
      child: Builder(
        builder: (context) {
          final colors = context.mk;

          return Scaffold(
            backgroundColor: colors.mist,
            body: MKAurora(
              child: Stack(
                children: [
                  // ── MAIN SCROLL ────────────────────────────────
                  SafeArea(
                    bottom: false,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 130),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fadeIn(0, _buildHeader(context)),
                          _fadeIn(1, _buildHero(context)),
                          _fadeIn(2, _buildJourneyCard(context)),
                          _fadeIn(3, _buildReigningCourt(context)),
                          _fadeIn(4, _buildSeasonSection(context)),
                          _fadeIn(5, _buildSponsorsSection(context)),
                        ],
                      ),
                    ),
                  ),

                  // ── BOTTOM NAV ─────────────────────────────────
                  _buildBottomNav(context),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  //  STAGGERED ENTRY
  // ============================================================
  Widget _fadeIn(int index, Widget child) {
    final delay = (index * 0.08).clamp(0.0, 0.55);
    final curved = CurvedAnimation(
      parent: _entryController,
      curve: Interval(delay, 1.0, curve: MKMotion.curve),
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

  // ============================================================
  //  HEADER
  // ============================================================
  Widget _buildHeader(BuildContext context) {
    final colors = context.mk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MISS KARNATAKA 2027', style: context.mkEyebrow),
                const SizedBox(height: 4),
                Text('Namaskara, Ananya', style: context.mkText.headlineMedium),
              ],
            ),
          ),
          MKIconButton(
            icon: Icons.notifications_none_rounded,
            hasPing: true,
            onTap: () => MKToast.show(context, 'Notifications'),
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
                color: colors.violetSoft,
                child: Icon(Icons.person, size: 18, color: colors.violetDeep),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  HERO
  // ============================================================
  Widget _buildHero(BuildContext context) {
    final colors = context.mk;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: MKRadius.pebbleLg,
        child: SizedBox(
          height: 232,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                'https://images.unsplash.com/photo-1549488344-1f9b8d2bd1f3?q=80&w=900&auto=format&fit=crop',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(gradient: MKGradient.iridescent),
                ),
              ),
              // Scrim
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF100A28).withValues(alpha: 0.08),
                      const Color(0xFF100A28).withValues(alpha: 0.32),
                      const Color(0xFF100A28).withValues(alpha: 0.93),
                    ],
                    stops: const [0, 0.42, 1],
                  ),
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OFFICIAL PAGEANT EDITION',
                      style: context.mkText.labelSmall!.copyWith(
                        color: colors.champagne,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Your stage\nis ready.',
                      style: context.mkText.displaySmall!.copyWith(
                        color: Colors.white,
                        height: 1.02,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Registration Open · Free Entry · Closes 30 Dec',
                      style: context.mkText.bodySmall!.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    MKGoldButton(
                      label: 'Continue Application',
                      icon: Icons.arrow_forward_rounded,
                      onTap: () => MKToast.show(
                        context,
                        'Resuming application…',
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

  // ============================================================
  //  JOURNEY CARD
  // ============================================================
  Widget _buildJourneyCard(BuildContext context) {
    final colors = context.mk;
    return Transform.translate(
      offset: const Offset(0, -32),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: MKGlassCard(
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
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
                        backgroundColor: colors.violet.withValues(alpha: 0.14),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(colors.violet),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text('3/5', style: context.mkText.headlineSmall),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DRAFT IN PROGRESS', style: context.mkEyebrow),
                    const SizedBox(height: 2),
                    Text('Next: Portfolio',
                        style: context.mkText.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Upload your best editorial shots.',
                      style: context.mkText.bodySmall!.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.violetSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_forward_rounded,
                    size: 16, color: colors.violetDeep),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  REIGNING COURT
  // ============================================================
  Widget _buildReigningCourt(BuildContext context) {
    final colors = context.mk;
    final winners = [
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

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MKSectionHeader(
            eyebrow: 'THE REIGNING COURT',
            title: 'Titleholders',
          ),
          SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              physics: const BouncingScrollPhysics(),
              itemCount: winners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (_, i) {
                final (rank, year, img) = winners[i];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 92,
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.white, width: 1.5),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: colors.violet.withValues(alpha: 0.14),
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
                              Container(color: colors.lavender),
                        ),
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF140C32)
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$rank · $year',
                              style: context.mkText.labelSmall!.copyWith(
                                color: const Color(0xFFFFDF9E),
                                fontSize: 8,
                              ),
                            ),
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

  // ============================================================
  //  SEASON (EVENTS)
  // ============================================================
  Widget _buildSeasonSection(BuildContext context) {
    final live = _seasonEvents.firstWhere((e) => e.isLive,
        orElse: () => _seasonEvents.first);
    final upcoming = _seasonEvents.where((e) => e.id != live.id).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MKSectionHeader(
            eyebrow: 'THE CALENDAR',
            title: 'This Season',
            actionLabel: 'View All',
            onAction: () => MKToast.show(context, 'All events'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _LiveBroadcastCard(
              event: live,
              onTap: () => _openEvent(context, live),
            ),
          ),
          const SizedBox(height: 12),
          if (upcoming.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: upcoming
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _EventRow(
                            event: e,
                            onTap: () => _openEvent(context, e),
                          ),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  void _openEvent(BuildContext context, SeasonEvent event) {
    MKToast.show(
      context,
      '${event.title} · ${event.time}',
      tone: MKToastTone.info,
    );
  }

  // ============================================================
  //  SPONSORS & PARTNERS
  // ============================================================
  Widget _buildSponsorsSection(BuildContext context) {
    final title = _sponsors.firstWhere((s) => s.tier == 'title');
    final gold = _sponsors.where((s) => s.tier == 'gold').toList();
    final cat = _sponsors.where((s) => s.tier == 'category').toList();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MKSectionHeader(
            eyebrow: 'PATRONS & PARTNERS',
            title: 'Sponsors & Partners',
            actionLabel: 'Partner Inquiry',
            onAction: () => _openInquirySheet(context),
          ),
          // Title Partner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _TitlePartnerCard(
              sponsor: title,
              shimmerController: _shimmerController,
              onTap: () => _openSponsorSheet(context, title),
            ),
          ),
          const SizedBox(height: 14),

          // Gold partners
          if (gold.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('GOLD PARTNERS',
                  style: context.mkEyebrow.copyWith(color: context.mk.muted)),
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
                  onTap: () => _openSponsorSheet(context, gold[i]),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Category partners
          if (cat.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('CATEGORY PARTNERS',
                  style: context.mkEyebrow.copyWith(color: context.mk.muted)),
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
                  onTap: () => _openSponsorSheet(context, cat[i]),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Inquiry card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _InquiryCard(onTap: () => _openInquirySheet(context)),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  SHEETS & DIALOGS
  // ============================================================
  void _openSponsorSheet(BuildContext context, Sponsor sponsor) {
    final mkTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.4),
      builder: (_) => Theme(
        data: mkTheme,
        child: _SponsorSheet(sponsor: sponsor),
      ),
    );
  }

  void _openInquirySheet(BuildContext context) {
    final mkTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.4),
      builder: (_) => Theme(
        data: mkTheme,
        child: _InquirySheet(
          onSuccess: () {
            Navigator.pop(context);
            _showSuccessDialog(context);
          },
        ),
      ),
    );
  }

  void _showSuccessDialog(BuildContext context) {
    final mkTheme = Theme.of(context);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: context.mk.scrim.withValues(alpha: 0.4),
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (_, __, ___) => Theme(
        data: mkTheme,
        child: const MKDialog(
          icon: Icons.check_rounded,
          title: 'Inquiry received',
          message:
              'Thank you for your interest in partnering with Miss Karnataka 2027. Our partnerships team will reach out within 48 hours.',
          confetti: true,
        ),
      ),
      transitionBuilder: (_, anim, __, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(
            CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
          ),
          child: child,
        ),
      ),
    );
  }

  // ============================================================
  //  BOTTOM NAV
  // ============================================================
  Widget _buildBottomNav(BuildContext context) {
    final colors = context.mk;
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
              color: colors.white.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: colors.violet.withValues(alpha: 0.2),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: items.map((it) {
                final (icon, active) = it;
                return GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: active
                        ? BoxDecoration(
                            color: colors.ink,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: colors.ink.withValues(alpha: 0.3),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          )
                        : null,
                    child: Icon(
                      icon,
                      size: 19,
                      color: active ? colors.white : colors.muted,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  LIVE BROADCAST CARD
// ============================================================
class _LiveBroadcastCard extends StatelessWidget {
  final SeasonEvent event;
  final VoidCallback onTap;

  const _LiveBroadcastCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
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
                  errorBuilder: (_, __, ___) =>
                      Container(color: colors.violetDeep),
                )
              else
                Container(color: colors.violetDeep),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.transparent,
                      const Color(0xFF100A28).withValues(alpha: 0.9),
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
                    // LIVE badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF7B8E), MKColor.crimson],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: colors.crimson.withValues(alpha: 0.4),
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
                            style: context.mkText.labelSmall!.copyWith(
                              color: Colors.white,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: context.mkText.headlineSmall!.copyWith(
                            color: Colors.white,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${event.time} · ${event.venue}',
                          style: context.mkText.bodySmall!.copyWith(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.play_circle_fill_rounded,
                                  size: 13, color: Colors.white),
                              const SizedBox(width: 5),
                              Text(
                                'Watch Live',
                                style: context.mkText.labelLarge!.copyWith(
                                  fontSize: 10.5,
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

// ============================================================
//  EVENT ROW
// ============================================================
class _EventRow extends StatelessWidget {
  final SeasonEvent event;
  final VoidCallback onTap;

  const _EventRow({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: colors.violet.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Date block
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
                border: Border.all(color: colors.white, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: colors.violet.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    event.dateMonth,
                    style: context.mkText.labelSmall!.copyWith(
                      color: colors.violet,
                      fontSize: 8.5,
                    ),
                  ),
                  Text(event.dateDay,
                      style: context.mkText.headlineSmall!.copyWith(
                        fontSize: 20,
                        color: colors.ink,
                      )),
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
                    style: context.mkText.labelSmall!.copyWith(
                      color: colors.muted,
                      fontSize: 8.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mkText.titleSmall!.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${event.time} · ${event.venue}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mkText.bodySmall!.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 20, color: colors.faint),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  TITLE PARTNER CARD (Iridescent with shimmer)
// ============================================================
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
    final colors = context.mk;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: MKRadius.pebbleSm,
        child: Container(
          decoration: BoxDecoration(
            gradient: MKGradient.iridescent,
            boxShadow: [
              BoxShadow(
                color: colors.violet.withValues(alpha: 0.32),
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
                                  Colors.white.withValues(alpha: 0.32),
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
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.32)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.workspace_premium_rounded,
                                  size: 11, color: Color(0xFFFFDF9E)),
                              const SizedBox(width: 5),
                              Text(
                                'TITLE PRESENTING PARTNER',
                                style: context.mkText.labelSmall!.copyWith(
                                  color: const Color(0xFFFFDF9E),
                                  fontSize: 8,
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
                            color: Colors.white.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: const Icon(Icons.arrow_outward_rounded,
                              size: 13, color: Colors.white),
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
                          fontSize: 18,
                          borderRadius: 18,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sponsor.name,
                                style: context.mkText.headlineSmall!.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                sponsor.category,
                                style: context.mkText.bodySmall!.copyWith(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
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
                          horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.26)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded,
                              size: 13, color: Color(0xFFFFDF9E)),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              sponsor.offer,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.mkText.bodySmall!.copyWith(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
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

// ============================================================
//  PARTNER CARD
// ============================================================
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
    final colors = context.mk;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: compact ? 118 : 142,
        padding: EdgeInsets.all(compact ? 11 : 12),
        decoration: BoxDecoration(
          color: colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: colors.violet.withValues(alpha: 0.08),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.goldSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'GOLD',
                    style: context.mkText.labelSmall!.copyWith(
                      color: colors.goldText,
                      fontSize: 7.5,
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
                  fontSize: compact ? 11 : 13,
                  borderRadius: compact ? 10 : 13,
                ),
                const SizedBox(height: 7),
                Text(
                  sponsor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkText.titleSmall!.copyWith(fontSize: 11.5),
                ),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    sponsor.category,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.mkText.bodySmall!.copyWith(
                      fontSize: 9.5,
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

// ============================================================
//  LOGO ORB
// ============================================================
class _LogoOrb extends StatelessWidget {
  final String monogram;
  final int orbIndex;
  final double size;
  final double fontSize;
  final double borderRadius;

  const _LogoOrb({
    required this.monogram,
    required this.orbIndex,
    required this.size,
    required this.fontSize,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: _orbGradient(orbIndex),
        borderRadius: BorderRadius.circular(borderRadius),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.75), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: context.mk.violetDeep.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text(
          monogram,
          style: context.mkText.titleLarge!.copyWith(
            color: Colors.white,
            fontSize: fontSize,
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  INQUIRY CARD
// ============================================================
class _InquiryCard extends StatelessWidget {
  final VoidCallback onTap;
  const _InquiryCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.violet.withValues(alpha: 0.12),
            colors.cyan.withValues(alpha: 0.14),
            colors.blush.withValues(alpha: 0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: colors.violet.withValues(alpha: 0.1),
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
              color: colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: colors.violet.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(Icons.handshake_outlined,
                size: 18, color: colors.violetDeep),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Interested in partnering?',
                  style: context.mkText.titleSmall!.copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: 2),
                Text(
                  'Reach 248+ contestants and a statewide audience.',
                  style: context.mkText.bodySmall!.copyWith(
                    fontSize: 10,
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
                gradient: MKGradient.violet,
                borderRadius: BorderRadius.circular(999),
                boxShadow: MKShadow.medium,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Get in touch',
                    style: context.mkText.labelLarge!.copyWith(
                      fontSize: 10.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 12, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  SPONSOR DETAIL SHEET
// ============================================================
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
    setState(() => _copied = true);
    if (mounted) {
      MKToast.show(context, 'Offer code ${widget.sponsor.code} copied');
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (mounted) setState(() => _copied = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    final s = widget.sponsor;

    return MKSheetScaffold(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top: orb + heading + close
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LogoOrb(
                  monogram: s.monogram,
                  orbIndex: s.orbIndex,
                  size: 64,
                  fontSize: 22,
                  borderRadius: 20,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.violetSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          s.tierLabel.toUpperCase(),
                          style: context.mkText.labelSmall!.copyWith(
                            color: colors.violetDeep,
                            fontSize: 8.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(s.name, style: context.mkText.headlineMedium),
                      const SizedBox(height: 2),
                      Text(
                        s.category,
                        style: context.mkText.bodySmall!.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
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
                      color: colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.line),
                    ),
                    child:
                        Icon(Icons.close_rounded, size: 15, color: colors.ink2),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Text(
              s.story,
              style: context.mkText.bodyMedium!.copyWith(height: 1.55),
            ),
            const SizedBox(height: 14),

            // Offer box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.violet.withValues(alpha: 0.1),
                    colors.cyan.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.white, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'CONTESTANT PERK',
                        style: context.mkText.labelSmall!.copyWith(
                          color: colors.violetDeep,
                          fontSize: 8.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Miss Karnataka 2027',
                        style: context.mkText.labelSmall!.copyWith(
                          color: colors.muted,
                          fontSize: 8.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.offer,
                    style: context.mkText.titleMedium!.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colors.violet.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            s.code,
                            textAlign: TextAlign.center,
                            style: context.mkText.titleSmall!.copyWith(
                              color: colors.violetDeep,
                              letterSpacing: 1.0,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _copyCode,
                        child: AnimatedContainer(
                          duration: MKMotion.fast,
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: _copied ? colors.emerald : colors.violetDeep,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    colors.violetDeep.withValues(alpha: 0.22),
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
                                style: context.mkText.labelLarge!.copyWith(
                                  fontSize: 10.5,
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
                      Icon(Icons.info_outline_rounded,
                          size: 11, color: colors.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Show this code at the partner counter during the 2027 edition.',
                          style: context.mkText.bodySmall!.copyWith(
                            fontSize: 9.5,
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

            // Action row
            Row(
              children: [
                Expanded(
                  child: MKGhostButton(
                    label: 'Close',
                    fullWidth: true,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MKPrimaryButton(
                    label: _copied ? 'Copied' : 'Copy offer code',
                    icon: _copied
                        ? Icons.check_rounded
                        : Icons.local_offer_outlined,
                    fullWidth: true,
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

// ============================================================
//  PARTNER INQUIRY SHEET
// ============================================================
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
      MKToast.show(
        context,
        'Please complete the required fields',
        tone: MKToastTone.warn,
      );
      return;
    }
    setState(() => _submitting = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.onSuccess();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;

    return MKSheetScaffold(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PARTNER WITH US', style: context.mkEyebrow),
                      const SizedBox(height: 3),
                      Text('Partner Inquiry',
                          style: context.mkText.headlineMedium),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.line),
                    ),
                    child:
                        Icon(Icons.close_rounded, size: 15, color: colors.ink2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Tell us about your brand and the partnership you have in mind for Miss Karnataka 2027.',
              style: context.mkText.bodySmall!.copyWith(height: 1.45),
            ),
            const SizedBox(height: 14),
            MKField(
              label: 'BRAND / COMPANY NAME *',
              hint: 'e.g., Luxe Beauty India',
              controller: _brandCtrl,
              invalid: _invalidBrand,
              onChanged: (_) => setState(() => _invalidBrand = false),
            ),
            const SizedBox(height: 10),
            MKField(
              label: 'CONTACT PERSON *',
              hint: 'Full name',
              controller: _nameCtrl,
              invalid: _invalidName,
              onChanged: (_) => setState(() => _invalidName = false),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: MKField(
                    label: 'EMAIL *',
                    hint: 'name@brand.com',
                    controller: _emailCtrl,
                    invalid: _invalidEmail,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (_) => setState(() => _invalidEmail = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MKField(
                    label: 'PHONE',
                    hint: '+91 98765 43210',
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _DropdownField(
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
            MKPrimaryButton(
              label: _submitting ? 'Submitting…' : 'Submit inquiry',
              icon: _submitting ? null : Icons.send_rounded,
              fullWidth: true,
              loading: _submitting,
              onTap: _submitting ? null : _submit,
            ),
            const SizedBox(height: 10),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 11, color: colors.muted),
                  const SizedBox(width: 5),
                  Text(
                    'Your details are shared only with the partnerships team.',
                    style: context.mkText.bodySmall!.copyWith(fontSize: 9.5),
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

// ============================================================
//  DROPDOWN FIELD
// ============================================================
class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.mkText.labelSmall!.copyWith(color: colors.muted),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: colors.violet.withValues(alpha: 0.16), width: 1.5),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: colors.muted),
              style: context.mkText.bodyMedium!.copyWith(
                fontSize: 12.5,
                color: colors.ink,
              ),
              dropdownColor: colors.white,
              borderRadius: BorderRadius.circular(14),
              items: options
                  .map((o) => DropdownMenuItem(
                        value: o,
                        child: Text(o),
                      ))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  ORB GRADIENTS
// ============================================================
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
