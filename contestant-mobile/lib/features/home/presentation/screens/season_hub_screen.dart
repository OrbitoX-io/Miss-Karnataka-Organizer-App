import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';
import '../view_models/home_view_model.dart';
import '../widgets/get_in_touch_card.dart';
import '../widgets/home_feed_sections.dart';

enum _SeasonTab { all, events, news, court, partners }

final eventSponsorsProvider = FutureProvider.autoDispose
    .family<List<SponsorItem>, String>((ref, id) async {
  final repo = ref.watch(publicDiscoveryRepositoryProvider);
  final fallback =
      ref.watch(homeViewModelProvider).dataOrNull?.homeFeed.sponsors ??
          const <SponsorItem>[];
  try {
    final fullList = await repo.listSponsors(id);
    return fullList.isNotEmpty ? fullList : fallback;
  } catch (_) {
    return fallback;
  }
});

/// Production Pastel Couture Season Hub backed by [homeViewModelProvider].
class SeasonHubScreen extends ConsumerStatefulWidget {
  const SeasonHubScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  ConsumerState<SeasonHubScreen> createState() => _SeasonHubScreenState();
}

class _SeasonHubScreenState extends ConsumerState<SeasonHubScreen> {
  late _SeasonTab _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = switch (widget.initialTab?.toLowerCase()) {
      'partners' || 'sponsors' => _SeasonTab.partners,
      'events' => _SeasonTab.events,
      'news' => _SeasonTab.news,
      'court' => _SeasonTab.court,
      _ => _SeasonTab.all,
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(homeViewModelProvider).dataOrNull;
    final repo = ref.read(publicDiscoveryRepositoryProvider);
    final sponsors = data == null
        ? const <SponsorItem>[]
        : ref.watch(eventSponsorsProvider(data.selectedEdition.id)).maybeWhen(
              data: (list) => list,
              orElse: () => data.homeFeed.sponsors,
            );

    return MkScaffold(
      body: data == null
          ? SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: MkCircleIconButton(
                      icon: Icons.adaptive.arrow_back,
                      tooltip: 'Back',
                      onTap: () => MkNavigation.popOrGo(
                        context,
                        fallbackPath: RoutePaths.home,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: MkEmptyState(
                      title: 'Season Unavailable',
                      message:
                          'Select an edition from Home to explore the season hub.',
                      icon: Icons.auto_awesome_outlined,
                    ),
                  ),
                ],
              ),
            )
          : MkPageScroll(
              bottomPadding: 40,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      MkCircleIconButton(
                        icon: Icons.adaptive.arrow_back,
                        tooltip: 'Back',
                        onTap: () => MkNavigation.popOrGo(
                          context,
                          fallbackPath: RoutePaths.home,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'THE SEASON',
                              style: MkTypography.eyebrow.copyWith(
                                color: MkColors.softViolet,
                              ),
                            ),
                            Text(
                              'Pageant Hub',
                              style: MkTypography.pageTitle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        MkFilterPill(
                          label: 'All',
                          selected: _selectedTab == _SeasonTab.all,
                          onTap: () =>
                              setState(() => _selectedTab = _SeasonTab.all),
                        ),
                        const SizedBox(width: 8),
                        MkFilterPill(
                          label: 'Events',
                          selected: _selectedTab == _SeasonTab.events,
                          onTap: () =>
                              setState(() => _selectedTab = _SeasonTab.events),
                        ),
                        const SizedBox(width: 8),
                        MkFilterPill(
                          label: 'News',
                          selected: _selectedTab == _SeasonTab.news,
                          onTap: () =>
                              setState(() => _selectedTab = _SeasonTab.news),
                        ),
                        const SizedBox(width: 8),
                        MkFilterPill(
                          label: 'Court',
                          selected: _selectedTab == _SeasonTab.court,
                          onTap: () =>
                              setState(() => _selectedTab = _SeasonTab.court),
                        ),
                        const SizedBox(width: 8),
                        MkFilterPill(
                          label: 'Partners',
                          selected: _selectedTab == _SeasonTab.partners,
                          onTap: () => setState(
                            () => _selectedTab = _SeasonTab.partners,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if ((_selectedTab == _SeasonTab.all ||
                          _selectedTab == _SeasonTab.court) &&
                      data.winners.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    MkStaggeredEntrance(
                      index: 0,
                      child: WinnersSection(
                        winners: data.winners,
                        editionLabel: data.selectedEdition.editionLabel,
                        repo: repo,
                      ),
                    ),
                  ],
                  if ((_selectedTab == _SeasonTab.all ||
                          _selectedTab == _SeasonTab.events) &&
                      data.homeFeed.broadcast != null) ...[
                    const SizedBox(height: 24),
                    MkStaggeredEntrance(
                      index: 1,
                      child: LiveBroadcastFeature(
                        broadcast: data.homeFeed.broadcast!,
                        onTap: () => context.push(RoutePaths.live),
                      ),
                    ),
                  ],
                  if (_selectedTab == _SeasonTab.all ||
                      _selectedTab == _SeasonTab.events) ...[
                    const SizedBox(height: 24),
                    MkStaggeredEntrance(
                      index: 2,
                      child: UpcomingEventsSection(
                        schedules: data.homeFeed.upcomingSchedules,
                        editionLabel: data.selectedEdition.editionLabel,
                        repo: repo,
                        onViewAll: () => context.go(RoutePaths.events),
                        onEventTap: (s) =>
                            context.push(RoutePaths.eventDetailPath(s.id)),
                      ),
                    ),
                  ],
                  if ((_selectedTab == _SeasonTab.all ||
                          _selectedTab == _SeasonTab.news) &&
                      data.homeFeed.announcements.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    MkStaggeredEntrance(
                      index: 3,
                      child: AnnouncementsSection(
                        announcements: data.homeFeed.announcements,
                      ),
                    ),
                  ],
                  if (_selectedTab == _SeasonTab.all ||
                      _selectedTab == _SeasonTab.partners) ...[
                    const SizedBox(height: 24),
                    SponsorsSection(
                      sponsors: sponsors,
                      repo: repo,
                      onPartnerInquiry: () => _showPartnerInquirySheet(
                        context,
                        data.selectedEdition.id,
                        repo,
                      ),
                    ),
                  ],
                  if (_selectedTab == _SeasonTab.all) ...[
                    const SizedBox(height: 20),
                    HomeHandbookLink(
                      onTap: () => _showFaqSheet(context, data.faqs),
                    ),
                    const SizedBox(height: 20),
                    GetInTouchCard(
                      supportConfig: data.selectedEdition.supportConfig,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  void _showFaqSheet(BuildContext context, List<PublicContentItem> faqs) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'CONTESTANT HANDBOOK',
      title: 'Frequently Asked Questions',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 380),
        child: faqs.isEmpty
            ? const MkEmptyState(
                title: 'No FAQs Published Yet',
                message:
                    'Official eligibility and audition FAQs will appear here when published.',
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: faqs.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: MkSpacing.sm),
                itemBuilder: (context, i) {
                  final f = faqs[i];
                  return MkGlassSurface(
                    variant: MkGlassVariant.pastelFrosted,
                    enableBlur: true,
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.title, style: MkTypography.cardTitle),
                        const SizedBox(height: 6),
                        Text(
                          f.bodyText,
                          style: MkTypography.body.copyWith(
                            color: MkColors.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  void _showPartnerInquirySheet(
    BuildContext context,
    String eventId,
    PublicDiscoveryRepository repo,
  ) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'OFFICIAL PARTNERSHIPS',
      title: 'Sponsor & Partner Inquiry',
      child: PartnerInquiryFormSheet(eventId: eventId, repo: repo),
    );
  }
}
