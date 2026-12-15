import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_public_image.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';
import 'home_header.dart';

/// Image-led 16:9 Live Broadcast feature with official YouTube thumbnail
/// support, sculpted pageant-stage lighting artwork fallback, and legible
/// contrast scrim over real broadcast metadata.
class LiveBroadcastFeature extends StatelessWidget {
  const LiveBroadcastFeature({
    super.key,
    required this.broadcast,
    required this.onTap,
  });

  final LiveBroadcast broadcast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLive = broadcast.isLive;
    final hasReplay = broadcast.hasReplay;
    final statusLabel = isLive
        ? 'LIVE NOW'
        : hasReplay
            ? 'REPLAY'
            : 'SCHEDULED';
    final timeLabel = broadcast.plannedStartAt != null
        ? DateFormat('d MMM y · h:mm a')
            .format(broadcast.plannedStartAt!.toLocal())
        : isLive
            ? 'Streaming on Miss Karnataka Live Stage'
            : hasReplay
                ? 'Official replay ready to watch'
                : 'Upcoming live stage event';
    final ctaLabel = isLive
        ? 'Watch Live'
        : hasReplay
            ? 'Watch Replay'
            : 'Live Stage';
    final hasYoutubeId = RegExp(r'^[a-zA-Z0-9_-]{6,20}$')
        .hasMatch(broadcast.youtubeVideoId.trim());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeading(
          eyebrow: 'STAGE STREAM',
          title: 'Live Broadcast',
        ),
        const SizedBox(height: 12),
        MkPressScale(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: MkRadii.organicTopLeft,
              border: Border.all(
                color: MkColors.pureWhite.withValues(alpha: 0.45),
              ),
              boxShadow: MkShadows.pastelLifted,
            ),
            child: ClipRRect(
              borderRadius: MkRadii.organicTopLeft,
              child: Material(
                color: MkColors.midnightIndigo,
                child: InkWell(
                  onTap: onTap,
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasYoutubeId)
                          CachedNetworkImage(
                            imageUrl:
                                'https://img.youtube.com/vi/${broadcast.youtubeVideoId.trim()}/hqdefault.jpg',
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const _BroadcastStageArt(),
                            errorWidget: (_, __, ___) =>
                                const _BroadcastStageArt(),
                          )
                        else
                          const _BroadcastStageArt(),
                        const Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.0, 0.42, 1.0],
                                colors: [
                                  Color(0x4711132B),
                                  Color(0x1C29204B),
                                  Color(0xF011132B),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MkGlassSurface(
                                variant: MkGlassVariant.darkFrosted,
                                borderRadius: MkRadii.pillAll,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isLive)
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFFF6E7F),
                                          shape: BoxShape.circle,
                                        ),
                                      )
                                    else
                                      const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 13,
                                        color: MkColors.pearlLavender,
                                      ),
                                    const SizedBox(width: 5),
                                    Text(
                                      statusLabel,
                                      style: const TextStyle(
                                        color: MkColors.pureWhite,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          broadcast.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: MkTypography.serifDisplayFont(
                                            color: MkColors.pureWhite,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w600,
                                            height: 1.12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          timeLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: MkTypography.caption.copyWith(
                                            color: MkColors.pearlLavender,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  MkFloatingPill(
                                    label: ctaLabel,
                                    icon: Icons.arrow_forward_rounded,
                                    isChampagne: true,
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
            ),
          ),
        ),
      ],
    );
  }
}

/// Custom-painted abstract pageant stage curtain & spotlight artwork used only
/// when an official thumbnail URL fails or is offline.
class _BroadcastStageArt extends StatelessWidget {
  const _BroadcastStageArt();

  @override
  Widget build(BuildContext context) {
    return MkEditorialAssetImage(
      assetPath: MkEditorialAssets.eventGala,
      fallback: CustomPaint(
        painter: _BroadcastStagePainter(),
      ),
    );
  }
}

class _BroadcastStagePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF51417F),
            Color(0xFF29204B),
            Color(0xFF11132B),
          ],
        ).createShader(rect),
    );

    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.2),
      size.width * 0.42,
      Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0x4DA58BE2),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.72, size.height * 0.2),
            radius: size.width * 0.42,
          ),
        ),
    );

    // Stage light cone from top center-right
    final beam = Path()
      ..moveTo(size.width * 0.56, 0)
      ..lineTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.94, size.height)
      ..lineTo(size.width * 0.28, size.height)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x38D7B982),
            Color(0x14A58BE2),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // Horizon stage floor accent line
    final horizonY = size.height * 0.66;
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Colors.transparent,
            Color(0x66D7B982),
            Colors.transparent,
          ],
        ).createShader(rect)
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hairline-separated editorial calendar agenda with sculptural date column,
/// refined type/title hierarchy, and tap affordances.
class UpcomingEventsSection extends StatelessWidget {
  const UpcomingEventsSection({
    super.key,
    required this.schedules,
    required this.editionLabel,
    required this.repo,
    required this.onViewAll,
    required this.onEventTap,
  });

  final List<ScheduleItem> schedules;
  final String editionLabel;
  final PublicDiscoveryRepository repo;
  final VoidCallback onViewAll;
  final ValueChanged<ScheduleItem> onEventTap;

  @override
  Widget build(BuildContext context) {
    final items = schedules.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeading(
          eyebrow: 'CALENDAR',
          title: 'Upcoming Events',
          actionLabel: 'View All',
          onAction: onViewAll,
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 2),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: MkColors.border),
                bottom: BorderSide(color: MkColors.border),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The schedule is being prepared',
                  style: MkTypography.cardTitle.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  editionLabel.isNotEmpty
                      ? 'Official audition & event dates for $editionLabel will appear once published.'
                      : 'Official event dates will appear here once published.',
                  style: MkTypography.caption.copyWith(
                    color: MkColors.secondaryInk,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else
          MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            enableBlur: true,
            blurSigma: 14,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shadows: MkShadows.pastelSoft,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: MkColors.pearlLavender.withValues(alpha: 0.7),
                    ),
                  _EditorialEventRow(
                    item: items[i],
                    repo: repo,
                    onTap: () => onEventTap(items[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _EditorialEventRow extends StatelessWidget {
  const _EditorialEventRow({
    required this.item,
    required this.repo,
    required this.onTap,
  });

  final ScheduleItem item;
  final PublicDiscoveryRepository repo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final local = item.startsAt.toLocal();
    final now = DateTime.now();
    final isHappeningNow =
        !now.isBefore(item.startsAt) && now.isBefore(item.endsAt);
    final isPast = now.isAfter(item.endsAt);
    final hasBanner =
        item.bannerAssetId != null && item.bannerAssetId!.trim().isNotEmpty;

    return Semantics(
      button: true,
      label: '${item.title}, ${DateFormat('d MMM, h:mm a').format(local)}',
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 48,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('MMM').format(local).toUpperCase(),
                      style: MkTypography.eyebrow.copyWith(
                        color: MkColors.mutedGold,
                        fontSize: 9.5,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      DateFormat('dd').format(local),
                      style: MkTypography.serifDisplayFont(
                        color: MkColors.primaryInk,
                        fontSize: 27,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: MkColors.border,
              ),
              const SizedBox(width: 14),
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
                          item.scheduleType.replaceAll('_', ' '),
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.secondaryInk,
                            fontSize: 9,
                            letterSpacing: 1.1,
                          ),
                        ),
                        if (isHappeningNow)
                          Text(
                            '· LIVE NOW',
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.error,
                              fontSize: 9,
                              letterSpacing: 0.9,
                            ),
                          )
                        else if (isPast)
                          Text(
                            '· COMPLETED',
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.inkSubtle,
                              fontSize: 9,
                              letterSpacing: 0.9,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.cardTitle.copyWith(
                        fontSize: 15,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        DateFormat('h:mm a').format(local),
                        if (item.venueDetails?.trim().isNotEmpty ?? false)
                          item.venueDetails!.trim(),
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.secondaryInk,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: MkRadii.mdAll,
                child: hasBanner
                    ? MkPublicImage(
                        imageUrl: repo.publicMediaUrl(item.bannerAssetId!),
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => MkEditorialAssetImage(
                          assetPath: MkEditorialAssets.forScheduleType(
                            item.scheduleType,
                            seed: item.id.hashCode,
                          ),
                          width: 52,
                          height: 52,
                        ),
                        errorWidget: (_, __, ___) => MkEditorialAssetImage(
                          assetPath: MkEditorialAssets.forScheduleType(
                            item.scheduleType,
                            seed: item.id.hashCode,
                          ),
                          width: 52,
                          height: 52,
                        ),
                      )
                    : MkEditorialAssetImage(
                        assetPath: MkEditorialAssets.forScheduleType(
                          item.scheduleType,
                          seed: item.id.hashCode,
                        ),
                        width: 52,
                        height: 52,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial typographic announcements list ("Official Dispatches").
class AnnouncementsSection extends StatelessWidget {
  const AnnouncementsSection({
    super.key,
    required this.announcements,
  });

  final List<PublicContentItem> announcements;

  @override
  Widget build(BuildContext context) {
    final items = announcements.take(3).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeading(
          eyebrow: 'OFFICIAL DISPATCHES',
          title: 'Announcements',
        ),
        const SizedBox(height: 10),
        MkGlassSurface(
          variant: MkGlassVariant.pastelFrosted,
          enableBlur: true,
          blurSigma: 14,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shadows: MkShadows.pastelSoft,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    color: MkColors.pearlLavender.withValues(alpha: 0.7),
                  ),
                InkWell(
                  onTap: () => _showAnnouncementSheet(context, items[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
                              style: MkTypography.eyebrow.copyWith(
                                color: MkColors.mutedGold,
                                fontSize: 9,
                                letterSpacing: 1.1,
                              ),
                            ),
                            if (items[i].updatedAt != null) ...[
                              const Text(
                                '·',
                                style: TextStyle(color: MkColors.inkSubtle),
                              ),
                              Text(
                                DateFormat('d MMM y')
                                    .format(items[i].updatedAt!.toLocal()),
                                style: MkTypography.caption.copyWith(
                                  fontSize: 11,
                                  color: MkColors.secondaryInk,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          items[i].title,
                          style:
                              MkTypography.cardTitle.copyWith(fontSize: 14.5),
                        ),
                        if (items[i].bodyText.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            items[i].bodyText.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.body.copyWith(
                              color: MkColors.secondaryInk,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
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

  void _showAnnouncementSheet(BuildContext context, PublicContentItem item) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: item.contentType.toUpperCase(),
      title: item.title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.updatedAt != null) ...[
            Text(
              'Published ${DateFormat('d MMMM y').format(item.updatedAt!.toLocal())}',
              style: MkTypography.caption,
            ),
            const SizedBox(height: MkSpacing.sm),
          ],
          Text(
            item.bodyText.trim().isNotEmpty
                ? item.bodyText.trim()
                : 'Official edition dispatch from Miss Karnataka organizers.',
            style: MkTypography.body.copyWith(
              color: MkColors.primaryInk,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial lookbook portrait strip for titleholders and winners.
class WinnersSection extends StatelessWidget {
  const WinnersSection({
    super.key,
    required this.winners,
    required this.editionLabel,
    required this.repo,
  });

  final List<WinnerItem> winners;
  final String editionLabel;
  final PublicDiscoveryRepository repo;

  @override
  Widget build(BuildContext context) {
    if (winners.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeading(
          eyebrow: 'REIGNING COURT',
          title: 'Titleholders & Winners',
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < winners.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                _LookbookWinnerTile(
                  winner: winners[i],
                  editionLabel: editionLabel,
                  repo: repo,
                  onTap: () =>
                      _showWinnerDetail(context, winners[i], editionLabel),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showWinnerDetail(
    BuildContext context,
    WinnerItem winner,
    String editionLabel,
  ) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: winner.title.toUpperCase(),
      title: winner.fullName,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (editionLabel.trim().isNotEmpty) ...[
            MkStatusBadge(
              label: editionLabel.trim(),
              tone: MkBadgeTone.gold,
              compact: true,
            ),
            const SizedBox(height: MkSpacing.sm),
          ],
          Text(
            winner.bio?.trim().isNotEmpty ?? false
                ? winner.bio!.trim()
                : 'Official Miss Karnataka titleholder.',
            style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
          ),
        ],
      ),
    );
  }
}

class _LookbookWinnerTile extends StatelessWidget {
  const _LookbookWinnerTile({
    required this.winner,
    required this.editionLabel,
    required this.repo,
    required this.onTap,
  });

  final WinnerItem winner;
  final String editionLabel;
  final PublicDiscoveryRepository repo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        winner.photoAssetId != null && winner.photoAssetId!.trim().isNotEmpty;

    return SizedBox(
      width: 158,
      child: MkPressScale(
        child: InkWell(
          onTap: onTap,
          borderRadius: MkRadii.lgAll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(10),
                ),
                child: SizedBox(
                  width: 158,
                  height: 184,
                  child: hasPhoto
                      ? MkPublicImage(
                          imageUrl: repo.publicMediaUrl(winner.photoAssetId!),
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _EditorialPortraitFrame(
                            fullName: winner.fullName,
                            placement: winner.placement,
                          ),
                          errorWidget: (_, __, ___) => _EditorialPortraitFrame(
                            fullName: winner.fullName,
                            placement: winner.placement,
                          ),
                        )
                      : _EditorialPortraitFrame(
                          fullName: winner.fullName,
                          placement: winner.placement,
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                winner.title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.eyebrow.copyWith(
                  color: MkColors.mutedGold,
                  fontSize: 9,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                winner.fullName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.serifDisplayFont(
                  fontSize: 15.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: MkColors.primaryInk,
                ),
              ),
              if (winner.bio?.trim().isNotEmpty ?? false) ...[
                const SizedBox(height: 2),
                Text(
                  winner.bio!.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.caption.copyWith(
                    color: MkColors.secondaryInk,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialPortraitFrame extends StatelessWidget {
  const _EditorialPortraitFrame({
    required this.fullName,
    required this.placement,
  });

  final String fullName;
  final int placement;

  @override
  Widget build(BuildContext context) {
    final initial =
        fullName.trim().isNotEmpty ? fullName.trim().characters.first : 'M';
    return Stack(
      fit: StackFit.expand,
      children: [
        MkEditorialAssetImage(
          assetPath: MkEditorialAssets.forWinner(
            index: placement,
            seed: fullName,
          ),
          alignment: const Alignment(0, -0.35),
          fallback: Container(
            decoration: const BoxDecoration(
              gradient: MkGradients.luminousNight,
            ),
            child: Center(
              child: Text(
                initial.toUpperCase(),
                style: MkTypography.serifDisplayFont(
                  color: MkColors.champagne,
                  fontSize: 44,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.55, 1.0],
              colors: [
                Colors.transparent,
                Color(0x551A1730),
              ],
            ),
          ),
        ),
        Positioned(
          right: 12,
          top: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: MkColors.primaryInk.withValues(alpha: 0.65),
              borderRadius: MkRadii.pillAll,
            ),
            child: Text(
              '0$placement',
              style: MkTypography.serifDisplayFont(
                color: MkColors.champagne,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Restrained horizontal brand strip using uniform logo dimensions when
/// approved logo assets exist, or pure typographic marks without placeholder
/// icons when absent.
class SponsorsSection extends StatelessWidget {
  const SponsorsSection({
    super.key,
    required this.sponsors,
    required this.repo,
    required this.onPartnerInquiry,
  });

  final List<SponsorItem> sponsors;
  final PublicDiscoveryRepository repo;
  final VoidCallback onPartnerInquiry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeading(
          eyebrow: 'PATRONS & PARTNERS',
          title: 'Sponsors',
          actionLabel: 'Partner Inquiry',
          onAction: onPartnerInquiry,
        ),
        const SizedBox(height: 12),
        if (sponsors.isEmpty)
          InkWell(
            onTap: onPartnerInquiry,
            borderRadius: MkRadii.smAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Interested in partnering with Miss Karnataka?',
                      style: MkTypography.body.copyWith(
                        color: MkColors.secondaryInk,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Get in touch',
                    style: MkTypography.caption.copyWith(
                      color: MkColors.primaryPlum,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: MkColors.primaryPlum,
                  ),
                ],
              ),
            ),
          )
        else
          Wrap(
            spacing: 20,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final sponsor in sponsors)
                InkWell(
                  onTap: () => _showSponsorDetailSheet(context, sponsor, repo),
                  borderRadius: MkRadii.smAll,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (sponsor.logoAssetId != null &&
                            sponsor.logoAssetId!.isNotEmpty) ...[
                          Container(
                            width: 48,
                            height: 32,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: MkColors.surface,
                              borderRadius: MkRadii.smAll,
                              border: Border.all(color: MkColors.border),
                            ),
                            child: MkPublicImage(
                              imageUrl:
                                  repo.publicMediaUrl(sponsor.logoAssetId!),
                              fit: BoxFit.contain,
                              errorWidget: (_, __, ___) => Center(
                                child: Text(
                                  sponsor.brandName.characters.first
                                      .toUpperCase(),
                                  style: MkTypography.serifDisplayFont(
                                    fontSize: 15,
                                    color: MkColors.primaryPlum,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sponsor.brandName,
                              style: MkTypography.serifDisplayFont(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: MkColors.primaryInk,
                              ),
                            ),
                            if (sponsor.tierName != null &&
                                sponsor.tierName!.trim().isNotEmpty)
                              Text(
                                sponsor.tierName!,
                                style: MkTypography.caption.copyWith(
                                  color: MkColors.secondaryInk,
                                  fontSize: 11,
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
      ],
    );
  }

  void _showSponsorDetailSheet(
    BuildContext context,
    SponsorItem sponsor,
    PublicDiscoveryRepository repo,
  ) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: (sponsor.tierName ?? 'OFFICIAL PATRON').toUpperCase(),
      title: sponsor.brandName,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sponsor.logoAssetId != null && sponsor.logoAssetId!.isNotEmpty)
            Container(
              width: 120,
              height: 64,
              padding: const EdgeInsets.all(MkSpacing.sm),
              decoration: BoxDecoration(
                color: MkColors.canvas,
                borderRadius: MkRadii.mdAll,
                border: Border.all(color: MkColors.border),
              ),
              child: MkPublicImage(
                imageUrl: repo.publicMediaUrl(sponsor.logoAssetId!),
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) => Center(
                  child: Text(
                    sponsor.brandName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.cardTitle,
                  ),
                ),
              ),
            ),
          if (sponsor.description != null &&
              sponsor.description!.trim().isNotEmpty) ...[
            const SizedBox(height: MkSpacing.md),
            Text(
              sponsor.description!,
              style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
            ),
          ],
          if (sponsor.websiteUrl != null &&
              sponsor.websiteUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: MkSpacing.md),
            Row(
              children: [
                const Icon(
                  Icons.language_rounded,
                  size: 16,
                  color: MkColors.primaryPlum,
                ),
                const SizedBox(width: MkSpacing.xs),
                Expanded(
                  child: Text(
                    sponsor.websiteUrl!,
                    style: MkTypography.caption.copyWith(
                      color: MkColors.primaryPlum,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (sponsor.instagramUrl != null &&
              sponsor.instagramUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: MkSpacing.xs),
            Row(
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  size: 16,
                  color: MkColors.primaryPlum,
                ),
                const SizedBox(width: MkSpacing.xs),
                Expanded(
                  child: Text(
                    sponsor.instagramUrl!,
                    style: MkTypography.caption.copyWith(
                      color: MkColors.primaryPlum,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Calm secondary Contestant Handbook / FAQs link tucked below primary content.
class HomeHandbookLink extends StatelessWidget {
  const HomeHandbookLink({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MkGlassSurface(
      variant: MkGlassVariant.mistTranslucent,
      borderRadius: MkRadii.lgAll,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          const MkIlluminatedIcon(
            icon: Icons.help_outline_rounded,
            size: 32,
            iconSize: 16,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Eligibility & audition questions',
              style: MkTypography.body.copyWith(
                fontSize: 13,
                color: MkColors.primaryInk,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            'FAQs',
            style: MkTypography.label.copyWith(
              color: MkColors.royalViolet,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: MkColors.royalViolet,
          ),
        ],
      ),
    );
  }
}

/// Preserved 5-field official Sponsor / Partner inquiry form sheet.
class PartnerInquiryFormSheet extends StatefulWidget {
  const PartnerInquiryFormSheet({
    super.key,
    required this.eventId,
    required this.repo,
  });

  final String eventId;
  final PublicDiscoveryRepository repo;

  @override
  State<PartnerInquiryFormSheet> createState() =>
      _PartnerInquiryFormSheetState();
}

class _PartnerInquiryFormSheetState extends State<PartnerInquiryFormSheet> {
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
    if (!(_formKey.currentState?.validate() ?? false)) return;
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
      final rootContext = Navigator.of(context, rootNavigator: true).context;
      Navigator.of(context).pop();
      if (rootContext.mounted) {
        await MkDialogs.celebrate(
          rootContext,
          title: 'Inquiry Submitted!',
          badgeLabel: 'OFFICIAL PARTNERSHIPS',
          message:
              'Thank you! Your partnership inquiry has been sent to the Miss Karnataka organizing team.',
          icon: Icons.handshake_rounded,
          accentColor: MkColors.softViolet,
          buttonLabel: 'Done',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      MkDialogs.showSnackBar(
        context,
        'Unable to submit inquiry right now. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MkGlassTextField(
            label: 'Organization / Brand Name',
            controller: _orgCtrl,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: MkSpacing.sm),
          MkGlassTextField(
            label: 'Contact Person',
            controller: _contactCtrl,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: MkSpacing.sm),
          MkGlassTextField(
            label: 'Email',
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Valid email required' : null,
          ),
          const SizedBox(height: MkSpacing.sm),
          MkGlassTextField(
            label: 'Phone (+91)',
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            validator: (v) => (v == null || v.trim().length < 10)
                ? 'Valid phone required'
                : null,
          ),
          const SizedBox(height: MkSpacing.sm),
          MkGlassTextField(
            label: 'Message',
            controller: _messageCtrl,
            maxLines: 3,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Submit Partner Inquiry',
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
