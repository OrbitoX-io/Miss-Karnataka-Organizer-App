import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../home/data/models/public_models.dart';
import '../../../home/data/repositories/public_discovery_repository.dart';
import '../../../home/presentation/view_models/home_view_model.dart';

final eventSchedulesProvider =
    FutureProvider.autoDispose.family<List<ScheduleItem>, String>((ref, id) {
  return ref.watch(publicDiscoveryRepositoryProvider).listSchedules(id);
});

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  bool _calendarMode = false;
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final eventId = ref.watch(selectedEditionIdProvider);
    final homeData = ref.watch(homeViewModelProvider).dataOrNull;

    return Scaffold(
      appBar: MkAppBar(
        title: 'Events & Schedule',
        subtitle: homeData?.selectedEdition.editionLabel ?? 'Pageant Calendar',
        showBack: false,
        actions: [
          IconButton(
            tooltip: _calendarMode ? 'List view' : 'Calendar view',
            onPressed: () => setState(() => _calendarMode = !_calendarMode),
            icon: Icon(
              _calendarMode
                  ? Icons.view_agenda_outlined
                  : Icons.calendar_month_outlined,
            ),
          ),
        ],
      ),
      body: eventId == null
          ? const MkEmptyState(
              title: 'No Edition Selected',
              message: 'Select a Miss Karnataka edition from Home to view events.',
            )
          : ref.watch(eventSchedulesProvider(eventId)).when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: MkColors.deepPlum),
                ),
                error: (err, _) => MkErrorState(
                  title: 'Could Not Load Schedules',
                  message: err.toString(),
                  onRetry: () => ref.invalidate(eventSchedulesProvider(eventId)),
                ),
                data: (schedules) {
                  return RefreshIndicator(
                    color: MkColors.deepPlum,
                    onRefresh: () async =>
                        ref.invalidate(eventSchedulesProvider(eventId)),
                    child: ListView(
                      padding: MkSpacing.screenPadding,
                      children: [
                        if (homeData?.homeFeed.broadcast != null) ...[
                          MkRoyalCard(
                            onTap: () => context.push(RoutePaths.live),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.live_tv_rounded,
                                  color: MkColors.champagneGold,
                                  size: 28,
                                ),
                                const SizedBox(width: MkSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'LIVE BROADCAST STAGE',
                                        style: MkTypography.eyebrow.copyWith(
                                          color: MkColors.champagneGold,
                                        ),
                                      ),
                                      Text(
                                        homeData!.homeFeed.broadcast!.title,
                                        style: MkTypography.cardTitle.copyWith(
                                          color: MkColors.ivory,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: MkColors.champagneGold,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: MkSpacing.md),
                        ],
                        if (schedules.isEmpty)
                          const MkEmptyState(
                            title: 'Schedule Coming Soon',
                            message:
                                'Auditions, workshops, and finale timelines will appear here once published.',
                            icon: Icons.event_note_outlined,
                          )
                        else ...[
                          if (_calendarMode) ...[
                            MkCard(
                              child: CalendarDatePicker(
                                initialDate:
                                    _selectedDay ?? schedules.first.startsAt.toLocal(),
                                firstDate: DateTime(2025),
                                lastDate: DateTime(2030),
                                onDateChanged: (day) =>
                                    setState(() => _selectedDay = day),
                              ),
                            ),
                            const SizedBox(height: MkSpacing.md),
                            if (_selectedDay != null)
                              Row(
                                children: [
                                  Text(
                                    'Events on ${DateFormat('d MMM y').format(_selectedDay!)}',
                                    style: MkTypography.cardTitle,
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => _selectedDay = null),
                                    child: const Text('Show All'),
                                  ),
                                ],
                              ),
                          ],
                          ..._filteredSchedules(schedules).map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: MkSpacing.sm),
                              child: _ScheduleTile(
                                item: s,
                                onTap: () => context.push(
                                  RoutePaths.eventDetailPath(s.id),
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

  List<ScheduleItem> _filteredSchedules(List<ScheduleItem> list) {
    if (!_calendarMode || _selectedDay == null) return list;
    return list.where((item) {
      final local = item.startsAt.toLocal();
      return local.year == _selectedDay!.year &&
          local.month == _selectedDay!.month &&
          local.day == _selectedDay!.day;
    }).toList();
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.item, required this.onTap});

  final ScheduleItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localStart = item.startsAt.toLocal();
    final localEnd = item.endsAt.toLocal();
    return MkCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: MkColors.deepPlum,
              borderRadius: MkRadii.mdAll,
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('d').format(localStart),
                  style: MkTypography.sectionTitle.copyWith(
                    color: MkColors.champagneGold,
                  ),
                ),
                Text(
                  DateFormat('MMM').format(localStart).toUpperCase(),
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.ivory,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: MkSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MkStatusBadge(
                  label: item.scheduleType,
                  tone: MkBadgeTone.gold,
                  compact: true,
                ),
                const SizedBox(height: 6),
                Text(item.title, style: MkTypography.cardTitle),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('h:mm a').format(localStart)} – ${DateFormat('h:mm a').format(localEnd)} IST',
                  style: MkTypography.caption,
                ),
                if (item.venueDetails != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: MkColors.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.venueDetails!,
                          style: MkTypography.caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: MkColors.inkMuted),
        ],
      ),
    );
  }
}
