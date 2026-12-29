import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../home/data/models/public_models.dart';
import '../../../home/data/repositories/public_discovery_repository.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../videos/data/models/video_models.dart';
import '../../../videos/presentation/providers/videos_provider.dart';
import '../../../videos/presentation/screens/video_watch_screen.dart';
import '../../../videos/presentation/widgets/mk_youtube_thumbnail.dart';

final liveBroadcastProvider =
    FutureProvider.autoDispose.family<LiveBroadcast?, String>((ref, eventId) {
  return ref.watch(publicDiscoveryRepositoryProvider).getBroadcast(eventId);
});

class LiveExperienceScreen extends ConsumerWidget {
  const LiveExperienceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventId = ref.watch(selectedEditionIdProvider);
    final homeData = ref.watch(homeViewModelProvider).dataOrNull;

    return Scaffold(
      backgroundColor: MkColors.primaryInk,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MkColors.softViolet.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: eventId == null
                ? Column(
                    children: [
                      _stageHeader(context, isLive: false, label: 'STAGE'),
                      const Expanded(
                        child: MkEmptyState(
                          title: 'No Edition Selected',
                          message: 'Select a Miss Karnataka edition from Home.',
                        ),
                      ),
                    ],
                  )
                : ref.watch(liveBroadcastProvider(eventId)).when(
                      loading: () => Column(
                        children: [
                          _stageHeader(context, isLive: false, label: 'STAGE'),
                          const Expanded(child: MkDashboardSkeleton()),
                        ],
                      ),
                      error: (err, _) => Column(
                        children: [
                          _stageHeader(context, isLive: false, label: 'STAGE'),
                          Expanded(
                            child: MkErrorState(
                              title: 'Could Not Load Broadcast',
                              message: ErrorMapper.fromObject(err).message,
                              onRetry: () =>
                                  ref.invalidate(liveBroadcastProvider(eventId)),
                            ),
                          ),
                        ],
                      ),
                      data: (broadcast) {
                        final schedules =
                            homeData?.homeFeed.upcomingSchedules ?? const [];
                        final announcements =
                            homeData?.homeFeed.announcements ?? const [];

                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 36),
                          child: MkContentWidth(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _stageHeader(
                                    context,
                                    isLive: broadcast?.isLive == true,
                                    label: broadcast?.isLive == true
                                        ? 'LIVE NOW'
                                        : (broadcast?.state
                                                .replaceAll('_', ' ') ??
                                            'STAGE'),
                                  ),
                                  const SizedBox(height: 10),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    child: broadcast == null
                                        ? Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(24),
                                            decoration: BoxDecoration(
                                              color: MkColors.pureWhite
                                                  .withValues(alpha: 0.06),
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                              border: Border.all(
                                                color: MkColors.pureWhite
                                                    .withValues(alpha: 0.12),
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                const Icon(
                                                  Icons.live_tv_outlined,
                                                  color: MkColors.champagne,
                                                  size: 40,
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  'No Live Broadcast Scheduled',
                                                  textAlign: TextAlign.center,
                                                  style: MkTypography
                                                      .serifDisplayFont(
                                                    color: MkColors.pureWhite,
                                                    fontSize: 22,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  'Official YouTube Live streams for this edition will appear here.',
                                                  textAlign: TextAlign.center,
                                                  style: MkTypography.body
                                                      .copyWith(
                                                    color: MkColors
                                                        .pearlLavender,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Demo 220px Video Player Stage Card
                                              GestureDetector(
                                                onTap: () => _openInAppVideo(
                                                  context,
                                                  ref,
                                                  broadcast,
                                                  homeData
                                                      ?.selectedEdition.title,
                                                ),
                                                child: Container(
                                                  width: double.infinity,
                                                  height: 224,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            24),
                                                    gradient:
                                                        const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
                                                      colors: [
                                                        MkColors.deepRoyalPlum,
                                                        MkColors.midnightIndigo,
                                                      ],
                                                    ),
                                                    border: Border.all(
                                                      color: broadcast.isLive
                                                          ? MkColors.liveCoral
                                                              .withValues(
                                                                  alpha: 0.5)
                                                          : MkColors.champagne
                                                              .withValues(
                                                                  alpha: 0.35),
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withValues(
                                                                alpha: 0.4),
                                                        blurRadius: 30,
                                                        offset:
                                                            const Offset(0, 15),
                                                      ),
                                                    ],
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            23),
                                                    child: Stack(
                                                      fit: StackFit.expand,
                                                      children: [
                                                        MkYouTubeThumbnail(
                                                          youtubeIdOrUrl:
                                                              broadcast
                                                                  .youtubeVideoId,
                                                          fit: BoxFit.cover,
                                                        ),
                                                        DecoratedBox(
                                                          decoration:
                                                              BoxDecoration(
                                                            gradient:
                                                                LinearGradient(
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                              colors: [
                                                                Colors.black
                                                                    .withValues(
                                                                        alpha:
                                                                            0.2),
                                                                MkColors
                                                                    .midnightIndigo
                                                                    .withValues(
                                                                        alpha:
                                                                            0.88),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                        Center(
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(16),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: MkColors
                                                                .pureWhite
                                                                .withValues(
                                                                    alpha: 0.2),
                                                            shape:
                                                                BoxShape.circle,
                                                            border: Border.all(
                                                              color: MkColors
                                                                  .pureWhite
                                                                  .withValues(
                                                                      alpha:
                                                                          0.5),
                                                            ),
                                                          ),
                                                          child: const Icon(
                                                            Icons
                                                                .play_arrow_rounded,
                                                            color: MkColors
                                                                .pureWhite,
                                                            size: 36,
                                                          ),
                                                        ),
                                                      ),
                                                      Positioned(
                                                        bottom: 16,
                                                        left: 18,
                                                        right: 18,
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              broadcast.title,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: MkTypography
                                                                  .serifDisplayFont(
                                                                color: MkColors
                                                                    .pureWhite,
                                                                fontSize: 22,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 2),
                                                            Text(
                                                              broadcast.plannedStartAt !=
                                                                      null
                                                                  ? '${homeData?.selectedEdition.title ?? 'Miss Karnataka'} · ${DateFormat('d MMM • h:mm a').format(broadcast.plannedStartAt!.toLocal())}'
                                                                  : homeData
                                                                          ?.selectedEdition
                                                                          .title ??
                                                                      'Miss Karnataka Official Stage',
                                                              style: MkTypography
                                                                  .label
                                                                  .copyWith(
                                                                color: MkColors
                                                                    .champagne,
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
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
                                              const SizedBox(height: 16),
                                              MkPrimaryButton(
                                                label: broadcast.isLive
                                                    ? 'Watch Official Live Stream'
                                                    : broadcast.hasReplay
                                                        ? 'Watch Official Replay'
                                                        : 'Watch Stage Stream',
                                                onDark: true,
                                                icon: Icons.play_arrow_rounded,
                                                onPressed: () =>
                                                    _openInAppVideo(
                                                  context,
                                                  ref,
                                                  broadcast,
                                                  homeData
                                                      ?.selectedEdition.title,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                  if (announcements.isNotEmpty) ...[
                                    const SizedBox(height: 24),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
                                      child: MkStaggeredEntrance(
                                        index: 1,
                                        child: Container(
                                          padding: const EdgeInsets.all(18),
                                          decoration: BoxDecoration(
                                            color: MkColors.pureWhite
                                                .withValues(alpha: 0.06),
                                            borderRadius:
                                                BorderRadius.circular(24),
                                            border: Border.all(
                                              color: MkColors.pureWhite
                                                  .withValues(alpha: 0.1),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'STAGE UPDATES',
                                                style: MkTypography.eyebrow
                                                    .copyWith(
                                                  color: MkColors.champagne,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              ...announcements.map(
                                                (a) => Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: 12),
                                                  child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Container(
                                                        width: 30,
                                                        height: 30,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: MkColors
                                                              .champagne
                                                              .withValues(
                                                                  alpha: 0.18),
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                        child: const Icon(
                                                          Icons
                                                              .verified_rounded,
                                                          color: MkColors
                                                              .champagne,
                                                          size: 15,
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                          width: 12),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              a.title,
                                                              style: MkTypography
                                                                  .label
                                                                  .copyWith(
                                                                color: MkColors
                                                                    .champagne,
                                                                fontSize: 11,
                                                              ),
                                                            ),
                                                            if (a.bodyText
                                                                .isNotEmpty)
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        top: 2),
                                                                child: Text(
                                                                  a.bodyText,
                                                                  style: MkTypography
                                                                      .body
                                                                      .copyWith(
                                                                    color: MkColors
                                                                        .pureWhite,
                                                                    fontSize:
                                                                        13,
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
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (schedules.isNotEmpty) ...[
                                    const SizedBox(height: 22),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
                                      child: MkSectionHeader(
                                        eyebrow: 'UPCOMING',
                                        title: 'Stage Schedule',
                                        onDark: true,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
                                      child: Column(
                                        children: schedules
                                            .take(4)
                                            .map(
                                              (s) => Padding(
                                                padding:
                                                    const EdgeInsets.only(
                                                  bottom: MkSpacing.xs,
                                                ),
                                                child: Container(
                                                  padding: MkSpacing
                                                      .compactCardPadding,
                                                  decoration: BoxDecoration(
                                                    color: MkColors.pureWhite
                                                        .withValues(
                                                            alpha: 0.08),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18),
                                                    border: Border.all(
                                                      color: MkColors.pureWhite
                                                          .withValues(
                                                              alpha: 0.12),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          s.title,
                                                          style: MkTypography
                                                              .bodyMedium
                                                              .copyWith(
                                                            color: MkColors
                                                                .pureWhite,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        DateFormat(
                                                                'd MMM • h:mm a')
                                                            .format(s.startsAt
                                                                .toLocal()),
                                                        style: MkTypography
                                                            .caption
                                                            .copyWith(
                                                          color: MkColors
                                                              .champagne,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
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
      ),
    );
  }

  Widget _stageHeader(
    BuildContext context, {
    required bool isLive,
    required String label,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => MkNavigation.popOrGo(
              context,
              fallbackPath: RoutePaths.events,
            ),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MkColors.pureWhite.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: MkColors.pureWhite.withValues(alpha: 0.2),
                ),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: MkColors.pureWhite,
                size: 20,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isLive
                  ? MkColors.liveCoral
                  : MkColors.pureWhite.withValues(alpha: 0.12),
              borderRadius: MkRadii.pillAll,
              boxShadow: isLive
                  ? [
                      BoxShadow(
                        color: MkColors.liveCoral.withValues(alpha: 0.45),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLive) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: MkColors.pureWhite,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: MkColors.pureWhite,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: MkColors.pureWhite.withValues(alpha: 0.1),
              borderRadius: MkRadii.pillAll,
              border: Border.all(
                color: MkColors.pureWhite.withValues(alpha: 0.2),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  color: MkColors.champagne,
                  size: 14,
                ),
                SizedBox(width: 5),
                Text(
                  'STAGE',
                  style: TextStyle(
                    color: MkColors.pureWhite,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openInAppVideo(
    BuildContext context,
    WidgetRef ref,
    LiveBroadcast broadcast,
    String? editionTitle,
  ) {
    final lesson = VideoCatalog.fromBroadcast(
      broadcast,
      editionTitle: editionTitle,
    );
    if (lesson == null) {
      MkDialogs.showSnackBar(
        context,
        'Broadcast video stream is not available yet.',
        isError: true,
      );
      return;
    }

    HapticFeedback.lightImpact();
    final playlist = ref.read(videoLessonsProvider);
    final combinedPlaylist = [
      lesson,
      ...playlist.where((item) => item.id != lesson.id),
    ];

    Navigator.of(context, rootNavigator: true).push<void>(
      MkPastelPageRoute<void>(
        page: VideoWatchScreen(
          initialLesson: lesson,
          playlist: combinedPlaylist,
        ),
      ),
    );
  }
}
