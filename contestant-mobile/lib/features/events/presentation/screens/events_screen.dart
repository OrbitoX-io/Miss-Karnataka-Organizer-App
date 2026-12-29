import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_public_image.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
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
    final repo = ref.read(publicDiscoveryRepositoryProvider);
    final broadcast = homeData?.homeFeed.broadcast;

    return MkScaffold(
      body: eventId == null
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
                    color: MkColors.softViolet,
                    onRefresh: () async =>
                        ref.invalidate(eventSchedulesProvider(eventId)),
                    child: MkPageScroll(
                      bottomPadding: MkPageScroll.floatingNavClearance(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Demo Header
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'DISCOVER',
                                      style: MkTypography.eyebrow.copyWith(
                                        color: MkColors.softViolet,
                                        fontSize: 10,
                                        letterSpacing: 2.0,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Events & Auditions',
                                      style: MkTypography.serifDisplayFont(
                                        color: MkColors.primaryInk,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (broadcast != null) ...[
                                MkCircleIconButton(
                                  icon: Icons.live_tv_rounded,
                                  tooltip: 'Live Stage',
                                  onTap: () => context.push(RoutePaths.live),
                                ),
                                const SizedBox(width: 8),
                              ],
                              MkCircleIconButton(
                                icon: _calendarMode
                                    ? Icons.view_agenda_outlined
                                    : Icons.tune_rounded,
                                tooltip: _calendarMode
                                    ? 'Switch to list view'
                                    : 'Filter by calendar date',
                                onTap: () => setState(
                                  () => _calendarMode = !_calendarMode,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // 2. Demo Filter Pills Row
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                MkFilterPill(
                                  label: 'All',
                                  selected: _filter == _EventFilter.all,
                                  onTap: () => setState(
                                    () => _filter = _EventFilter.all,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                MkFilterPill(
                                  label: 'Upcoming',
                                  selected: _filter == _EventFilter.upcoming,
                                  onTap: () => setState(
                                    () => _filter = _EventFilter.upcoming,
                                  ),
                                ),
                                const SizedBox(width: 10),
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
                          const SizedBox(height: 22),

                          if (schedules.isEmpty)
                            const MkEmptyState(
                              title: 'Schedule Coming Soon',
                              message:
                                  'Auditions, workshops, and finale timelines will appear here once published.',
                              icon: Icons.event_note_outlined,
                            )
                          else ...[
                            if (_calendarMode) ...[
                              MkGlassSurface(
                                variant: MkGlassVariant.pastelFrosted,
                                enableBlur: false,
                                borderRadius: BorderRadius.circular(24),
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
                              const SizedBox(height: 14),
                            ],
                            if (filtered.isEmpty)
                              const MkEmptyState(
                                title: 'No Matching Events',
                                message:
                                    'Adjust your filter or selected calendar date to view published schedule items.',
                                icon: Icons.filter_list_off_rounded,
                              )
                            else ...[
                              // 3. Featured Event Organic Hero
                              if (!_calendarMode && filtered.isNotEmpty) ...[
                                MkStaggeredEntrance(
                                  index: 0,
                                  child: _FeaturedEventHeroCard(
                                    item: filtered.first,
                                    repo: repo,
                                    onTap: () => context.push(
                                      RoutePaths.eventDetailPath(
                                          filtered.first.id),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),
                              ],

                              // 4. Upcoming Event List with Date Block Cards
                              if (_calendarMode || filtered.length > 1) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Upcoming',
                                      style: MkTypography.serifDisplayFont(
                                        color: MkColors.primaryInk,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      homeData?.selectedEdition.editionLabel ??
                                          'Schedule',
                                      style: MkTypography.label.copyWith(
                                        color: MkColors.primaryInk
                                            .withValues(alpha: 0.45),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                              ],
                              ...(_calendarMode ? filtered : filtered.skip(1))
                                  .toList()
                                  .asMap()
                                  .entries
                                  .map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: MkStaggeredEntrance(
                                    index: entry.key + 1,
                                    child: _EventFeatureCard(
                                      item: entry.value,
                                      onTap: () => context.push(
                                        RoutePaths.eventDetailPath(
                                            entry.value.id),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  );
                },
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

class _FeaturedEventHeroCard extends StatelessWidget {
  const _FeaturedEventHeroCard({
    required this.item,
    required this.repo,
    required this.onTap,
  });

  final ScheduleItem item;
  final PublicDiscoveryRepository repo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localStart = item.startsAt.toLocal();
    final now = DateTime.now();
    final isLive = !now.isBefore(item.startsAt) && now.isBefore(item.endsAt);
    final hasBanner =
        item.bannerAssetId != null && item.bannerAssetId!.isNotEmpty;

    const organicRadius = BorderRadius.only(
      topLeft: Radius.circular(40),
      topRight: Radius.circular(15),
      bottomLeft: Radius.circular(15),
      bottomRight: Radius.circular(40),
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 256,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: organicRadius,
          color: MkColors.primaryInk,
          boxShadow: [
            BoxShadow(
              color: MkColors.softViolet.withValues(alpha: 0.2),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: organicRadius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasBanner)
                MkPublicImage(
                  imageUrl: repo.publicMediaUrl(item.bannerAssetId!),
                  fit: BoxFit.cover,
                  placeholder: (_, __) => _heroFallbackGradient(),
                  errorWidget: (_, __, ___) => _heroFallbackGradient(),
                )
              else
                _heroFallbackGradient(),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      MkColors.primaryInk.withValues(alpha: 0.88),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isLive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: MkColors.liveCoral,
                          borderRadius: MkRadii.pillAll,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: MkColors.pureWhite,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'HAPPENING NOW',
                              style: TextStyle(
                                color: MkColors.pureWhite,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        '${item.scheduleType.replaceAll('_', ' ').toUpperCase()} · ${DateFormat('d MMM').format(localStart).toUpperCase()}',
                        style: MkTypography.eyebrow.copyWith(
                          color: MkColors.champagne,
                          fontSize: 10,
                          letterSpacing: 1.4,
                        ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.serifDisplayFont(
                        color: MkColors.pureWhite,
                        fontSize: 29,
                        fontWeight: FontWeight.w600,
                        height: 1.08,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: MkColors.champagne,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.venueDetails?.isNotEmpty == true
                                ? '${DateFormat('h:mm a').format(localStart)} · ${item.venueDetails}'
                                : DateFormat('EEE, d MMM · h:mm a')
                                    .format(localStart),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.caption.copyWith(
                              color: MkColors.pureWhite.withValues(alpha: 0.78),
                              fontSize: 12,
                            ),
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

  Widget _heroFallbackGradient() {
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
              MkColors.midnightIndigo,
            ],
          ),
        ),
      ),
    );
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
    final month = DateFormat('MMM').format(localStart).toUpperCase();
    final day = DateFormat('dd').format(localStart);
    final timeStr = DateFormat('h:mm a').format(localStart);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MkColors.pureWhite.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: MkColors.pureWhite, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: MkColors.softViolet.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            // Demo 60x70 Mist Date Block
            Container(
              width: 60,
              height: 70,
              decoration: BoxDecoration(
                color: MkColors.canvas,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    month,
                    style: MkTypography.eyebrow.copyWith(
                      color: MkColors.softViolet,
                      fontSize: 10,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    day,
                    style: MkTypography.serifDisplayFont(
                      color: MkColors.primaryInk,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: MkColors.pearlLavender.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.scheduleType.replaceAll('_', ' ').toUpperCase(),
                      style: MkTypography.eyebrow.copyWith(
                        color: MkColors.softViolet,
                        fontSize: 8.5,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.bodyMedium.copyWith(
                      color: MkColors.primaryInk,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        color: MkColors.primaryInk.withValues(alpha: 0.42),
                        size: 13.5,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.venueDetails != null &&
                                  item.venueDetails!.isNotEmpty
                              ? '$timeStr · ${item.venueDetails}'
                              : timeStr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MkTypography.caption.copyWith(
                            color: MkColors.primaryInk.withValues(alpha: 0.55),
                            fontSize: 12,
                          ),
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
    );
  }
}
