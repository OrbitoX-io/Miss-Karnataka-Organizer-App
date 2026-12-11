import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../home/data/models/public_models.dart';
import '../../../home/data/repositories/public_discovery_repository.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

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
      appBar: const MkAppBar(
        title: 'Live Stage',
        subtitle: 'Official Broadcast',
      ),
      body: eventId == null
          ? const MkEmptyState(
              title: 'No Edition Selected',
              message: 'Select a Miss Karnataka edition from Home.',
            )
          : ref.watch(liveBroadcastProvider(eventId)).when(
                loading: () => const MkDashboardSkeleton(),
                error: (err, _) => MkErrorState(
                  title: 'Could Not Load Broadcast',
                  message: ErrorMapper.fromObject(err).message,
                  onRetry: () => ref.invalidate(liveBroadcastProvider(eventId)),
                ),
                data: (broadcast) {
                  final schedules =
                      homeData?.homeFeed.upcomingSchedules ?? const [];
                  final announcements =
                      homeData?.homeFeed.announcements ?? const [];

                  return MkPageScroll(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (broadcast == null)
                          const MkEmptyState(
                            title: 'No Live Broadcast Scheduled',
                            message:
                                'When organizers publish an official YouTube Live stream for this edition, it will appear here.',
                            icon: Icons.live_tv_outlined,
                          )
                        else ...[
                          MkStaggeredEntrance(
                            index: 0,
                            child: MkRoyalCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MkStatusBadge(
                                    label: broadcast.isLive
                                        ? 'LIVE NOW'
                                        : broadcast.state.replaceAll('_', ' '),
                                    tone: broadcast.isLive
                                        ? MkBadgeTone.error
                                        : MkBadgeTone.gold,
                                  ),
                                  const SizedBox(height: MkSpacing.sm),
                                  Text(
                                    broadcast.title,
                                    style: MkTypography.pageTitle.copyWith(
                                      color: MkColors.ivory,
                                    ),
                                  ),
                                  if (broadcast.plannedStartAt != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Scheduled: ${DateFormat('d MMM y • h:mm a').format(broadcast.plannedStartAt!.toLocal())} IST',
                                      style: MkTypography.body.copyWith(
                                        color: MkColors.inkOnDarkMuted,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: MkSpacing.md),
                                  Container(
                                    height: 168,
                                    decoration: BoxDecoration(
                                      color: MkColors.deepPlumElevated,
                                      borderRadius: MkRadii.lgAll,
                                      border: Border.all(
                                        color: MkColors.mutedGold
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.play_circle_fill_rounded,
                                            size: 56,
                                            color: MkColors.softGold,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'YouTube Stream ID: ${broadcast.youtubeVideoId}',
                                            style:
                                                MkTypography.caption.copyWith(
                                              color: MkColors.inkOnDarkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: MkSpacing.md),
                                  MkPrimaryButton(
                                    label: broadcast.isLive
                                        ? 'Watch Official Live Stream'
                                        : broadcast.hasReplay
                                            ? 'Watch Official Replay'
                                            : 'Open Stream on YouTube',
                                    onDark: true,
                                    icon: Icons.open_in_new_rounded,
                                    onPressed: () => _openYouTube(
                                      context,
                                      broadcast.youtubeVideoId,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: MkSpacing.lg),
                        const MkInfoBanner(
                          title: 'Interactive Broadcast Features',
                          message:
                              'Moderated live chat and interactive audience polls are not enabled on the current backend API. Official updates appear in Announcements below.',
                          icon: Icons.info_outline_rounded,
                          tintColor: MkColors.softPlum,
                          iconColor: MkColors.primaryPlum,
                        ),
                        if (announcements.isNotEmpty) ...[
                          const SizedBox(height: MkSpacing.lg),
                          const MkSectionHeader(
                            eyebrow: 'BULLETIN',
                            title: 'Official Announcements',
                          ),
                          const SizedBox(height: MkSpacing.xs),
                          ...announcements.map(
                            (a) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: MkSpacing.xs),
                              child: MkCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(a.title,
                                        style: MkTypography.cardTitle),
                                    if (a.bodyText.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(a.bodyText,
                                          style: MkTypography.body),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (schedules.isNotEmpty) ...[
                          const SizedBox(height: MkSpacing.lg),
                          const MkSectionHeader(
                            eyebrow: 'UPCOMING',
                            title: 'Stage Schedule',
                          ),
                          const SizedBox(height: MkSpacing.xs),
                          ...schedules.take(4).map(
                                (s) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: MkSpacing.xs,
                                  ),
                                  child: MkCard(
                                    padding: MkSpacing.compactCardPadding,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            s.title,
                                            style: MkTypography.bodyMedium,
                                          ),
                                        ),
                                        Text(
                                          DateFormat('d MMM • h:mm a')
                                              .format(s.startsAt.toLocal()),
                                          style: MkTypography.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ],
                    ),
                  );
                },
              ),
    );
  }

  Future<void> _openYouTube(BuildContext context, String videoId) async {
    final uri = Uri.https('www.youtube.com', '/watch', {'v': videoId});
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      MkDialogs.showSnackBar(
        context,
        'Could not launch YouTube player.',
        isError: true,
      );
    }
  }
}
