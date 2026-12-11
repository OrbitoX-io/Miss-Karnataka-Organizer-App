import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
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

final eventSchedulesProvider =
    FutureProvider.autoDispose.family<List<ScheduleItem>, String>((ref, id) {
  return ref.watch(publicDiscoveryRepositoryProvider).listSchedules(id);
});

enum _EventFilter { upcoming, all, auditions }

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  _EventFilter _filter = _EventFilter.all;
  bool _calendarMode = false;
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final eventId = ref.watch(selectedEditionIdProvider);
    final homeData = ref.watch(homeViewModelProvider).dataOrNull;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: eventId == null
            ? const MkEmptyState(
                title: 'No Edition Selected',
                message:
                    'Select a Miss Karnataka edition from Home to view events.',
                icon: Icons.calendar_month_outlined,
              )
            : ref.watch(eventSchedulesProvider(eventId)).when(
                  loading: () => const MkDashboardSkeleton(),
                  error: (err, _) => MkErrorState(
                    title: 'Could Not Load Schedules',
                    message: ErrorMapper.fromObject(err).message,
                    onRetry: () =>
                        ref.invalidate(eventSchedulesProvider(eventId)),
                  ),
                  data: (schedules) {
                    final filtered = _filteredSchedules(schedules);
                    return RefreshIndicator(
                      color: MkColors.primaryPlum,
                      onRefresh: () async =>
                          ref.invalidate(eventSchedulesProvider(eventId)),
                      child: MkPageScroll(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MkPageHeader(
                              eyebrow: 'DISCOVER',
                              title: 'Events',
                              subtitle: homeData?.selectedEdition.editionLabel
                                          .isNotEmpty ==
                                      true
                                  ? '${homeData!.selectedEdition.editionLabel} • Important moments and dates.'
                                  : 'Important moments, all in one place.',
                              trailing: MkCircleIconButton(
                                icon: _calendarMode
                                    ? Icons.view_agenda_outlined
                                    : Icons.calendar_month_outlined,
                                tooltip: _calendarMode
                                    ? 'Switch to list view'
                                    : 'Switch to calendar view',
                                onTap: () => setState(
                                  () => _calendarMode = !_calendarMode,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Filter Pills Row
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  MkFilterPill(
                                    label: 'All events',
                                    selected: _filter == _EventFilter.all,
                                    onTap: () => setState(
                                      () => _filter = _EventFilter.all,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  MkFilterPill(
                                    label: 'Upcoming',
                                    selected: _filter == _EventFilter.upcoming,
                                    onTap: () => setState(
                                      () => _filter = _EventFilter.upcoming,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  MkFilterPill(
                                    label: 'Auditions',
                                    selected: _filter == _EventFilter.auditions,
                                    onTap: () => setState(
                                      () => _filter = _EventFilter.auditions,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Broadcast Link Card if active/scheduled
                            if (homeData?.homeFeed.broadcast != null) ...[
                              MkRoyalCard(
                                onTap: () => context.push(RoutePaths.live),
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: MkColors.surface
                                            .withValues(alpha: 0.14),
                                        borderRadius: MkRadii.mdAll,
                                      ),
                                      child: const Icon(
                                        Icons.live_tv_rounded,
                                        color: MkColors.goldLight,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: MkSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'LIVE BROADCAST STAGE',
                                            style:
                                                MkTypography.eyebrow.copyWith(
                                              color: MkColors.goldLight,
                                              fontSize: 9.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            homeData!.homeFeed.broadcast!.title,
                                            style:
                                                MkTypography.cardTitle.copyWith(
                                              color: MkColors.surface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: MkColors.goldLight,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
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
                                  padding: const EdgeInsets.all(8),
                                  child: CalendarDatePicker(
                                    initialDate: _selectedDay ??
                                        schedules.first.startsAt.toLocal(),
                                    firstDate: DateTime(2025),
                                    lastDate: DateTime(2030),
                                    onDateChanged: (day) =>
                                        setState(() => _selectedDay = day),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _selectedDay != null
                                            ? 'Events on ${DateFormat('d MMM y').format(_selectedDay!)}'
                                            : '${schedules.length} scheduled date(s) — tap a date to filter',
                                        style: MkTypography.caption.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (_selectedDay != null)
                                      TextButton(
                                        onPressed: () =>
                                            setState(() => _selectedDay = null),
                                        child: const Text('Show all dates'),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                              ],
                              if (filtered.isEmpty)
                                const MkEmptyState(
                                  title: 'No Matching Events',
                                  message:
                                      'Adjust your filter or selected calendar date to view published schedule items.',
                                  icon: Icons.filter_list_off_rounded,
                                )
                              else
                                ...filtered.map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 13),
                                    child: _EventFeatureCard(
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
                      ),
                    );
                  },
                ),
      ),
    );
  }

  List<ScheduleItem> _filteredSchedules(List<ScheduleItem> list) {
    final now = DateTime.now();
    var items = list.where((item) {
      if (_calendarMode && _selectedDay != null) {
        final local = item.startsAt.toLocal();
        final sameDay = local.year == _selectedDay!.year &&
            local.month == _selectedDay!.month &&
            local.day == _selectedDay!.day;
        if (!sameDay) return false;
      }
      return switch (_filter) {
        _EventFilter.upcoming => item.endsAt.toLocal().isAfter(now),
        _EventFilter.auditions =>
          item.scheduleType.toUpperCase().contains('AUDITION'),
        _EventFilter.all => true,
      };
    }).toList();
    items.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return items;
  }
}

class _EventFeatureCard extends StatelessWidget {
  const _EventFeatureCard({
    required this.item,
    required this.onTap,
  });

  final ScheduleItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localStart = item.startsAt.toLocal();
    final localEnd = item.endsAt.toLocal();
    final typeUpper = item.scheduleType.toUpperCase();
    final isAudition = typeUpper.contains('AUDITION');
    final accent = isAudition
        ? MkColors.primaryPlum
        : typeUpper.contains('FINALE')
            ? MkColors.mutedGold
            : const Color(0xFF71627C);
    final icon = isAudition
        ? Icons.groups_2_outlined
        : typeUpper.contains('FINALE')
            ? Icons.event_available_outlined
            : Icons.calendar_today_outlined;

    return MkCard(
      onTap: onTap,
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.11),
                  borderRadius: MkRadii.mdAll,
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const Spacer(),
              MkStatusBadge(
                label: DateFormat('d MMM').format(localStart).toUpperCase(),
                tone: isAudition ? MkBadgeTone.plum : MkBadgeTone.gold,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.scheduleType.replaceAll('_', ' ').toUpperCase(),
            style: TextStyle(
              color: accent,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            item.title,
            style: MkTypography.cardTitle.copyWith(fontSize: 16.5),
          ),
          if (item.description != null &&
              item.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              item.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.caption.copyWith(fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: MkColors.secondaryInk,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.venueDetails != null && item.venueDetails!.isNotEmpty
                      ? '${DateFormat('h:mm a').format(localStart)} – ${DateFormat('h:mm a').format(localEnd)} IST • ${item.venueDetails}'
                      : '${DateFormat('EEE, d MMM • h:mm a').format(localStart)} IST',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.caption.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Details',
                style: MkTypography.label.copyWith(
                  color: MkColors.primaryPlum,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: MkColors.primaryPlum,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
