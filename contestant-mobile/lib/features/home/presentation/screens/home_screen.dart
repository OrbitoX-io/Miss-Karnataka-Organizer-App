import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_floating_background.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_public_image.dart';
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
    if (eventId == null) return;

    final isAuth = ref.read(authProvider).isAuthenticated;
    await ref.read(applicationViewModelProvider.notifier).loadForEvent(
          eventId,
          isAuthenticated: isAuth,
          activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
        );
    final journey = ref.read(applicationViewModelProvider).dataOrNull?.journey;
    final notifVm = ref.read(notificationsViewModelProvider.notifier);
    if (isAuth) {
      await notifVm.syncFromServer();
    }
    await notifVm.syncFromJourney(journey);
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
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
                errorCode: error.code,
                onViewIssues: () => context.push(RoutePaths.issues),
                onSignIn: !auth.isAuthenticated
                    ? () => context.push(RoutePaths.auth)
                    : null,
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
                errorCode: error.code,
                onViewIssues: () => context.push(RoutePaths.issues),
                onSignIn: !auth.isAuthenticated
                    ? () => context.push(RoutePaths.auth)
                    : null,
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
                  const Positioned.fill(
                    child: MkFloatingBackground(),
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
                            const SizedBox(height: 16),

                            // 2. Parallax Pebble Edition Hero + Glass CTA Pill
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
                                onSelectEdition: (id) async {
                                  await ref
                                      .read(homeViewModelProvider.notifier)
                                      .selectEdition(id);
                                  await _syncDependentProviders();
                                },
                              ),
                            ),

                            // 3. Overlapping Frosted Journey Bento Card
                            Transform.translate(
                              offset: const Offset(0, -30),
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

                            // 4. The Season Horizontal Events Feed
                            MkStaggeredEntrance(
                              index: 3,
                              child: _HomeSeasonSection(
                                schedules: data.homeFeed.upcomingSchedules,
                                repo: repo,
                                onViewAll: () =>
                                    context.push(RoutePaths.seasonHub),
                                onEventTap: (schedule) => context.push(
                                  RoutePaths.eventDetailPath(schedule.id),
                                ),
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
}

class _HomeSeasonSection extends StatelessWidget {
  const _HomeSeasonSection({
    required this.schedules,
    required this.repo,
    required this.onViewAll,
    required this.onEventTap,
  });

  final List<ScheduleItem> schedules;
  final PublicDiscoveryRepository repo;
  final VoidCallback onViewAll;
  final ValueChanged<ScheduleItem> onEventTap;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'The Season',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.serifDisplayFont(
                    color: MkColors.primaryInk,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onViewAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'View All',
                    style: MkTypography.label.copyWith(
                      color: MkColors.softViolet,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (schedules.isEmpty)
            GestureDetector(
              onTap: onViewAll,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: MkColors.softViolet.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: MkColors.pearlLavender.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.event_note_outlined,
                        color: MkColors.softViolet,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'The schedule is being prepared',
                            style: MkTypography.bodyMedium.copyWith(
                              color: MkColors.primaryInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tap to open Season Hub for announcements & winners.',
                            style: MkTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 176,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                itemCount: schedules.length,
                itemBuilder: (context, index) => _HomeSeasonEventCard(
                  schedule: schedules[index],
                  repo: repo,
                  onTap: () => onEventTap(schedules[index]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HomeSeasonEventCard extends StatelessWidget {
  const _HomeSeasonEventCard({
    required this.schedule,
    required this.repo,
    required this.onTap,
  });

  final ScheduleItem schedule;
  final PublicDiscoveryRepository repo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final local = schedule.startsAt.toLocal();
    final dateBadge = DateFormat('d MMM').format(local).toUpperCase();
    final timeLabel = DateFormat('h:mm a').format(local);
    final hasImage =
        schedule.bannerAssetId != null && schedule.bannerAssetId!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 276,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: MkColors.pureWhite,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: MkColors.softViolet.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                bottomLeft: Radius.circular(24),
              ),
              child: SizedBox(
                width: 96,
                height: double.infinity,
                child: hasImage
                    ? MkPublicImage(
                        imageUrl: repo.publicMediaUrl(schedule.bannerAssetId!),
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _eventArtFallback(),
                        errorWidget: (_, __, ___) => _eventArtFallback(),
                      )
                    : _eventArtFallback(),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MkColors.pearlLavender.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        dateBadge,
                        style: MkTypography.eyebrow.copyWith(
                          color: MkColors.softViolet,
                          fontSize: 10,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      schedule.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.bodyMedium.copyWith(
                        color: MkColors.primaryInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          color: MkColors.primaryInk.withValues(alpha: 0.4),
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            timeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.caption.copyWith(
                              color:
                                  MkColors.primaryInk.withValues(alpha: 0.55),
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventArtFallback() {
    return MkEditorialAssetImage(
      assetPath: MkEditorialAssets.forScheduleType(
        schedule.scheduleType,
        seed: schedule.id.hashCode,
      ),
      fallback: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              MkColors.pearlLavender.withValues(alpha: 0.65),
              MkColors.champagne.withValues(alpha: 0.4),
            ],
          ),
        ),
        child: const Center(
          child: Icon(
            Icons.auto_awesome_rounded,
            color: MkColors.softViolet,
            size: 26,
          ),
        ),
      ),
    );
  }
}
