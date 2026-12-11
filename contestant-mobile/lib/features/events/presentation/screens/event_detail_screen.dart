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

    return Scaffold(
      appBar: const MkAppBar(
        title: 'Event Details',
        subtitle: 'Official Schedule',
      ),
      body: eventId == null
          ? const MkEmptyState(
              title: 'Edition Missing',
              message: 'Select an edition from Home first.',
            )
          : ref.watch(scheduleDetailProvider((eventId, scheduleId))).when(
                loading: () => const MkDashboardSkeleton(),
                error: (err, _) => MkErrorState(
                  title: 'Schedule Unavailable',
                  message: ErrorMapper.fromObject(err).message,
                  onRetry: () => ref.invalidate(
                    scheduleDetailProvider((eventId, scheduleId)),
                  ),
                ),
                data: (item) {
                  final start = item.startsAt.toLocal();
                  final end = item.endsAt.toLocal();
                  return MkPageScroll(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MkStaggeredEntrance(
                          index: 0,
                          child: MkRoyalCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MkStatusBadge(
                                  label: item.scheduleType,
                                  tone: MkBadgeTone.gold,
                                  compact: true,
                                ),
                                const SizedBox(height: MkSpacing.sm),
                                Text(
                                  item.title,
                                  style: MkTypography.pageTitle.copyWith(
                                    color: MkColors.ivory,
                                  ),
                                ),
                                const SizedBox(height: MkSpacing.sm),
                                Text(
                                  '${DateFormat('EEEE, d MMMM y').format(start)}\n${DateFormat('h:mm a').format(start)} – ${DateFormat('h:mm a').format(end)} IST',
                                  style: MkTypography.body.copyWith(
                                    color: MkColors.inkOnDarkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: MkSpacing.md),
                        if (item.venueDetails != null)
                          Padding(
                            padding:
                                const EdgeInsets.only(bottom: MkSpacing.md),
                            child: MkStaggeredEntrance(
                              index: 1,
                              child: MkCard(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: MkColors.softPlum,
                                        borderRadius: MkRadii.mdAll,
                                      ),
                                      child: const Icon(
                                        Icons.location_on_outlined,
                                        color: MkColors.primaryPlum,
                                      ),
                                    ),
                                    const SizedBox(width: MkSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'VENUE',
                                            style: MkTypography.eyebrow,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.venueDetails!,
                                            style: MkTypography.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (item.description != null &&
                            item.description!.isNotEmpty)
                          Padding(
                            padding:
                                const EdgeInsets.only(bottom: MkSpacing.md),
                            child: MkStaggeredEntrance(
                              index: 2,
                              child: MkCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'BRIEFING',
                                      style: MkTypography.eyebrow,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.description!,
                                      style: MkTypography.body,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        MkStaggeredEntrance(
                          index: 3,
                          child: MkInfoBanner(
                            title: 'Attendance & Check-in',
                            message:
                                '${app?.contestantCode != null ? 'Bring your government photo ID and reference your Contestant Code (${app!.contestantCode}).' : 'Submitted contestants should bring their government photo ID for check-in.'}\nNote: Digital QR event passes are not issued by the current platform API.',
                            icon: Icons.badge_outlined,
                            tintColor: MkColors.softPlum,
                            iconColor: MkColors.primaryPlum,
                          ),
                        ),
                        const SizedBox(height: MkSpacing.lg),
                        MkPrimaryButton(
                          label: 'Add Calendar Reminder',
                          icon: Icons.notification_add_outlined,
                          onPressed: () => _openCalendarReminder(context, item),
                        ),
                      ],
                    ),
                  );
                },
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
}
