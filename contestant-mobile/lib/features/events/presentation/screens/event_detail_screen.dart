import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart' show MkInfoBanner;
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_pastel_dialogs.dart';
import '../../../../core/design_system/components/mk_public_image.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/data/models/public_models.dart';
import '../../../home/data/repositories/public_discovery_repository.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

final scheduleDetailProvider = FutureProvider.autoDispose
    .family<ScheduleItem, (String, String)>((ref, args) {
  return ref
      .watch(publicDiscoveryRepositoryProvider)
      .getScheduleDetail(args.$1, args.$2);
});

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventId = ref.watch(selectedEditionIdProvider);
    final app = ref.watch(applicationViewModelProvider).dataOrNull?.application;
    final repo = ref.read(publicDiscoveryRepositoryProvider);

    Widget fallbackFrame(Widget content) => SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: MkCircleIconButton(
                  icon: Icons.adaptive.arrow_back,
                  tooltip: 'Back',
                  onTap: () => MkNavigation.popOrGo(
                    context,
                    fallbackPath: RoutePaths.events,
                  ),
                ),
              ),
              Expanded(child: content),
            ],
          ),
        );

    return MkScaffold(
      safeTop: false,
      body: eventId == null
          ? fallbackFrame(
              const MkEmptyState(
                title: 'Edition Missing',
                message: 'Select an edition from Home first.',
              ),
            )
          : ref.watch(scheduleDetailProvider((eventId, scheduleId))).when(
                loading: () => fallbackFrame(const MkDashboardSkeleton()),
                error: (err, _) => fallbackFrame(
                  MkErrorState(
                    title: 'Schedule Unavailable',
                    message: ErrorMapper.fromObject(err).message,
                    onRetry: () => ref.invalidate(
                      scheduleDetailProvider((eventId, scheduleId)),
                    ),
                  ),
                ),
                data: (item) {
                  final start = item.startsAt.toLocal();
                  final hasBanner = item.bannerAssetId != null &&
                      item.bannerAssetId!.isNotEmpty;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 112),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Demo Full-Bleed Hero with Floating Back Button
                            SizedBox(
                              height: 330,
                              width: double.infinity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (hasBanner)
                                    MkPublicImage(
                                      imageUrl: repo.publicMediaUrl(
                                          item.bannerAssetId!),
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          _heroFallbackBackdrop(item),
                                      errorWidget: (_, __, ___) =>
                                          _heroFallbackBackdrop(item),
                                    )
                                  else
                                    _heroFallbackBackdrop(item),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.35),
                                          Colors.transparent,
                                          MkColors.primaryInk
                                              .withValues(alpha: 0.9),
                                        ],
                                        stops: const [0.0, 0.45, 1.0],
                                      ),
                                    ),
                                  ),
                                  SafeArea(
                                    bottom: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      child: Align(
                                        alignment: Alignment.topLeft,
                                        child: _blurredHeroIconButton(
                                          icon: Icons.adaptive.arrow_back,
                                          onTap: () => MkNavigation.popOrGo(
                                            context,
                                            fallbackPath: RoutePaths.events,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // 2. Demo Overlapping Rounded Sheet
                            Transform.translate(
                              offset: const Offset(0, -38),
                              child: Container(
                                width: double.infinity,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: MkColors.pureWhite,
                                  borderRadius: BorderRadius.circular(32),
                                  boxShadow: MkShadows.pastelLifted,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: MkColors.pearlLavender
                                            .withValues(alpha: 0.35),
                                        borderRadius: MkRadii.pillAll,
                                      ),
                                      child: Text(
                                        item.scheduleType
                                            .replaceAll('_', ' ')
                                            .toUpperCase(),
                                        style: MkTypography.eyebrow.copyWith(
                                          color: MkColors.softViolet,
                                          fontSize: 9.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      item.title,
                                      style: MkTypography.serifDisplayFont(
                                        color: MkColors.primaryInk,
                                        fontSize: 30,
                                        fontWeight: FontWeight.w600,
                                        height: 1.08,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _bentoTile(
                                            Icons.calendar_month_rounded,
                                            'DATE',
                                            DateFormat('d MMM y').format(start),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _bentoTile(
                                            Icons.access_time_rounded,
                                            'TIME',
                                            '${DateFormat('h:mm a').format(start)} IST',
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (item.venueDetails != null &&
                                        item.venueDetails!.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      _bentoTile(
                                        Icons.location_on_rounded,
                                        'VENUE',
                                        item.venueDetails!,
                                      ),
                                    ],
                                    const SizedBox(height: 24),
                                    Text(
                                      'About this session',
                                      style: MkTypography.serifDisplayFont(
                                        color: MkColors.primaryInk,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      (item.description != null &&
                                              item.description!
                                                  .trim()
                                                  .isNotEmpty)
                                          ? item.description!
                                          : 'Arrive 15 minutes early and carry a valid government photo ID matching your registration.',
                                      style: MkTypography.body.copyWith(
                                        color: MkColors.primaryInk
                                            .withValues(alpha: 0.65),
                                        fontSize: 14,
                                        height: 1.55,
                                      ),
                                    ),
                                    if (app != null) ...[
                                      const SizedBox(height: 28),
                                      Text(
                                        'Your Entry Pass',
                                        style: MkTypography.serifDisplayFont(
                                          color: MkColors.primaryInk,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      GestureDetector(
                                        onTap: () => context.push(
                                          RoutePaths.eventTicketPath(
                                              scheduleId),
                                        ),
                                        child: MkPastelTicket(
                                          eventTitle: item.title,
                                          date: DateFormat('d MMM')
                                              .format(start),
                                          venue: item.venueDetails ?? 'TBA',
                                          ticketId: app.contestantCode
                                                      ?.trim()
                                                      .isNotEmpty ==
                                                  true
                                              ? app.contestantCode!.trim()
                                              : 'DRAFT',
                                          isActive: app.isSubmitted,
                                        ),
                                      ),
                                    ] else ...[
                                      const SizedBox(height: 20),
                                      const MkInfoBanner(
                                        title: 'Attendance & Check-in',
                                        message:
                                            'Submitted contestants should bring their government photo ID for venue check-in.',
                                        icon: Icons.badge_outlined,
                                        tintColor: MkColors.softPlum,
                                        iconColor: MkColors.softViolet,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 3. Demo Sticky Frosted Bottom CTA Bar
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: ClipRRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              padding: EdgeInsets.fromLTRB(
                                24,
                                14,
                                24,
                                14 + MediaQuery.paddingOf(context).bottom,
                              ),
                              decoration: BoxDecoration(
                                color: MkColors.pureWhite.withValues(alpha: 0.86),
                                border: Border(
                                  top: BorderSide(
                                    color: MkColors.pureWhite
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                              child: MkPrimaryButton(
                                label: 'Add Calendar Reminder',
                                icon: Icons.notification_add_outlined,
                                onPressed: () =>
                                    _openCalendarReminder(context, item),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
    );
  }

  Widget _heroFallbackBackdrop(ScheduleItem item) {
    return MkEditorialAssetImage(
      assetPath: MkEditorialAssets.forScheduleType(
        item.scheduleType,
        seed: item.id.hashCode,
      ),
      fallback: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              MkColors.deepRoyalPlum,
              MkColors.royalViolet,
              MkColors.midnightIndigo,
            ],
          ),
        ),
      ),
    );
  }

  Widget _blurredHeroIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: MkRadii.pillAll,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: MkColors.pureWhite.withValues(alpha: 0.22),
              shape: BoxShape.circle,
              border: Border.all(
                color: MkColors.pureWhite.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(icon, color: MkColors.pureWhite, size: 20),
          ),
        ),
      ),
    );
  }

  Future<void> _openCalendarReminder(
    BuildContext context,
    ScheduleItem item,
  ) async {
    final fmt = DateFormat("yyyyMMdd'T'HHmmss'Z'");
    final dates =
        '${fmt.format(item.startsAt.toUtc())}/${fmt.format(item.endsAt.toUtc())}';
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': 'Miss Karnataka: ${item.title}',
      'dates': dates,
      if (item.description != null) 'details': item.description!,
      if (item.venueDetails != null) 'location': item.venueDetails!,
    });
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      MkDialogs.showSnackBar(
        context,
        'Could not open calendar app on this device.',
        isError: true,
      );
    }
  }

  Widget _bentoTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MkColors.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: MkColors.pureWhite,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: MkColors.softViolet, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: MkTypography.eyebrow.copyWith(
                    fontSize: 8.5,
                    color: MkColors.secondaryInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.bodyMedium.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
