import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/authentication/auth_session.dart';
import '../../../../core/authentication/session_sync.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_public_image.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/state/async_state.dart';
import '../../../../core/theme/mk_context.dart';
import '../../../../core/theme/mk_overlays.dart';
import '../../../../core/theme/mk_theme.dart';
import '../../../../core/theme/mk_tokens.dart';
import '../../../../core/theme/mk_widgets.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../notifications/presentation/view_models/notifications_view_model.dart';
import '../../../payments/presentation/view_models/payments_view_model.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';
import '../../../videos/presentation/widgets/mk_youtube_thumbnail.dart';
import '../view_models/home_view_model.dart';
import '../widgets/application_action_card.dart';
import '../widgets/edition_showcase.dart';
import '../widgets/get_in_touch_card.dart';
import '../widgets/home_header.dart';
import '../widgets/home_loading_state.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeHome());
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    _scrollOffset.value = _scrollController.offset;
  }

  Future<void> _initializeHome() async {
    final homeState = ref.read(homeViewModelProvider);
    if (homeState is InitialState<HomeDashboardData> ||
        homeState is RecoverableErrorState<HomeDashboardData>) {
      await ref.read(homeViewModelProvider.notifier).load();
    }
    await _syncDependentProviders();
  }

  Future<void> _refreshAll({String? preferredEventId}) async {
    await ref
        .read(homeViewModelProvider.notifier)
        .load(preferredEventId: preferredEventId);
    await _syncDependentProviders();
  }

  Future<void> _syncDependentProviders() async {
    final selectedEdition =
        ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final eventId = selectedEdition?.id;
    final isAuth = ref.read(authProvider).isAuthenticated;
    final notifVm = ref.read(notificationsViewModelProvider.notifier);
    if (isAuth) {
      await notifVm.syncFromServer();
    }

    if (eventId == null) return;

    await ref.read(applicationViewModelProvider.notifier).loadForEvent(
          eventId,
          isAuthenticated: isAuth,
          activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
        );
    final journey = ref.read(applicationViewModelProvider).dataOrNull?.journey;
    await notifVm.syncFromJourney(journey);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (prev, next) {
      final authChanged = prev?.isAuthenticated != next.isAuthenticated ||
          SessionSyncCoordinator.didSwitchAccount(prev, next);
      if (authChanged) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_syncDependentProviders());
          }
        });
      }
    });

    ref.listen<String?>(selectedEditionIdProvider, (prevEventId, nextEventId) {
      if (nextEventId != null && nextEventId != prevEventId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_syncDependentProviders());
          }
        });
      }
    });

    final homeState = ref.watch(homeViewModelProvider);
    final auth = ref.watch(authProvider);
    final appState = ref.watch(applicationViewModelProvider);
    final payData = ref.watch(paymentsViewModelProvider).dataOrNull;
    final unreadCount = ref.watch(
      notificationsViewModelProvider.select((s) => s.unreadCount),
    );

    return Theme(
      data: MKTheme.light(),
      child: Builder(
        builder: (context) {
          final c = context.mk;

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: c.mist,
              body: switch (homeState) {
                InitialState() || LoadingState() => const HomeLoadingState(),
                EmptyState(:final title, :final message) => MKAurora(
                    animate: false,
                    child: SafeArea(
                      bottom: false,
                      child: Center(
                        child: MKEmptyState(
                          icon: title.toLowerCase().contains('maintenance')
                              ? Icons.build_circle_outlined
                              : Icons.event_busy_outlined,
                          title: title,
                          message: message,
                          actionLabel: 'Refresh',
                          onAction: () => _refreshAll(),
                        ),
                      ),
                    ),
                  ),
                FatalErrorState(:final error) => MKAurora(
                    animate: false,
                    child: SafeArea(
                      bottom: false,
                      child: HomeErrorView(
                        title: 'Service Unavailable',
                        message: error.message,
                        requestId: error.requestId,
                        errorCode: error.code,
                        onViewIssues: () => context.push(RoutePaths.issues),
                        onSignIn: !auth.isAuthenticated
                            ? () => context.push(RoutePaths.auth)
                            : null,
                        isFatal: true,
                      ),
                    ),
                  ),
                RecoverableErrorState(:final error, :final previousData)
                    when previousData == null =>
                  MKAurora(
                    animate: false,
                    child: SafeArea(
                      bottom: false,
                      child: HomeErrorView(
                        title: 'Could Not Load Editions',
                        message: error.message,
                        requestId: error.requestId,
                        errorCode: error.code,
                        onViewIssues: () => context.push(RoutePaths.issues),
                        onSignIn: !auth.isAuthenticated
                            ? () => context.push(RoutePaths.auth)
                            : null,
                        onRetry: _initializeHome,
                      ),
                    ),
                  ),
                _ => _buildLoadedContent(
                    context,
                    data: homeState.dataOrNull!,
                    isAuthenticated: auth.isAuthenticated,
                    authDisplayName: auth.displayName,
                    appData: appState.dataOrNull,
                    appErrorMessage: appState is RecoverableErrorState
                        ? (appState as RecoverableErrorState).error.message
                        : null,
                    authoritativeFeePaise: payData?.authoritativeAmountPaise,
                    unreadCount: unreadCount,
                    offlineMessage:
                        homeState is RecoverableErrorState<HomeDashboardData>
                            ? homeState.error.message
                            : null,
                  ),
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadedContent(
    BuildContext context, {
    required HomeDashboardData data,
    required bool isAuthenticated,
    String? authDisplayName,
    ApplicationDashboardData? appData,
    String? appErrorMessage,
    int? authoritativeFeePaise,
    required int unreadCount,
    String? offlineMessage,
  }) {
    final c = context.mk;
    final edition = data.selectedEdition;
    final application = appData?.application;
    final checklist = appData?.checklist;
    final repo = ref.read(publicDiscoveryRepositoryProvider);
    final resolvedName = _firstNonEmpty([
      application?.preferredDisplayName,
      application?.fullName,
      authDisplayName,
    ]);
    final coverAssetId = data.homeFeed.upcomingSchedules
        .map((s) => s.bannerAssetId)
        .whereType<String>()
        .where((id) => id.trim().isNotEmpty)
        .firstOrNull;

    void handleRoute(String routePath) {
      if (routePath == RoutePaths.journey ||
          routePath == RoutePaths.events ||
          routePath == RoutePaths.videos ||
          routePath == RoutePaths.profile) {
        context.go(routePath);
      } else {
        context.push(routePath);
      }
    }

    final statusSpec = ContestantStatusBand.resolveHomeStatusSpec(
      edition: edition,
      isAuthenticated: isAuthenticated,
      application: application,
      checklist: checklist,
      authoritativeFeePaise: authoritativeFeePaise,
      applicationErrorMessage: appErrorMessage,
      onNavigateRoute: handleRoute,
      onRetryApplication: _syncDependentProviders,
    );
    final topInset = MediaQuery.paddingOf(context).top;

    return MKAurora(
      animate: false,
      child: Column(
        children: [
          if (offlineMessage != null)
            SafeArea(
              bottom: false,
              child: MkOfflineBanner(
                message: offlineMessage,
                onRetry: () => _refreshAll(preferredEventId: edition.id),
              ),
            ),
          Expanded(
            child: RefreshIndicator.adaptive(
              color: c.violet,
              backgroundColor: c.surface,
              onRefresh: () => _refreshAll(preferredEventId: edition.id),
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: MkBreakpoints.maxContentWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        MkSpacing.screenPadding.left,
                        offlineMessage != null ? 10 : topInset + 10,
                        MkSpacing.screenPadding.right,
                        MkPageScroll.floatingNavClearance(context),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Pastel Couture Header
                          MkStaggeredEntrance(
                            index: 0,
                            child: HomeMastheadHeader(
                              isAuthenticated: isAuthenticated,
                              contestantName: resolvedName,
                              unreadNotifications: unreadCount,
                              onDark: false,
                              onNotificationsTap: () =>
                                  context.push(RoutePaths.notifications),
                              onProfileTap: () => isAuthenticated
                                  ? context.go(RoutePaths.profile)
                                  : context.push(RoutePaths.auth),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 2. Signature Pebble Edition Hero + Gold CTA
                          MkStaggeredEntrance(
                            index: 1,
                            child: EditionCoverHero(
                              edition: edition,
                              editions: data.editions,
                              repo: repo,
                              heroBannerAssetId: coverAssetId,
                              scrollOffsetNotifier: _scrollOffset,
                              ctaLabel: statusSpec.ctaLabel,
                              onCtaTap: statusSpec.onPressed,
                              onSelectEdition: (id) => ref
                                  .read(homeViewModelProvider.notifier)
                                  .selectEdition(id),
                            ),
                          ),

                          // 3. Overlapping Frosted Journey Bento Card
                          Transform.translate(
                            offset: const Offset(0, -28),
                            child: MkStaggeredEntrance(
                              index: 2,
                              child: ContestantStatusBand(
                                edition: edition,
                                isAuthenticated: isAuthenticated,
                                application: application,
                                checklist: checklist,
                                authoritativeFeePaise: authoritativeFeePaise,
                                applicationErrorMessage: appErrorMessage,
                                onNavigateRoute: handleRoute,
                                onRetryApplication: _syncDependentProviders,
                              ),
                            ),
                          ),

                          // 4. The Reigning Court (Winners)
                          MkStaggeredEntrance(
                            index: 3,
                            child: _ReigningCourtSection(
                              winners: data.winners,
                              editionLabel: edition.editionLabel,
                              repo: repo,
                              onWinnerTap: (winner) => _openWinnerSheet(
                                context,
                                winner,
                                edition.editionLabel,
                                repo,
                              ),
                              onViewCourt: () => context.push(
                                '${RoutePaths.seasonHub}?tab=court',
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 5. The Season (Live Broadcast + Upcoming Events)
                          MkStaggeredEntrance(
                            index: 4,
                            child: _HomeSeasonSection(
                              broadcast: data.homeFeed.broadcast,
                              schedules: data.homeFeed.upcomingSchedules,
                              editionLabel: edition.editionLabel,
                              onViewAll: () =>
                                  context.push(RoutePaths.seasonHub),
                              onBroadcastTap: () =>
                                  context.push(RoutePaths.live),
                              onEventTap: (schedule) => context.push(
                                RoutePaths.eventDetailPath(schedule.id),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // 6. Tiered Sponsors & Partners Showcase
                          MkStaggeredEntrance(
                            index: 5,
                            child: _HomeSponsorsSection(
                              sponsors: data.homeFeed.sponsors,
                              repo: repo,
                              onViewAll: () => context.push(
                                '${RoutePaths.seasonHub}?tab=partners',
                              ),
                              onSponsorTap: (sponsor) => _openSponsorSheet(
                                context,
                                sponsor,
                                repo,
                                () => _openInquirySheet(
                                  context,
                                  edition.id,
                                  repo,
                                ),
                              ),
                              onPartnerInquiry: () => _openInquirySheet(
                                context,
                                edition.id,
                                repo,
                              ),
                            ),
                          ),

                          // 7. Official Dispatches (Announcements)
                          if (data.homeFeed.announcements.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            MkStaggeredEntrance(
                              index: 6,
                              child: _HomeAnnouncementsSection(
                                announcements: data.homeFeed.announcements,
                                onTap: (item) =>
                                    _openAnnouncementSheet(context, item),
                              ),
                            ),
                          ],

                          // 8. Official Get in Touch Contact Desk
                          // const SizedBox(height: 24),
                          // MkStaggeredEntrance(
                          //   index: 6,
                          //   child: GetInTouchCard(
                          //     supportConfig: edition.supportConfig,
                          //   ),
                          // ),

                          // 9. Footer Credit
                          const SizedBox(height: 28),
                          MkStaggeredEntrance(
                            index: 6,
                            child: Center(
                              child: Text(
                                'POWERED BY HTCL TECHNOLOGIES',
                                textAlign: TextAlign.center,
                                style: context.mkText.labelSmall!.copyWith(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.6,
                                  color: c.muted.withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openWinnerSheet(
    BuildContext context,
    WinnerItem winner,
    String editionLabel,
    PublicDiscoveryRepository repo,
  ) {
    final mkTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.42),
      builder: (_) => Theme(
        data: mkTheme,
        child: _WinnerDetailSheet(
          winner: winner,
          editionLabel: editionLabel,
          repo: repo,
        ),
      ),
    );
  }

  void _openSponsorSheet(
    BuildContext context,
    SponsorItem sponsor,
    PublicDiscoveryRepository repo,
    VoidCallback onPartnerInquiry,
  ) {
    final mkTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.42),
      builder: (sheetCtx) => Theme(
        data: mkTheme,
        child: _SponsorDetailSheet(
          sponsor: sponsor,
          repo: repo,
          onPartnerInquiry: () {
            Navigator.of(sheetCtx).pop();
            onPartnerInquiry();
          },
        ),
      ),
    );
  }

  void _openInquirySheet(
    BuildContext context,
    String eventId,
    PublicDiscoveryRepository repo,
  ) {
    final mkTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.42),
      builder: (sheetCtx) => Theme(
        data: mkTheme,
        child: _PartnerInquirySheet(
          eventId: eventId,
          repo: repo,
          onSuccess: () {
            Navigator.of(sheetCtx).pop();
            if (mounted) {
              _showInquirySuccessDialog(context, mkTheme);
            }
          },
        ),
      ),
    );
  }

  void _showInquirySuccessDialog(BuildContext context, ThemeData mkTheme) {
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: mkTheme.colorScheme.scrim.withValues(alpha: 0.42),
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (_, __, ___) => Theme(
        data: mkTheme,
        child: const MKDialog(
          icon: Icons.check_rounded,
          title: 'Inquiry received',
          message:
              'Thank you for your interest in partnering with Miss Karnataka. Our partnerships team will reach out shortly.',
          confetti: true,
        ),
      ),
      transitionBuilder: (_, anim, __, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(
            CurvedAnimation(parent: anim, curve: MKMotion.curveBack),
          ),
          child: child,
        ),
      ),
    );
  }

  void _openAnnouncementSheet(BuildContext context, PublicContentItem item) {
    final mkTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.42),
      builder: (_) => Theme(
        data: mkTheme,
        child: _AnnouncementSheet(item: item),
      ),
    );
  }

  String? _firstNonEmpty(List<String?> candidates) {
    for (final candidate in candidates) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate.trim();
      }
    }
    return null;
  }
}

// ============================================================
//  PAST TITLEHOLDERS (LEGACY TIMELINE & REIGNING COURT)
// ============================================================
String _extractWinnerYear(String title, [String? fallback]) {
  return RegExp(r'\b(19|20)\d{2}\b').firstMatch(title)?.group(0) ??
      (fallback != null
          ? RegExp(r'\b(19|20)\d{2}\b').firstMatch(fallback)?.group(0)
          : null) ??
      '';
}

({String label, bool isNational})? _resolveWinnerCrownBadge(
  WinnerItem winner, {
  required int? latestStateYear,
}) {
  final lower = winner.title.toLowerCase();
  if (lower.contains('world') || lower.contains('national')) {
    return (label: 'NATIONAL CROWN', isNational: true);
  }
  final yr = int.tryParse(_extractWinnerYear(winner.title));
  if (latestStateYear != null && yr == latestStateYear) {
    return (label: 'CROWNED', isNational: false);
  }
  return null;
}

int? _findLatestStateWinnerYear(List<WinnerItem> winners) {
  int? maxYear;
  for (final w in winners) {
    final lower = w.title.toLowerCase();
    if (lower.contains('world') || lower.contains('national')) continue;
    final yr = int.tryParse(_extractWinnerYear(w.title));
    if (yr != null && (maxYear == null || yr > maxYear)) {
      maxYear = yr;
    }
  }
  return maxYear;
}

class _ReigningCourtSection extends StatefulWidget {
  const _ReigningCourtSection({
    required this.winners,
    required this.editionLabel,
    required this.repo,
    required this.onWinnerTap,
    required this.onViewCourt,
  });

  final List<WinnerItem> winners;
  final String editionLabel;
  final PublicDiscoveryRepository repo;
  final ValueChanged<WinnerItem> onWinnerTap;
  final VoidCallback onViewCourt;

  @override
  State<_ReigningCourtSection> createState() => _ReigningCourtSectionState();
}

class _ReigningCourtSectionState extends State<_ReigningCourtSection> {
  static const double _cardWidth = 196;
  static const double _cardGap = 14;

  final ScrollController _railController = ScrollController();
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _railController.addListener(_onRailScroll);
  }

  @override
  void dispose() {
    _railController
      ..removeListener(_onRailScroll)
      ..dispose();
    super.dispose();
  }

  void _onRailScroll() {
    if (!_railController.hasClients || widget.winners.isEmpty) return;
    final idx = (_railController.offset / (_cardWidth + _cardGap))
        .round()
        .clamp(0, widget.winners.length - 1);
    if (idx != _activeIndex && mounted) {
      setState(() => _activeIndex = idx);
    }
  }

  void _jumpToWinner(int index) {
    setState(() => _activeIndex = index);
    if (!_railController.hasClients) return;
    final target = (index * (_cardWidth + _cardGap))
        .clamp(0.0, _railController.position.maxScrollExtent);
    _railController.animateTo(
      target,
      duration: MKMotion.slow,
      curve: MKMotion.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final winners = List<WinnerItem>.from(widget.winners)
      ..sort((a, b) {
        final yearA = int.tryParse(_extractWinnerYear(a.title)) ?? -1;
        final yearB = int.tryParse(_extractWinnerYear(b.title)) ?? -1;
        if (yearA != yearB) return yearB.compareTo(yearA);
        return a.placement.compareTo(b.placement);
      });
    final latestStateYear = _findLatestStateWinnerYear(winners);
    final years = winners
        .map((w) => int.tryParse(_extractWinnerYear(w.title)))
        .whereType<int>()
        .toList()
      ..sort();
    final eyebrow = years.length >= 2 && years.first != years.last
        ? 'PAST TITLEHOLDERS · ${years.first}–${years.last}'
        : 'PAST TITLEHOLDERS';
    final clampedActive =
        winners.isEmpty ? 0 : _activeIndex.clamp(0, winners.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MKSectionHeader(
          eyebrow: eyebrow,
          title: 'Karnataka on the national stage',
          actionLabel: winners.isNotEmpty ? 'Season Hub' : null,
          onAction: winners.isNotEmpty ? widget.onViewCourt : null,
          padding: const EdgeInsets.only(bottom: 6),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'The women who carried Karnataka forward from national title-winners to the reigning state queen.',
            style: context.mkText.bodySmall!.copyWith(
              fontSize: 11.5,
              height: 1.45,
            ),
          ),
        ),
        if (winners.isEmpty)
          MKGlassCard(
            borderRadius: BorderRadius.circular(20),
            padding: const EdgeInsets.all(16),
            onTap: widget.onViewCourt,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: MKGradient.gold,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: MKShadow.gold,
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFF2E1B04),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Titleholders announced soon',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.mkText.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Official winners & court honours will appear here once published.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.mkText.bodySmall!.copyWith(
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, size: 20, color: c.faint),
              ],
            ),
          )
        else ...[
          // Interactive legacy year timeline pills
          // if (winners.length > 1)
          //   Padding(
          //     padding: const EdgeInsets.only(bottom: 12),
          //     child: SizedBox(
          //       height: 30,
          //       child: ListView.separated(
          //         scrollDirection: Axis.horizontal,
          //         physics: const BouncingScrollPhysics(),
          //         itemCount: winners.length,
          //         separatorBuilder: (_, __) => const SizedBox(width: 8),
          //         itemBuilder: (_, i) {
          //           final yr = _extractWinnerYear(
          //             winners[i].title,
          //             widget.editionLabel,
          //           );
          //           final label = yr.isNotEmpty
          //               ? yr
          //               : '#${winners[i].placement.toString().padLeft(2, '0')}';
          //           return MKChip(
          //             label: label,
          //             active: i == clampedActive,
          //             onTap: () => _jumpToWinner(i),
          //           );
          //         },
          //       ),
          //     ),
          //   ),

          SizedBox(
            height: 404,
            child: ListView.separated(
              controller: _railController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              itemCount: winners.length,
              separatorBuilder: (_, __) => const SizedBox(width: _cardGap),
              itemBuilder: (_, i) {
                final w = winners[i];
                final winnerYear = _extractWinnerYear(
                  w.title,
                  widget.editionLabel,
                );
                final displayYear = winnerYear.isNotEmpty
                    ? winnerYear
                    : '#${w.placement.toString().padLeft(2, '0')}';
                final crownBadge = _resolveWinnerCrownBadge(
                  w,
                  latestStateYear: latestStateYear,
                );
                final hasPhoto =
                    w.photoAssetId != null && w.photoAssetId!.trim().isNotEmpty;

                return MkPressScale(
                  onTap: () => widget.onWinnerTap(w),
                  child: SizedBox(
                    width: _cardWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 3:4 editorial portrait frame
                        Container(
                          width: _cardWidth,
                          height: 252,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: c.white,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: c.violet.withValues(alpha: 0.16),
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18.5),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (hasPhoto)
                                  MkPublicImage(
                                    imageUrl: widget.repo
                                        .publicMediaUrl(w.photoAssetId!),
                                    fit: BoxFit.cover,
                                    alignment: const Alignment(0, -0.35),
                                    placeholder: (_, __) => _winnerFallback(w),
                                    errorWidget: (_, __, ___) =>
                                        _winnerFallback(w),
                                  )
                                else
                                  _winnerFallback(w),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      stops: const [0.46, 1.0],
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFF100A28)
                                            .withValues(alpha: 0.9),
                                      ],
                                    ),
                                  ),
                                ),
                                if (crownBadge != null)
                                  Positioned(
                                    top: 10,
                                    right: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8.5,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: crownBadge.isNational
                                            ? c.violetDeep
                                                .withValues(alpha: 0.9)
                                            : const Color(0xFF2E1B04)
                                                .withValues(alpha: 0.85),
                                        borderRadius: MKRadius.pillAll,
                                        border: Border.all(
                                          color: crownBadge.isNational
                                              ? c.lavender
                                                  .withValues(alpha: 0.72)
                                              : c.champagne
                                                  .withValues(alpha: 0.8),
                                        ),
                                      ),
                                      child: Text(
                                        crownBadge.label,
                                        style:
                                            context.mkText.labelSmall!.copyWith(
                                          color: crownBadge.isNational
                                              ? Colors.white
                                              : const Color(0xFFFFDF9E),
                                          fontSize: 7.5,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  left: 12,
                                  bottom: 10,
                                  child: Text(
                                    displayYear,
                                    style: context.mkText.labelMedium!.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 10.5,
                                      letterSpacing: 2.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 11),
                        Text(
                          w.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.mkText.headlineSmall!.copyWith(
                            fontSize: 19,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          w.title.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.mkText.labelSmall!.copyWith(
                            color: c.violet,
                            fontSize: 8.5,
                            letterSpacing: 1.15,
                            height: 1.35,
                          ),
                        ),
                        if (w.bio?.trim().isNotEmpty ?? false) ...[
                          const SizedBox(height: 6),
                          Text(
                            w.bio!.trim(),
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: context.mkText.bodySmall!.copyWith(
                              color: c.ink2,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _winnerFallback(WinnerItem winner) {
    return MkEditorialAssetImage(
      assetPath: MkEditorialAssets.forWinner(
        index: winner.placement,
        seed: winner.fullName,
      ),
      alignment: const Alignment(0, -0.35),
      fallback: const DecoratedBox(
        decoration: BoxDecoration(gradient: MKGradient.auroraInk),
      ),
    );
  }
}

// ============================================================
//  THE SEASON (LIVE BROADCAST + UPCOMING EVENTS)
// ============================================================
class _HomeSeasonSection extends StatelessWidget {
  const _HomeSeasonSection({
    this.broadcast,
    required this.schedules,
    required this.editionLabel,
    required this.onViewAll,
    required this.onBroadcastTap,
    required this.onEventTap,
  });

  final LiveBroadcast? broadcast;
  final List<ScheduleItem> schedules;
  final String editionLabel;
  final VoidCallback onViewAll;
  final VoidCallback onBroadcastTap;
  final ValueChanged<ScheduleItem> onEventTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final upcoming = schedules.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MKSectionHeader(
          eyebrow: 'THE CALENDAR',
          title: 'The Season',
          actionLabel: 'View All',
          onAction: onViewAll,
          padding: const EdgeInsets.only(bottom: 12),
        ),
        if (broadcast != null) ...[
          _SeasonBroadcastCard(
            broadcast: broadcast!,
            onTap: onBroadcastTap,
          ),
          if (upcoming.isNotEmpty) const SizedBox(height: 12),
        ],
        if (upcoming.isNotEmpty)
          Column(
            children: [
              for (var i = 0; i < upcoming.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _SeasonEventRow(
                  schedule: upcoming[i],
                  onTap: () => onEventTap(upcoming[i]),
                ),
              ],
            ],
          )
        else if (broadcast == null)
          MKGlassCard(
            borderRadius: BorderRadius.circular(20),
            padding: const EdgeInsets.all(16),
            onTap: onViewAll,
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: c.violetSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.event_note_outlined,
                    color: c.violetDeep,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'The schedule is being prepared',
                        style: context.mkText.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        editionLabel.isNotEmpty
                            ? 'Official dates for $editionLabel will appear once published.'
                            : 'Tap to open Season Hub for announcements & winners.',
                        style: context.mkText.bodySmall!.copyWith(
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: c.faint),
              ],
            ),
          ),
      ],
    );
  }
}

class _SeasonBroadcastCard extends StatelessWidget {
  const _SeasonBroadcastCard({
    required this.broadcast,
    required this.onTap,
  });

  final LiveBroadcast broadcast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final isLive = broadcast.isLive;
    final hasReplay = broadcast.hasReplay;
    final statusLabel = isLive
        ? 'LIVE NOW'
        : hasReplay
            ? 'REPLAY'
            : 'SCHEDULED';
    final ctaLabel = isLive
        ? 'Watch Live'
        : hasReplay
            ? 'Watch Replay'
            : 'Open Stage';
    final timeLabel = broadcast.plannedStartAt != null
        ? DateFormat('d MMM y · h:mm a')
            .format(broadcast.plannedStartAt!.toLocal())
        : isLive
            ? 'Streaming on Miss Karnataka Live Stage'
            : hasReplay
                ? 'Official replay ready to watch'
                : 'Upcoming live stage event';

    return MkPressScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.45),
            width: 1.5,
          ),
          boxShadow: MKShadow.soft,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.5),
          child: SizedBox(
            height: 186,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MkYouTubeThumbnail(
                  youtubeIdOrUrl: broadcast.youtubeVideoId,
                  fit: BoxFit.cover,
                  fallback: _broadcastFallback(),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF100A28).withValues(alpha: 0.16),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: isLive
                              ? const LinearGradient(
                                  colors: [Color(0xFFFF7B8E), MKColor.crimson],
                                )
                              : LinearGradient(
                                  colors: [
                                    c.violetDeep.withValues(alpha: 0.85),
                                    c.violetDeep.withValues(alpha: 0.7),
                                  ],
                                ),
                          borderRadius: MKRadius.pillAll,
                          boxShadow: isLive ? MKShadow.crimson : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isLive)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              )
                            else
                              const Icon(
                                Icons.play_arrow_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: context.mkText.labelSmall!.copyWith(
                                color: Colors.white,
                                fontSize: 8.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            broadcast.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.mkText.headlineSmall!.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            timeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.mkText.bodySmall!.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: MKRadius.pillAll,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.32),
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
                                  ctaLabel,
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
      ),
    );
  }

  Widget _broadcastFallback() {
    return MkEditorialAssetImage(
      assetPath: MkEditorialAssets.eventGala,
      fallback: const DecoratedBox(
        decoration: BoxDecoration(gradient: MKGradient.auroraInk),
      ),
    );
  }
}

class _SeasonEventRow extends StatelessWidget {
  const _SeasonEventRow({
    required this.schedule,
    required this.onTap,
  });

  final ScheduleItem schedule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final local = schedule.startsAt.toLocal();
    final now = DateTime.now();
    final isHappeningNow =
        !now.isBefore(schedule.startsAt) && now.isBefore(schedule.endsAt);
    final isPast = now.isAfter(schedule.endsAt);
    final meta = [
      DateFormat('h:mm a').format(local),
      if (schedule.venueDetails?.trim().isNotEmpty ?? false)
        schedule.venueDetails!.trim(),
    ].join(' · ');

    return MkPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: c.violet.withValues(alpha: 0.08),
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
                border: Border.all(color: c.white, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: c.violet.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('MMM').format(local).toUpperCase(),
                    style: context.mkText.labelSmall!.copyWith(
                      color: c.violet,
                      fontSize: 8.5,
                    ),
                  ),
                  Text(
                    DateFormat('dd').format(local),
                    style: context.mkText.headlineSmall!.copyWith(
                      fontSize: 20,
                      color: c.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        schedule.scheduleType
                            .replaceAll('_', ' ')
                            .toUpperCase(),
                        style: context.mkText.labelSmall!.copyWith(
                          color: c.muted,
                          fontSize: 8.5,
                        ),
                      ),
                      if (isHappeningNow)
                        const MKPill(label: 'Live', tone: MKPillTone.error)
                      else if (isPast)
                        const MKPill(label: 'Done', tone: MKPillTone.dim),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    schedule.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mkText.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mkText.bodySmall!.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 20, color: c.faint),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  SPONSORS & PARTNERS (TIERED PASTEL COUTURE SHOWCASE)
// ============================================================
class _HomeSponsorsSection extends StatelessWidget {
  const _HomeSponsorsSection({
    required this.sponsors,
    required this.repo,
    required this.onViewAll,
    required this.onSponsorTap,
    required this.onPartnerInquiry,
  });

  final List<SponsorItem> sponsors;
  final PublicDiscoveryRepository repo;
  final VoidCallback onViewAll;
  final ValueChanged<SponsorItem> onSponsorTap;
  final VoidCallback onPartnerInquiry;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;

    SponsorItem? titleSponsor;
    final gold = <SponsorItem>[];
    final others = <SponsorItem>[];

    for (final s in sponsors) {
      final tier = (s.tierName ?? '').toLowerCase();
      if (titleSponsor == null &&
          (tier.contains('title') || tier.contains('presenting'))) {
        titleSponsor = s;
      } else if (tier.contains('gold')) {
        gold.add(s);
      } else {
        others.add(s);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MKSectionHeader(
          eyebrow: 'PATRONS & PARTNERS',
          title: 'Sponsors & Partners',
          actionLabel: sponsors.isEmpty ? 'Partner Inquiry' : 'All Partners',
          onAction: sponsors.isEmpty ? onPartnerInquiry : onViewAll,
          padding: const EdgeInsets.only(bottom: 12),
        ),
        if (titleSponsor != null) ...[
          _TitlePartnerCard(
            sponsor: titleSponsor,
            repo: repo,
            onTap: () => onSponsorTap(titleSponsor!),
          ),
          if (gold.isNotEmpty || others.isNotEmpty) const SizedBox(height: 14),
        ],
        if (gold.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'GOLD PARTNERS',
              style: context.mkEyebrow.copyWith(color: c.muted),
            ),
          ),
          SizedBox(
            height: 128,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              itemCount: gold.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (_, i) => _PartnerCard(
                sponsor: gold[i],
                repo: repo,
                orbIndex: i + 1,
                isGold: true,
                onTap: () => onSponsorTap(gold[i]),
              ),
            ),
          ),
          if (others.isNotEmpty) const SizedBox(height: 14),
        ],
        if (others.isNotEmpty) ...[
          if (titleSponsor != null || gold.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'PARTNERS',
                style: context.mkEyebrow.copyWith(color: c.muted),
              ),
            ),
          SizedBox(
            height: 106,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              itemCount: others.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (_, i) => _PartnerCard(
                sponsor: others[i],
                repo: repo,
                orbIndex: i + 2,
                compact: true,
                onTap: () => onSponsorTap(others[i]),
              ),
            ),
          ),
        ],
        if (sponsors.isEmpty) ...[
          MKGlassCard(
            borderRadius: BorderRadius.circular(22),
            padding: const EdgeInsets.all(16),
            onTap: onPartnerInquiry,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: MKGradient.iridescent,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: MKShadow.soft,
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Official Partners & Patrons',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.mkText.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Confirmed sponsors for this edition will appear here once published.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.mkText.bodySmall!.copyWith(
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MKPill(label: 'Title', tone: MKPillTone.violet),
                    MKPill(label: 'Gold', tone: MKPillTone.gold),
                    MKPill(label: 'Category', tone: MKPillTone.dim),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (sponsors.isNotEmpty) const SizedBox(height: 14),
        _PartnerInquiryBannerCard(onTap: onPartnerInquiry),
      ],
    );
  }
}

class _TitlePartnerCard extends StatefulWidget {
  const _TitlePartnerCard({
    required this.sponsor,
    required this.repo,
    required this.onTap,
  });

  final SponsorItem sponsor;
  final PublicDiscoveryRepository repo;
  final VoidCallback onTap;

  @override
  State<_TitlePartnerCard> createState() => _TitlePartnerCardState();
}

class _TitlePartnerCardState extends State<_TitlePartnerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheen;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _sheen = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _sheen.forward();
      } else {
        _sheen.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _sheen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final s = widget.sponsor;
    final badgeText = (s.tierName?.trim().isNotEmpty ?? false)
        ? s.tierName!.trim().toUpperCase()
        : 'TITLE PRESENTING PARTNER';
    final subtitle = _sponsorSubtitle(s);

    return MkPressScale(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: MKRadius.pebbleSm,
        child: Container(
          decoration: BoxDecoration(
            gradient: MKGradient.iridescent,
            boxShadow: [
              BoxShadow(
                color: c.violet.withValues(alpha: 0.28),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _sheen,
                  builder: (_, __) {
                    if (_sheen.value >= 1.0 || _sheen.value <= 0.0) {
                      return const SizedBox.shrink();
                    }
                    return IgnorePointer(
                      child: Transform.translate(
                        offset: Offset(-90 + (_sheen.value * 480), 0),
                        child: Transform(
                          transform: Matrix4.skewX(-0.32),
                          child: Container(
                            width: 80,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.28),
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
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: MKRadius.pillAll,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.32),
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
                                Flexible(
                                  child: Text(
                                    badgeText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.mkText.labelSmall!.copyWith(
                                      color: const Color(0xFFFFDF9E),
                                      fontSize: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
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
                        _SponsorOrb(
                          sponsor: s,
                          repo: widget.repo,
                          orbIndex: 0,
                          size: 52,
                          fontSize: 18,
                          borderRadius: 16,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.brandName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.mkText.headlineSmall!.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.mkText.bodySmall!.copyWith(
                                  color: Colors.white.withValues(alpha: 0.84),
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
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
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
                              'Tap to view partner story & official links',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.mkText.bodySmall!.copyWith(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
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
  const _PartnerCard({
    required this.sponsor,
    required this.repo,
    required this.orbIndex,
    this.isGold = false,
    this.compact = false,
    required this.onTap,
  });

  final SponsorItem sponsor;
  final PublicDiscoveryRepository repo;
  final int orbIndex;
  final bool isGold;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return MkPressScale(
      onTap: onTap,
      child: Container(
        width: compact ? 124 : 148,
        padding: EdgeInsets.all(compact ? 11 : 12),
        decoration: BoxDecoration(
          color: c.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: c.violet.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            if (isGold)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: c.goldSoft,
                    borderRadius: MKRadius.pillAll,
                  ),
                  child: Text(
                    'GOLD',
                    style: context.mkText.labelSmall!.copyWith(
                      color: c.goldText,
                      fontSize: 7.5,
                    ),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _SponsorOrb(
                  sponsor: sponsor,
                  repo: repo,
                  orbIndex: orbIndex,
                  size: compact ? 34 : 40,
                  fontSize: compact ? 12 : 14,
                  borderRadius: compact ? 10 : 13,
                ),
                const SizedBox(height: 8),
                Text(
                  sponsor.brandName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkText.titleSmall!.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  _sponsorSubtitle(sponsor),
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkText.bodySmall!.copyWith(
                    fontSize: 9.5,
                    height: 1.3,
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

class _SponsorOrb extends StatelessWidget {
  const _SponsorOrb({
    required this.sponsor,
    required this.repo,
    required this.orbIndex,
    required this.size,
    required this.fontSize,
    required this.borderRadius,
  });

  final SponsorItem sponsor;
  final PublicDiscoveryRepository repo;
  final int orbIndex;
  final double size;
  final double fontSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final hasLogo =
        sponsor.logoAssetId != null && sponsor.logoAssetId!.trim().isNotEmpty;
    final monogram = _extractMonogram(sponsor.brandName);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: hasLogo ? c.white : null,
        gradient: hasLogo ? null : _orbGradient(orbIndex),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: c.violetDeep.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: hasLogo
          ? Padding(
              padding: const EdgeInsets.all(6),
              child: MkPublicImage(
                imageUrl: repo.publicMediaUrl(sponsor.logoAssetId!),
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) => _monogramBox(context, monogram),
              ),
            )
          : _monogramBox(context, monogram),
    );
  }

  Widget _monogramBox(BuildContext context, String monogram) {
    return Container(
      decoration: BoxDecoration(gradient: _orbGradient(orbIndex)),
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

class _PartnerInquiryBannerCard extends StatelessWidget {
  const _PartnerInquiryBannerCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.violet.withValues(alpha: 0.12),
            c.cyan.withValues(alpha: 0.14),
            c.blush.withValues(alpha: 0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: c.violet.withValues(alpha: 0.1),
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
              color: c.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: c.violet.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              Icons.handshake_outlined,
              size: 18,
              color: c.violetDeep,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Interested in partnering?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkText.titleSmall!.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  'Connect with contestants across Karnataka.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                gradient: MKGradient.violet,
                borderRadius: MKRadius.pillAll,
                boxShadow: MKShadow.soft,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Get in touch',
                    style: context.mkText.labelLarge!.copyWith(
                      fontSize: 10,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 3),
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

// ============================================================
//  OFFICIAL DISPATCHES (ANNOUNCEMENTS)
// ============================================================
class _HomeAnnouncementsSection extends StatelessWidget {
  const _HomeAnnouncementsSection({
    required this.announcements,
    required this.onTap,
  });

  final List<PublicContentItem> announcements;
  final ValueChanged<PublicContentItem> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final items = announcements.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MKSectionHeader(
          eyebrow: 'OFFICIAL DISPATCHES',
          title: 'Announcements',
          padding: EdgeInsets.only(bottom: 12),
        ),
        MKGlassCard(
          borderRadius: BorderRadius.circular(22),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: c.line),
                InkWell(
                  onTap: () => onTap(items[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    items[i].contentType.toUpperCase(),
                                    style: context.mkText.labelSmall!.copyWith(
                                      color: c.goldText,
                                      fontSize: 8.5,
                                    ),
                                  ),
                                  if (items[i].updatedAt != null)
                                    Text(
                                      '· ${DateFormat('d MMM y').format(items[i].updatedAt!.toLocal())}',
                                      style: context.mkText.bodySmall!.copyWith(
                                        fontSize: 10,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                items[i].title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.mkText.titleSmall,
                              ),
                              if (items[i].bodyText.trim().isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  items[i].bodyText.trim(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.mkText.bodySmall!.copyWith(
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: c.faint,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  PASTEL COUTURE SHEETS (WINNER, SPONSOR, ANNOUNCEMENT, INQUIRY)
// ============================================================
class _WinnerDetailSheet extends StatelessWidget {
  const _WinnerDetailSheet({
    required this.winner,
    required this.editionLabel,
    required this.repo,
  });

  final WinnerItem winner;
  final String editionLabel;
  final PublicDiscoveryRepository repo;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final hasPhoto =
        winner.photoAssetId != null && winner.photoAssetId!.trim().isNotEmpty;
    final year = _extractWinnerYear(winner.title, editionLabel);
    final isNational = winner.title.toLowerCase().contains('world') ||
        winner.title.toLowerCase().contains('national');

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
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (year.isNotEmpty)
                            MKPill(label: year, tone: MKPillTone.gold),
                          if (isNational)
                            const MKPill(
                              label: 'National Crown',
                              tone: MKPillTone.violet,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        winner.fullName,
                        style: context.mkText.headlineMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        winner.title.toUpperCase(),
                        style: context.mkEyebrow,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _SheetCloseButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: hasPhoto
                    ? MkPublicImage(
                        imageUrl: repo.publicMediaUrl(winner.photoAssetId!),
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.3),
                        errorWidget: (_, __, ___) => const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: MKGradient.auroraInk,
                          ),
                        ),
                      )
                    : MkEditorialAssetImage(
                        assetPath: MkEditorialAssets.forWinner(
                          index: winner.placement,
                          seed: winner.fullName,
                        ),
                        alignment: const Alignment(0, -0.3),
                        fallback: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: MKGradient.auroraInk,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              (winner.bio?.trim().isNotEmpty ?? false)
                  ? winner.bio!.trim()
                  : 'Official Miss Karnataka titleholder.',
              style: context.mkText.bodyMedium!.copyWith(
                color: c.ink2,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 16),
            MKGhostButton(
              label: 'Close',
              fullWidth: true,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SponsorDetailSheet extends StatelessWidget {
  const _SponsorDetailSheet({
    required this.sponsor,
    required this.repo,
    required this.onPartnerInquiry,
  });

  final SponsorItem sponsor;
  final PublicDiscoveryRepository repo;
  final VoidCallback onPartnerInquiry;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final tierLabel = (sponsor.tierName?.trim().isNotEmpty ?? false)
        ? sponsor.tierName!.trim()
        : 'Official Patron';

    return MKSheetScaffold(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SponsorOrb(
                  sponsor: sponsor,
                  repo: repo,
                  orbIndex: 0,
                  size: 62,
                  fontSize: 21,
                  borderRadius: 18,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MKPill(label: tierLabel, tone: MKPillTone.violet),
                      const SizedBox(height: 6),
                      Text(
                        sponsor.brandName,
                        style: context.mkText.headlineMedium,
                      ),
                    ],
                  ),
                ),
                _SheetCloseButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
            if (sponsor.description?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: 14),
              Text(
                sponsor.description!.trim(),
                style: context.mkText.bodyMedium!.copyWith(
                  color: c.ink2,
                  height: 1.55,
                ),
              ),
            ],
            if (sponsor.websiteUrl?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: 14),
              _SponsorLinkTile(
                icon: Icons.language_rounded,
                label: sponsor.websiteUrl!.trim(),
                onTap: () => _openExternalLink(
                  context,
                  sponsor.websiteUrl!.trim(),
                ),
              ),
            ],
            if (sponsor.instagramUrl?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              _SponsorLinkTile(
                icon: Icons.camera_alt_outlined,
                label: sponsor.instagramUrl!.trim(),
                onTap: () => _openExternalLink(
                  context,
                  sponsor.instagramUrl!.trim(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: MKGhostButton(
                    label: 'Close',
                    fullWidth: true,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MKPrimaryButton(
                    label: 'Partner with us',
                    icon: Icons.handshake_outlined,
                    fullWidth: true,
                    onTap: onPartnerInquiry,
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

class _SponsorLinkTile extends StatelessWidget {
  const _SponsorLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.violetSoft.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: c.violetDeep),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.mkText.bodySmall!.copyWith(
                  color: c.violetDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.open_in_new_rounded, size: 14, color: c.violet),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementSheet extends StatelessWidget {
  const _AnnouncementSheet({required this.item});

  final PublicContentItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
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
                      Text(
                        item.contentType.toUpperCase(),
                        style: context.mkEyebrow,
                      ),
                      const SizedBox(height: 3),
                      Text(item.title, style: context.mkText.headlineMedium),
                    ],
                  ),
                ),
                _SheetCloseButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
            if (item.updatedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Published ${DateFormat('d MMMM y').format(item.updatedAt!.toLocal())}',
                style: context.mkText.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Text(
              item.bodyText.trim().isNotEmpty
                  ? item.bodyText.trim()
                  : 'Official edition dispatch from Miss Karnataka organizers.',
              style: context.mkText.bodyMedium!.copyWith(
                color: c.ink,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 16),
            MKGhostButton(
              label: 'Close',
              fullWidth: true,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerInquirySheet extends StatefulWidget {
  const _PartnerInquirySheet({
    required this.eventId,
    required this.repo,
    required this.onSuccess,
  });

  final String eventId;
  final PublicDiscoveryRepository repo;
  final VoidCallback onSuccess;

  @override
  State<_PartnerInquirySheet> createState() => _PartnerInquirySheetState();
}

class _PartnerInquirySheetState extends State<_PartnerInquirySheet> {
  final _formKey = GlobalKey<FormState>();
  final _orgCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _orgCtrl.dispose();
    _contactCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      MKToast.show(
        context,
        'Please complete the required fields',
        tone: MKToastTone.warn,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.repo.submitPartnerInquiry(
        eventId: widget.eventId,
        organizationName: _orgCtrl.text.trim(),
        contactPerson: _contactCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        message: _messageCtrl.text.trim(),
      );
      if (!mounted) return;
      widget.onSuccess();
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      MKToast.show(
        context,
        'Unable to submit inquiry right now. Please try again.',
        tone: MKToastTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: MKSheetScaffold(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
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
                          Text(
                            'Partner Inquiry',
                            style: context.mkText.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    _SheetCloseButton(
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tell us about your brand and the partnership you have in mind for Miss Karnataka.',
                  style: context.mkText.bodySmall!.copyWith(height: 1.45),
                ),
                const SizedBox(height: 14),
                _ThemedFormField(
                  label: 'BRAND / ORGANIZATION NAME *',
                  hint: 'e.g., Luxe Beauty India',
                  controller: _orgCtrl,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                _ThemedFormField(
                  label: 'CONTACT PERSON *',
                  hint: 'Full name',
                  controller: _contactCtrl,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _ThemedFormField(
                        label: 'EMAIL *',
                        hint: 'name@brand.com',
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Valid email required'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ThemedFormField(
                        label: 'PHONE *',
                        hint: '+91 98765 43210',
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Valid phone required'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ThemedFormField(
                  label: 'MESSAGE *',
                  hint: 'Share partnership goals or tier interest',
                  controller: _messageCtrl,
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 11,
                        color: c.muted,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Shared only with the Miss Karnataka partnerships team.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.mkText.bodySmall!.copyWith(
                            fontSize: 9.5,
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
      ),
    );
  }
}

class _ThemedFormField extends StatelessWidget {
  const _ThemedFormField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.maxLines = 1,
    this.validator,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final int maxLines;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.mkText.labelSmall!.copyWith(color: c.muted),
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: context.mkText.bodyMedium!.copyWith(
            fontSize: 12.5,
            color: c.ink,
          ),
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: c.white,
          shape: BoxShape.circle,
          border: Border.all(color: c.line),
        ),
        child: Icon(Icons.close_rounded, size: 15, color: c.ink2),
      ),
    );
  }
}

// ============================================================
//  HELPERS
// ============================================================
String _extractMonogram(String brandName) {
  final words = brandName
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return 'MK';
  if (words.length == 1) {
    return words.first.characters.take(2).toString().toUpperCase();
  }
  return '${words[0].characters.first}${words[1].characters.first}'
      .toUpperCase();
}

String _sponsorSubtitle(SponsorItem sponsor) {
  final site = sponsor.websiteUrl?.trim();
  if (site != null && site.isNotEmpty) {
    final normalized = site.startsWith('http://') || site.startsWith('https://')
        ? site
        : 'https://$site';
    final host = Uri.tryParse(normalized)?.host;
    if (host != null && host.isNotEmpty) {
      return host.replaceFirst('www.', '');
    }
  }
  if (sponsor.tierName?.trim().isNotEmpty ?? false) {
    return sponsor.tierName!.trim();
  }
  return 'Official Partner';
}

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

Future<void> _openExternalLink(BuildContext context, String rawUrl) async {
  final normalized =
      rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
          ? rawUrl
          : 'https://$rawUrl';
  final uri = Uri.tryParse(normalized);
  var opened = false;
  if (uri != null) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
  }
  if (!opened && context.mounted) {
    await Clipboard.setData(ClipboardData(text: rawUrl));
    if (context.mounted) {
      MKToast.show(
        context,
        'Link copied to clipboard',
        tone: MKToastTone.info,
      );
    }
  }
}
