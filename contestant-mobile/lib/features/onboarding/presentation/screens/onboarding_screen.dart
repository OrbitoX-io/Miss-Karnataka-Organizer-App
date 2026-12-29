import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_floating_background.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

class _IntroPageData {
  const _IntroPageData({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.badge,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final String badge;
}

/// Editorial Pastel Couture onboarding carousel introducing Miss Karnataka,
/// portfolio/KYC verification, and live season passes.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _entryController;

  int _currentPage = 0;
  double _pageOffset = 0.0;
  bool _animationsStarted = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _pageController.addListener(_onScroll);

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entryController.value = 1.0;
      _animationsStarted = true;
    } else if (!_animationsStarted) {
      _animationsStarted = true;
      _entryController.forward();
    }
  }

  void _onScroll() {
    if (!_pageController.hasClients) return;
    setState(() => _pageOffset = _pageController.page ?? 0.0);
  }

  @override
  void dispose() {
    _pageController.removeListener(_onScroll);
    _pageController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _completeAndNavigate(String path) async {
    await ref.read(secureStorageProvider).setOnboardingSeen();
    if (mounted) context.go(path);
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeAndNavigate(RoutePaths.auth);
    }
  }

  void _skipToEnd() {
    HapticFeedback.lightImpact();
    _pageController.animateToPage(
      2,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final homeData = ref.watch(homeViewModelProvider).dataOrNull;
    final edition = homeData?.selectedEdition;
    final nextSchedule =
        homeData?.homeFeed.upcomingSchedules.isNotEmpty == true
            ? homeData!.homeFeed.upcomingSchedules.first
            : null;
    final freeEntry = (edition?.activeFee?.totalAmountPaise ?? 0) == 0;
    final pages = [
      _IntroPageData(
        eyebrow: (edition?.title ?? 'MISS KARNATAKA 2027').toUpperCase(),
        title: 'Enter the\nReigning World.',
        subtitle:
            "Step onto Karnataka's most prestigious stage. Where grace, presence, and ambition meet editorial elegance.",
        badge: freeEntry
            ? 'REGISTRATION OPEN · FREE ENTRY'
            : 'REGISTRATION OPEN · OFFICIAL ENTRY',
      ),
      const _IntroPageData(
        eyebrow: 'YOUR PERSONAL ATELIER',
        title: 'Curate Your\nPortfolio & KYC.',
        subtitle:
            'Upload 4 approved editorial frames, verify your identity vault, and track every review milestone in real time.',
        badge: 'VERIFIED IN 4 STAGES',
      ),
      const _IntroPageData(
        eyebrow: 'THE SEASON AWAITS',
        title: 'Live Stage,\nAuditions & Court.',
        subtitle:
            'Watch masterclasses in-app, reserve your entry pass, and follow every official dispatch as the crown nears.',
        badge: 'LIVE STAGE & PASSES',
      ),
    ];

    final isLast = _currentPage == pages.length - 1;

    return Scaffold(
      backgroundColor: MkColors.canvas,
      body: Stack(
        children: [
          _buildAurora(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(),
                    itemCount: pages.length,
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
                          child: _buildPageCard(
                            index,
                            pages[index],
                            editionLabel: edition?.editionLabel ?? '2027 EDITION',
                            scheduleTitle: nextSchedule?.title,
                            scheduleSubtitle: nextSchedule == null
                                ? null
                                : '${nextSchedule.venueDetails ?? 'Karnataka Stage'} · ${DateFormat('d MMM • h:mm a').format(nextSchedule.startsAt.toLocal())}',
                          ),
                        ),
                      );
                    },
                  ),
                ),
                _buildBottomDock(isLast, pages.length),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const List<List<Color>> _slideBlobColors = [
    [Color(0xFFC8D6FF), Color(0xFFF3D9FF)],
    [Color(0xFFD5E1FF), Color(0xFFE6D4FF)],
    [Color(0xFFE2D4FF), Color(0xFFCBE0FF)],
  ];

  Widget _buildAurora() {
    return MkFloatingBackground(
      blobColors: _slideBlobColors[_currentPage.clamp(0, _slideBlobColors.length - 1)],
    );
  }

  Widget _buildTopBar() {
    return FadeTransition(
      opacity: _entryController,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: MkColors.primaryInk,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.primaryInk.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: MkColors.champagne,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MISS KARNATAKA',
                      style: MkTypography.label.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: MkColors.primaryInk,
                        letterSpacing: 1.6,
                      ),
                    ),
                    Text(
                      'Contestant Atelier',
                      style: MkTypography.caption.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: MkColors.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (_currentPage < 2)
              MkPressScale(
                onTap: _skipToEnd,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: MkColors.pureWhite.withValues(alpha: 0.82),
                    borderRadius: MkRadii.pillAll,
                    border: Border.all(color: MkColors.pureWhite, width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.softViolet.withValues(alpha: 0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    'Skip',
                    style: MkTypography.label.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: MkColors.royalViolet,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageCard(
    int index,
    _IntroPageData data, {
    required String editionLabel,
    String? scheduleTitle,
    String? scheduleSubtitle,
  }) {
    const pebbleRadius = BorderRadius.only(
      topLeft: Radius.circular(42),
      topRight: Radius.circular(14),
      bottomLeft: Radius.circular(14),
      bottomRight: Radius.circular(42),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: ClipRRect(
        borderRadius: pebbleRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: MkColors.pureWhite.withValues(alpha: 0.84),
              borderRadius: pebbleRadius,
              border: Border.all(color: MkColors.pureWhite, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: MkColors.softViolet.withValues(alpha: 0.14),
                  blurRadius: 36,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  flex: 11,
                  child: _buildVisualForPage(
                    index,
                    editionLabel: editionLabel,
                    scheduleTitle: scheduleTitle,
                    scheduleSubtitle: scheduleSubtitle,
                  ),
                ),
                Expanded(
                  flex: 9,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MkColors.pearlLavender
                                        .withValues(alpha: 0.35),
                                    borderRadius: MkRadii.pillAll,
                                  ),
                                  child: Text(
                                    data.badge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MkTypography.label.copyWith(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      color: MkColors.royalViolet,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '0${index + 1} / 03',
                                style: MkTypography.label.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: MkColors.champagne,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            data.eyebrow,
                            style: MkTypography.eyebrow.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 2.0,
                              color: MkColors.softViolet,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            data.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.serifDisplayFont(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: MkColors.primaryInk,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            data.subtitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.body.copyWith(
                              fontSize: 13,
                              color: MkColors.secondaryInk,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildVisualForPage(
    int index, {
    required String editionLabel,
    String? scheduleTitle,
    String? scheduleSubtitle,
  }) {
    switch (index) {
      case 0:
        return _buildPage0Visual(editionLabel);
      case 1:
        return _buildPage1Visual();
      default:
        return _buildPage2Visual(scheduleTitle, scheduleSubtitle);
    }
  }

  Widget _buildPage0Visual(String editionLabel) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/hero_edition.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [MkColors.primaryInk, MkColors.royalViolet],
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
                MkColors.primaryInk.withValues(alpha: 0.78),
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
                  color: MkColors.pureWhite.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: MkColors.pureWhite.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: MkColors.champagne,
                      size: 12,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      editionLabel.toUpperCase(),
                      style: MkTypography.label.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: MkColors.pureWhite,
                        letterSpacing: 1.0,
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
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _glassBadge(Icons.verified_rounded, 'Official Entry'),
              _glassBadge(Icons.videocam_rounded, 'Live Auditions'),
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
            color: MkColors.pureWhite.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: MkColors.pureWhite.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: MkColors.champagne, size: 13),
              const SizedBox(width: 5),
              Text(
                label,
                style: MkTypography.label.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: MkColors.pureWhite,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage1Visual() {
    return Container(
      color: MkColors.canvas.withValues(alpha: 0.5),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MkColors.primaryInk,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: MkColors.primaryInk.withValues(alpha: 0.22),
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
                          'APPLICATION\nSTRENGTH',
                          style: MkTypography.label.copyWith(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: MkColors.champagne,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                              flex: 2,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '4 Steps',
                                  style: MkTypography.serifDisplayFont(
                                    fontSize: 24,
                                    color: MkColors.pureWhite,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(100),
                                child: LinearProgressIndicator(
                                  value: 0.85,
                                  minHeight: 6,
                                  backgroundColor: MkColors.pureWhite
                                      .withValues(alpha: 0.15),
                                  valueColor: const AlwaysStoppedAnimation(
                                    MkColors.champagne,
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MkColors.successPale,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: MkColors.success.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          color: MkColors.success,
                          size: 24,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'KYC\nVault',
                          textAlign: TextAlign.center,
                          style: MkTypography.label.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: MkColors.success,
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
          Expanded(
            child: Row(
              children: [
                _miniAssetPhoto('assets/images/winner_portrait_1.jpg'),
                const SizedBox(width: 8),
                _miniAssetPhoto('assets/images/winner_portrait_2.jpg'),
                const SizedBox(width: 8),
                _miniAssetPhoto('assets/images/event_audition.jpg'),
                const SizedBox(width: 8),
                _miniAssetPhoto('assets/images/hero_edition.jpg'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniAssetPhoto(String assetPath) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Container(color: MkColors.pearlLavender),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: MkColors.success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: MkColors.pureWhite,
                  size: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage2Visual(String? scheduleTitle, String? scheduleSubtitle) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/event_gala.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: MkColors.primaryInk),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MkColors.primaryInk.withValues(alpha: 0.2),
                MkColors.primaryInk.withValues(alpha: 0.85),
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
              color: MkColors.liveCoral,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: MkColors.pureWhite,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'LIVE STAGE',
                  style: MkTypography.label.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: MkColors.pureWhite,
                    letterSpacing: 1.0,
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
                  color: MkColors.pureWhite.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: MkColors.pureWhite.withValues(alpha: 0.32),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: MkColors.champagne,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            scheduleTitle ?? 'Reigning Court & Auditions',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.bodyMedium.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: MkColors.pureWhite,
                            ),
                          ),
                          Text(
                            scheduleSubtitle ??
                                'Official stage passes & schedules',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.caption.copyWith(
                              fontSize: 11,
                              color: MkColors.pureWhite.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: MkColors.pureWhite,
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

  Widget _buildBottomDock(bool isLast, int pageCount) {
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
            color: MkColors.pureWhite.withValues(alpha: 0.86),
            border: Border(
              top: BorderSide(
                color: MkColors.pureWhite.withValues(alpha: 0.9),
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: MkColors.softViolet.withValues(alpha: 0.10),
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pageCount, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? MkColors.softViolet : MkColors.border,
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color:
                                    MkColors.softViolet.withValues(alpha: 0.35),
                                blurRadius: 8,
                              ),
                            ]
                          : [],
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              MkPressScale(
                onTap: _nextPage,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  height: 56,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isLast ? MkColors.champagne : MkColors.primaryInk,
                    borderRadius: MkRadii.pillAll,
                    boxShadow: [
                      BoxShadow(
                        color: (isLast
                                ? MkColors.champagne
                                : MkColors.primaryInk)
                            .withValues(alpha: 0.34),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      isLast ? 'Begin Your Journey' : 'Continue',
                      style: MkTypography.label.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color:
                            isLast ? MkColors.primaryInk : MkColors.pureWhite,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MkPressScale(
                    onTap: () => _completeAndNavigate(RoutePaths.auth),
                    child: Text(
                      'Sign In',
                      style: MkTypography.label.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: MkColors.royalViolet,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '•',
                      style: MkTypography.body.copyWith(
                        fontSize: 13,
                        color: MkColors.secondaryInk.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  MkPressScale(
                    onTap: () => _completeAndNavigate(RoutePaths.home),
                    child: Text(
                      'Explore as Guest',
                      style: MkTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: MkColors.secondaryInk,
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
