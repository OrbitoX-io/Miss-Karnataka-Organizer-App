import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_motion.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../data/models/video_models.dart';
import '../providers/videos_provider.dart';
import '../widgets/mk_youtube_thumbnail.dart';
import 'video_watch_screen.dart';

/// Pastel Couture Stage Academy & Contestant Replays explore tab.
class VideoExploreScreen extends ConsumerStatefulWidget {
  const VideoExploreScreen({super.key});

  @override
  ConsumerState<VideoExploreScreen> createState() => _VideoExploreScreenState();
}

class _VideoExploreScreenState extends ConsumerState<VideoExploreScreen> {
  static const Color _youtubeRed = Color(0xFFFF0033);

  String _selectedCategory = 'All';
  String _searchQuery = '';
  bool _searchOpen = false;
  bool _isRefreshing = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(homeViewModelProvider.notifier).refreshVideos(silent: true);
    });
  }

  Future<void> _reloadVideos({bool haptic = true}) async {
    if (_isRefreshing) return;
    if (haptic) HapticFeedback.lightImpact();
    setState(() => _isRefreshing = true);
    try {
      await ref.read(homeViewModelProvider.notifier).refreshVideos();
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<YouTubeLesson> _filterLessons(
    List<YouTubeLesson> all,
    String effectiveCategory,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    return all.where((lesson) {
      final matchesCategory =
          effectiveCategory == 'All' || lesson.category == effectiveCategory;
      final matchesQuery = q.isEmpty ||
          lesson.title.toLowerCase().contains(q) ||
          lesson.instructor.toLowerCase().contains(q) ||
          lesson.category.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _openVideo(YouTubeLesson lesson,
      {required List<YouTubeLesson> playlist}) {
    HapticFeedback.lightImpact();
    Navigator.of(context, rootNavigator: true).push<void>(
      MkPastelPageRoute<void>(
        page: VideoWatchScreen(
          initialLesson: lesson,
          playlist: playlist,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeViewModelProvider);
    final allLessons = ref.watch(videoLessonsProvider);
    final videoState = ref.watch(videosControllerProvider);
    final categories = VideoCatalog.categoriesFor(allLessons);
    final effectiveCategory =
        categories.contains(_selectedCategory) ? _selectedCategory : 'All';
    final filtered = _filterLessons(allLessons, effectiveCategory);
    final featured = allLessons.isEmpty
        ? null
        : allLessons.firstWhere(
            (l) => l.isFeatured,
            orElse: () => allLessons.first,
          );
    final continueWatching =
        allLessons.where((l) => videoState.progressFor(l) > 0).toList();

    Widget content;
    final homeError = switch (homeState) {
      RecoverableErrorState<HomeDashboardData>(:final error) => error,
      FatalErrorState<HomeDashboardData>(:final error) => error,
      _ => null,
    };

    if (homeState.isLoading && homeState.dataOrNull == null) {
      content = _buildLoadingBody();
    } else if (homeError != null && homeState.dataOrNull == null) {
      content = Padding(
        padding: const EdgeInsets.only(top: 40),
        child: MkErrorState(
          title: 'Could Not Load Videos',
          message: homeError.message,
          requestId: homeError.requestId,
          errorCode: homeError.code,
          onRetry: () => ref.read(homeViewModelProvider.notifier).load(),
        ),
      );
    } else if (allLessons.isEmpty) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MkStaggeredEntrance(index: 0, child: _buildHeader(allLessons)),
          const SizedBox(height: 36),
          MkEmptyState(
            icon: Icons.ondemand_video_rounded,
            title: 'No Stage Videos Yet',
            message:
                'Official masterclasses, coaching sessions, and stage replays published in the Organizer Portal will appear here.',
            actionLabel: _isRefreshing ? 'Reloading…' : 'Refresh Videos',
            onAction: _isRefreshing ? null : _reloadVideos,
          ),
          if (_isRefreshing) ...[
            const SizedBox(height: 16),
            _buildReloadBanner(),
          ],
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MkStaggeredEntrance(index: 0, child: _buildHeader(allLessons)),
          const SizedBox(height: 16),
          if (_isRefreshing) ...[
            _buildReloadBanner(),
            const SizedBox(height: 16),
          ],
          if (_searchOpen) ...[
            MkStaggeredEntrance(index: 0, child: _buildSearchBar()),
            const SizedBox(height: 14),
          ],
          MkStaggeredEntrance(
            index: 1,
            child: _buildCategoryPills(allLessons, effectiveCategory),
          ),
          if (featured != null) ...[
            const SizedBox(height: 20),
            MkStaggeredEntrance(
              index: 2,
              child: _buildFeaturedHero(featured, allLessons),
            ),
          ],
          const SizedBox(height: 24),
          if (continueWatching.isNotEmpty &&
              effectiveCategory == 'All' &&
              _searchQuery.isEmpty) ...[
            MkStaggeredEntrance(
              index: 3,
              child: _buildContinueWatching(
                continueWatching,
                allLessons,
                videoState,
              ),
            ),
            const SizedBox(height: 24),
          ],
          MkStaggeredEntrance(
            index: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Stage Academy',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.serifDisplayFont(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: MkColors.primaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${filtered.length} ${filtered.length == 1 ? 'video' : 'videos'}',
                  style: MkTypography.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: MkColors.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            _buildEmptyState()
          else
            AnimatedOpacity(
              opacity: _isRefreshing ? 0.58 : 1.0,
              duration: MkMotion.fast,
              child: Column(
                children: List.generate(filtered.length, (index) {
                  return MkStaggeredEntrance(
                    index: (5 + index).clamp(5, 8),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildVideoRowCard(
                        filtered[index],
                        allLessons,
                        videoState,
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      );
    }

    return MkScaffold(
      body: RefreshIndicator(
        color: MkColors.softViolet,
        onRefresh: () => _reloadVideos(haptic: false),
        child: MkPageScroll(
          topPadding: 14,
          bottomPadding: MkPageScroll.floatingNavClearance(context),
          child: content,
        ),
      ),
    );
  }

  Widget _buildReloadBanner() {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MkColors.pureWhite.withValues(alpha: 0.94),
        borderRadius: MkRadii.lgAll,
        border: Border.all(color: MkColors.pearlLavender),
        boxShadow: [
          BoxShadow(
            color: MkColors.softViolet.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (animationsDisabled)
                const Icon(
                  Icons.sync_rounded,
                  size: 16,
                  color: MkColors.royalViolet,
                )
              else
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      MkColors.royalViolet,
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Reloading videos…',
                  style: MkTypography.label.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: MkColors.primaryInk,
                  ),
                ),
              ),
              Text(
                'YouTube catalog',
                style: MkTypography.caption.copyWith(
                  fontSize: 11,
                  color: MkColors.secondaryInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: MkRadii.pillAll,
            child: animationsDisabled
                ? MkSkeletonBox(
                    height: 6,
                    borderRadius: MkRadii.pillAll,
                  )
                : const LinearProgressIndicator(
                    minHeight: 6,
                    color: MkColors.royalViolet,
                    backgroundColor: MkColors.softPlum,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(const []),
        const SizedBox(height: 18),
        const MkSkeletonBox(
          height: 38,
          borderRadius: BorderRadius.all(Radius.circular(100)),
        ),
        const SizedBox(height: 20),
        const MkSkeletonBox(
          height: 240,
          borderRadius: BorderRadius.all(Radius.circular(28)),
        ),
        const SizedBox(height: 20),
        const MkSkeletonBox(
          height: 96,
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        const SizedBox(height: 12),
        const MkSkeletonBox(
          height: 96,
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
      ],
    );
  }

  Widget _buildHeader(List<YouTubeLesson> allLessons) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('STAGE ACADEMY & REPLAYS', style: MkTypography.eyebrow),
              const SizedBox(height: 4),
              Text(
                'Explore Videos',
                style: MkTypography.serifDisplayFont(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: MkColors.primaryInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MkPressScale(
              onTap: _isRefreshing ? null : _reloadVideos,
              child: Tooltip(
                message: 'Reload videos',
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color:
                        _isRefreshing ? MkColors.primaryInk : MkColors.pureWhite,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.softViolet.withValues(alpha: 0.12),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: _isRefreshing
                      ? (MediaQuery.disableAnimationsOf(context)
                          ? const Icon(
                              Icons.sync_rounded,
                              color: MkColors.pureWhite,
                              size: 20,
                            )
                          : const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  MkColors.pureWhite,
                                ),
                              ),
                            ))
                      : const Icon(
                          Icons.refresh_rounded,
                          color: MkColors.primaryInk,
                          size: 20,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            MkPressScale(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _searchOpen = !_searchOpen;
                  if (!_searchOpen) {
                    _searchQuery = '';
                    _searchController.clear();
                  }
                });
              },
              child: Tooltip(
                message: _searchOpen ? 'Close search' : 'Search videos',
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color:
                        _searchOpen ? MkColors.primaryInk : MkColors.pureWhite,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.softViolet.withValues(alpha: 0.12),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(
                    _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                    color:
                        _searchOpen ? MkColors.pureWhite : MkColors.primaryInk,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            MkPressScale(
              onTap: () => _openPlaylistsSheet(context, allLessons),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite,
                  borderRadius: MkRadii.pillAll,
                  boxShadow: [
                    BoxShadow(
                      color: MkColors.softViolet.withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.playlist_play_rounded,
                      color: MkColors.softViolet,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Playlists',
                      style: MkTypography.label.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: false,
      borderRadius: MkRadii.pillAll,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: MkTypography.bodyMedium.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: MkColors.primaryInk,
        ),
        decoration: InputDecoration(
          hintText: 'Search runway, Q&A, portfolio tips...',
          hintStyle: MkTypography.body.copyWith(
            fontSize: 13.5,
            color: MkColors.secondaryInk.withValues(alpha: 0.6),
          ),
          border: InputBorder.none,
          icon: const Icon(
            Icons.search_rounded,
            color: MkColors.softViolet,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryPills(
    List<YouTubeLesson> allLessons,
    String selectedCategory,
  ) {
    final categories = VideoCatalog.categoriesFor(allLessons);
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final cat = categories[i];
          final active = selectedCategory == cat;
          return MkPressScale(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedCategory = cat);
            },
            child: AnimatedContainer(
              duration: MkMotion.micro,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: active ? MkColors.primaryInk : MkColors.pureWhite,
                borderRadius: MkRadii.pillAll,
                boxShadow: [
                  BoxShadow(
                    color: (active ? MkColors.primaryInk : MkColors.softViolet)
                        .withValues(alpha: active ? 0.22 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  cat,
                  style: MkTypography.label.copyWith(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active
                        ? MkColors.pureWhite
                        : MkColors.secondaryInk.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturedHero(
    YouTubeLesson lesson,
    List<YouTubeLesson> playlist,
  ) {
    return MkPressScale(
      onTap: () => _openVideo(lesson, playlist: playlist),
      child: ClipRRect(
        borderRadius: MkRadii.organicTopLeft,
        child: Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: MkColors.primaryInk,
            borderRadius: MkRadii.organicTopLeft,
            boxShadow: [
              BoxShadow(
                color: MkColors.softViolet.withValues(alpha: 0.28),
                blurRadius: 34,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MkYouTubeThumbnail(
                youtubeIdOrUrl: lesson.youtubeId,
                primaryThumbnailUrl: lesson.customThumbnailUrl,
                fit: BoxFit.cover,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      MkColors.primaryInk.withValues(alpha: 0.92),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: MkColors.pureWhite.withValues(alpha: 0.18),
                            borderRadius: MkRadii.pillAll,
                            border: Border.all(
                              color: MkColors.pureWhite.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.smart_display_rounded,
                                color: MkColors.champagne,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                lesson.isLiveStream
                                    ? 'LIVE BROADCAST'
                                    : 'FEATURED MASTERCLASS',
                                style: MkTypography.eyebrow.copyWith(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: MkColors.pureWhite,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: MkColors.primaryInk.withValues(alpha: 0.75),
                            borderRadius: MkRadii.pillAll,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                color: _youtubeRed,
                                size: 15,
                              ),
                              Text(
                                lesson.durationLabel,
                                style: MkTypography.label.copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: MkColors.pureWhite,
                                ),
                              ),
                            ],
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
                                lesson.category.toUpperCase(),
                                style: MkTypography.eyebrow.copyWith(
                                  color: MkColors.champagne,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                lesson.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: MkTypography.serifDisplayFont(
                                  fontSize: 24,
                                  color: MkColors.pureWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: _youtubeRed,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Watch on YouTube in-app · ${lesson.views}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: MkTypography.caption.copyWith(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: MkColors.pureWhite
                                            .withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: MkColors.pureWhite.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MkColors.pureWhite.withValues(alpha: 0.55),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: MkColors.pureWhite,
                            size: 30,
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

  Widget _buildContinueWatching(
    List<YouTubeLesson> items,
    List<YouTubeLesson> playlist,
    VideosState videoState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Continue Watching',
          style: MkTypography.serifDisplayFont(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: MkColors.primaryInk,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) {
              final v = items[i];
              final progress = videoState.progressFor(v);
              return MkPressScale(
                onTap: () => _openVideo(v, playlist: playlist),
                child: Container(
                  width: 235,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: MkColors.pureWhite.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: MkColors.pureWhite, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: MkColors.softViolet.withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 96,
                          height: 108,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              MkYouTubeThumbnail(
                                youtubeIdOrUrl: v.youtubeId,
                                primaryThumbnailUrl: v.customThumbnailUrl,
                                fit: BoxFit.cover,
                              ),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: MkColors.pureWhite,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              v.category.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MkTypography.eyebrow.copyWith(
                                fontSize: 9,
                                color: MkColors.softViolet,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              v.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: MkTypography.bodyMedium.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: MkRadii.pillAll,
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 4,
                                backgroundColor: MkColors.border,
                                valueColor: const AlwaysStoppedAnimation(
                                  MkColors.softViolet,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${(progress * 100).toInt()}% watched',
                              style: MkTypography.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: MkColors.secondaryInk,
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildVideoRowCard(
    YouTubeLesson v,
    List<YouTubeLesson> playlist,
    VideosState videoState,
  ) {
    final isBookmarked = videoState.isBookmarked(v.id);
    return MkPressScale(
      onTap: () => _openVideo(v, playlist: playlist),
      child: MkGlassSurface(
        variant: MkGlassVariant.pastelFrosted,
        enableBlur: false,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 118,
                height: 84,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MkYouTubeThumbnail(
                      youtubeIdOrUrl: v.youtubeId,
                      primaryThumbnailUrl: v.customThumbnailUrl,
                      fit: BoxFit.cover,
                    ),
                    Container(
                      color: Colors.black.withValues(alpha: 0.18),
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: MkColors.pureWhite.withValues(alpha: 0.5),
                          ),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: MkColors.pureWhite,
                          size: 20,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          v.durationLabel,
                          style: MkTypography.label.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: MkColors.pureWhite,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color:
                                MkColors.pearlLavender.withValues(alpha: 0.35),
                            borderRadius: MkRadii.pillAll,
                          ),
                          child: Text(
                            v.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.label.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: MkColors.royalViolet,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(videosControllerProvider.notifier)
                              .toggleBookmark(v.id);
                        },
                        child: Icon(
                          isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: isBookmarked
                              ? MkColors.softViolet
                              : MkColors.secondaryInk.withValues(alpha: 0.5),
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    v.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.bodyMedium.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${v.instructor} · ${v.views}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: MkColors.secondaryInk,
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

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: MkColors.pureWhite.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: MkColors.pearlLavender.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.video_library_outlined,
              color: MkColors.softViolet,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No videos found',
            style: MkTypography.serifDisplayFont(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: MkColors.primaryInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try clearing filters or searching a different keyword.',
            textAlign: TextAlign.center,
            style: MkTypography.body.copyWith(
              fontSize: 13,
              color: MkColors.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }

  void _openPlaylistsSheet(
    BuildContext context,
    List<YouTubeLesson> allLessons,
  ) {
    final grouped = <String, List<YouTubeLesson>>{};
    for (final lesson in allLessons) {
      grouped.putIfAbsent(lesson.category, () => <YouTubeLesson>[]).add(lesson);
    }

    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'EDITION TRACKS',
      title: 'Curated Playlists',
      child: grouped.isEmpty
          ? Text(
              'Playlists will appear once videos are published for this edition.',
              style: MkTypography.body.copyWith(
                fontSize: 13,
                color: MkColors.secondaryInk,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Published video collections from the Miss Karnataka team.',
                  style: MkTypography.body.copyWith(
                    fontSize: 13,
                    color: MkColors.secondaryInk,
                  ),
                ),
                const SizedBox(height: 16),
                for (final entry in grouped.entries) ...[
                  _playlistTile(
                    entry.key,
                    '${entry.value.length} ${entry.value.length == 1 ? 'video' : 'videos'} · ${entry.value.first.title}',
                    Icons.playlist_play_rounded,
                    MkColors.softViolet,
                    () {
                      Navigator.of(context, rootNavigator: true).maybePop();
                      _openVideo(entry.value.first, playlist: entry.value);
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }

  Widget _playlistTile(
    String title,
    String subtitle,
    IconData icon,
    Color accent,
    VoidCallback onTap,
  ) {
    return MkPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MkColors.pureWhite,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: MkColors.softViolet.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: MkTypography.cardTitle.copyWith(fontSize: 14),
                  ),
                  Text(
                    subtitle,
                    style: MkTypography.caption.copyWith(
                      fontSize: 11.5,
                      color: MkColors.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: MkColors.secondaryInk,
            ),
          ],
        ),
      ),
    );
  }
}
