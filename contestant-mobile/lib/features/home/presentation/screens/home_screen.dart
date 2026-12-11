import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../notifications/presentation/view_models/notifications_view_model.dart';
import '../../../payments/presentation/view_models/payments_view_model.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';
import '../view_models/home_view_model.dart';
import '../widgets/application_action_card.dart';
import '../widgets/edition_showcase.dart';
import '../widgets/home_feed_sections.dart';
import '../widgets/home_header.dart';
import '../widgets/home_loading_state.dart';
import '../widgets/home_quick_actions.dart';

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
    if (eventId == null) return;

    final isAuth = ref.read(authProvider).isAuthenticated;
    await ref.read(applicationViewModelProvider.notifier).loadForEvent(
          eventId,
          isAuthenticated: isAuth,
          activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
        );
    final journey = ref.read(applicationViewModelProvider).dataOrNull?.journey;
    await ref
        .read(notificationsViewModelProvider.notifier)
        .syncFromJourney(journey);
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeViewModelProvider);
    final auth = ref.watch(authProvider);
    final appState = ref.watch(applicationViewModelProvider);
    final payData = ref.watch(paymentsViewModelProvider).dataOrNull;
    final unreadCount = ref.watch(
      notificationsViewModelProvider.select((s) => s.unreadCount),
    );

    final useDarkCanopyHeader = homeState is InitialState<HomeDashboardData> ||
        homeState is LoadingState<HomeDashboardData> ||
        homeState.dataOrNull != null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: useDarkCanopyHeader
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: MkColors.canvas,
        body: switch (homeState) {
          InitialState() || LoadingState() => const HomeLoadingState(),
          EmptyState(:final title, :final message) => SafeArea(
              bottom: false,
              child: MkEmptyState(
                title: title,
                message: message,
                icon: title.toLowerCase().contains('maintenance')
                    ? Icons.build_circle_outlined
                    : Icons.event_busy_outlined,
                actionLabel: 'Refresh',
                onAction: () => _refreshAll(),
              ),
            ),
          FatalErrorState(:final error) => SafeArea(
              bottom: false,
              child: HomeErrorView(
                title: 'Service Unavailable',
                message: error.message,
                requestId: error.requestId,
                isFatal: true,
              ),
            ),
          RecoverableErrorState(:final error, :final previousData)
              when previousData == null =>
            SafeArea(
              bottom: false,
              child: HomeErrorView(
                title: 'Could Not Load Editions',
                message: error.message,
                requestId: error.requestId,
                onRetry: _initializeHome,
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
          routePath == RoutePaths.notifications ||
          routePath == RoutePaths.profile) {
        context.go(routePath);
      } else {
        context.push(routePath);
      }
    }

    final topInset = MediaQuery.paddingOf(context).top;

    return Column(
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
            color: MkColors.royalViolet,
            backgroundColor: MkColors.surface,
            onRefresh: () => _refreshAll(preferredEventId: edition.id),
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              child: Stack(
                children: [
                  // Midnight Indigo curved canopy behind Masthead & Signature Hero
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.elliptical(520, 44),
                    ),
                    child: SizedBox(
                      height: (offlineMessage != null ? 0 : topInset) + 392,
                      width: double.infinity,
                      child: const MkAtmosphericBackdrop(),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: MkBreakpoints.maxContentWidth,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          MkSpacing.screenPadding.left,
                          (offlineMessage != null ? 12 : topInset + 12),
                          MkSpacing.screenPadding.right,
                          44,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Reduced-Footprint Masthead over Midnight Canopy
                            HomeMastheadHeader(
                              isAuthenticated: isAuthenticated,
                              contestantName: resolvedName,
                              unreadNotifications: unreadCount,
                              onNotificationsTap: () =>
                                  context.go(RoutePaths.notifications),
                              onProfileTap: () =>
                                  context.go(RoutePaths.profile),
                            ),
                            const SizedBox(height: 14),

                            // 2. Luminous Royal Campaign Cover Hero with Parallax
                            MkStaggeredEntrance(
                              index: 0,
                              child: EditionCoverHero(
                                edition: edition,
                                editions: data.editions,
                                repo: repo,
                                heroBannerAssetId: coverAssetId,
                                scrollOffsetNotifier: _scrollOffset,
                                onSelectEdition: (id) async {
                                  await ref
                                      .read(homeViewModelProvider.notifier)
                                      .selectEdition(id);
                                  await _syncDependentProviders();
                                },
                              ),
                            ),
                            const SizedBox(height: 14),

                            // 3. Translucent Floating Status Band across the horizon
                            MkStaggeredEntrance(
                              index: 1,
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
                            const SizedBox(height: 14),

                            // 4. Illuminated 3-Tile Quick Access Rail
                            MkStaggeredEntrance(
                              index: 2,
                              child: HomeQuickAccessRail(
                                onPortfolioTap: () =>
                                    context.push(RoutePaths.portfolio),
                                onDocumentsTap: () =>
                                    context.push(RoutePaths.documents),
                                onLiveTap: () => context.push(RoutePaths.live),
                              ),
                            ),

                            // 5. Image-Led Live Broadcast Feature
                            if (data.homeFeed.broadcast != null) ...[
                              const SizedBox(height: 26),
                              MkStaggeredEntrance(
                                index: 3,
                                child: LiveBroadcastFeature(
                                  broadcast: data.homeFeed.broadcast!,
                                  onTap: () => context.push(RoutePaths.live),
                                ),
                              ),
                            ],

                            // 6. Editorial Calendar Events List
                            const SizedBox(height: 26),
                            MkStaggeredEntrance(
                              index: 4,
                              child: UpcomingEventsSection(
                                schedules: data.homeFeed.upcomingSchedules,
                                editionLabel: edition.editionLabel,
                                repo: repo,
                                onViewAll: () => context.go(RoutePaths.events),
                                onEventTap: (schedule) => context.push(
                                  RoutePaths.eventDetailPath(schedule.id),
                                ),
                              ),
                            ),

                            // 7. Editorial Dispatches (hidden when empty)
                            if (data.homeFeed.announcements.isNotEmpty) ...[
                              const SizedBox(height: 26),
                              AnnouncementsSection(
                                announcements: data.homeFeed.announcements,
                              ),
                            ],

                            // 8. Titleholders & Winners Lookbook (hidden when empty)
                            if (data.winners.isNotEmpty) ...[
                              const SizedBox(height: 26),
                              WinnersSection(
                                winners: data.winners,
                                editionLabel: edition.editionLabel,
                                repo: repo,
                              ),
                            ],

                            // 9. Restrained Sponsors Brand Strip + Partner Inquiry
                            const SizedBox(height: 26),
                            SponsorsSection(
                              sponsors: data.homeFeed.sponsors,
                              repo: repo,
                              onPartnerInquiry: () => _showPartnerInquirySheet(
                                  context, edition.id, repo),
                            ),

                            // 10. Secondary Contestant Handbook / FAQs Destination
                            const SizedBox(height: 24),
                            HomeHandbookLink(
                              onTap: () => _showFaqSheet(context, data.faqs),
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
      ],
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

  void _showFaqSheet(BuildContext context, List<PublicContentItem> faqs) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'CONTESTANT HANDBOOK',
      title: 'Frequently Asked Questions',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 380),
        child: faqs.isEmpty
            ? const MkEmptyState(
                title: 'No FAQs Published Yet',
                message:
                    'Official eligibility and audition FAQs will appear here when published.',
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: faqs.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: MkSpacing.sm),
                itemBuilder: (context, i) {
                  final f = faqs[i];
                  return MkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.title, style: MkTypography.cardTitle),
                        const SizedBox(height: 6),
                        Text(
                          f.bodyText,
                          style: MkTypography.body.copyWith(
                            color: MkColors.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  void _showPartnerInquirySheet(
    BuildContext context,
    String eventId,
    PublicDiscoveryRepository repo,
  ) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'OFFICIAL PARTNERSHIPS',
      title: 'Sponsor & Partner Inquiry',
      child: PartnerInquiryFormSheet(eventId: eventId, repo: repo),
    );
  }
}
