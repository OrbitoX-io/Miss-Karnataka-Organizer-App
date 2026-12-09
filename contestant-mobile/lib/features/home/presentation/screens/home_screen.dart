import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_parallax.dart';
import '../../../../core/design_system/animations/mk_progress_ring.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_crown_emblem.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../notifications/presentation/view_models/notifications_view_model.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';
import '../view_models/home_view_model.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncAll());
  }

  Future<void> _syncAll() async {
    final homeState = ref.read(homeViewModelProvider);
    if (homeState is InitialState<HomeDashboardData>) {
      await ref.read(homeViewModelProvider.notifier).load();
    }
    final selectedEdition =
        ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final eventId = selectedEdition?.id;
    final isAuth = ref.read(authProvider).isAuthenticated;
    if (eventId != null) {
      await ref.read(applicationViewModelProvider.notifier).loadForEvent(
            eventId,
            isAuthenticated: isAuth,
            activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
          );
      final journey =
          ref.read(applicationViewModelProvider).dataOrNull?.journey;
      await ref
          .read(notificationsViewModelProvider.notifier)
          .syncFromJourney(journey);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeViewModelProvider);
    final auth = ref.watch(authProvider);
    final appState = ref.watch(applicationViewModelProvider);
    final strings = ref.watch(appStringsProvider);

    return Scaffold(
      body: switch (homeState) {
        InitialState() || LoadingState() => const SafeArea(
            child: MkDashboardSkeleton(),
          ),
        EmptyState(:final title, :final message) => MkEmptyState(
            title: title,
            message: message,
            icon: Icons.event_busy_outlined,
            actionLabel: 'Refresh',
            onAction: () => ref.read(homeViewModelProvider.notifier).load(),
          ),
        FatalErrorState(:final error) => MkErrorState(
            title: 'Service Unavailable',
            message: error.message,
            requestId: error.requestId,
            isFatal: true,
          ),
        RecoverableErrorState(:final error, :final previousData)
            when previousData == null =>
          MkErrorState(
            title: 'Could Not Load Editions',
            message: error.message,
            requestId: error.requestId,
            onRetry: _syncAll,
          ),
        _ => _buildLoadedContent(
            context,
            homeState.dataOrNull!,
            auth.isAuthenticated,
            auth.displayName ?? auth.phoneNumber ?? auth.email,
            appState.dataOrNull,
            strings,
            homeState is RecoverableErrorState<HomeDashboardData>
                ? homeState.error.message
                : null,
          ),
      },
    );
  }

  Widget _buildLoadedContent(
    BuildContext context,
    HomeDashboardData data,
    bool isAuthenticated,
    String? contestantLabel,
    ApplicationDashboardData? appData,
    AppStrings strings,
    String? offlineMessage,
  ) {
    final edition = data.selectedEdition;
    final checklist = appData?.checklist;
    final application = appData?.application;
    final repo = ref.read(publicDiscoveryRepositoryProvider);

    return RefreshIndicator(
      color: MkColors.deepPlum,
      onRefresh: () async {
        await ref.read(homeViewModelProvider.notifier).load(
              preferredEventId: edition.id,
            );
        await _syncAll();
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverToBoxAdapter(
            child: _ParallaxHeroHeader(
              scrollController: _scrollController,
              edition: edition,
              editions: data.editions,
              isAuthenticated: isAuthenticated,
              contestantLabel: contestantLabel,
              onSelectEdition: (id) async {
                await ref.read(homeViewModelProvider.notifier).selectEdition(id);
                await _syncAll();
              },
              onAvatarTap: () {
                context.go(isAuthenticated ? RoutePaths.profile : RoutePaths.auth);
              },
            ),
          ),
          if (offlineMessage != null)
            SliverToBoxAdapter(
              child: MkOfflineBanner(
                message: offlineMessage,
                onRetry: _syncAll,
              ),
            ),
          SliverPadding(
            padding: MkSpacing.screenPadding,
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Primary Task Card: Application Progress & Next Action
                MkStaggeredEntrance(
                  index: 0,
                  child: _PrimaryActionSpotlight(
                    edition: edition,
                    isAuthenticated: isAuthenticated,
                    application: application,
                    checklist: checklist,
                    nextActionCode: appData?.journey?.nextAction,
                    strings: strings,
                    onPrimaryTap: () {
                      if (!isAuthenticated) {
                        context.push(RoutePaths.auth);
                        return;
                      }
                      if (application == null) {
                        context.push(RoutePaths.eligibility);
                        return;
                      }
                      if (application.isPaymentRequired && !edition.isFreeEntry) {
                        context.push(RoutePaths.payment);
                        return;
                      }
                      if (application.isEditable) {
                        context.go(RoutePaths.journey);
                        return;
                      }
                      context.go(RoutePaths.journey);
                    },
                  ),
                ),
                const SizedBox(height: MkSpacing.lg),

                // Quick Actions
                MkStaggeredEntrance(
                  index: 1,
                  child: _QuickActionsRow(
                    onPortfolio: () => context.push(RoutePaths.portfolio),
                    onDocuments: () => context.push(RoutePaths.documents),
                    onLive: () => context.push(RoutePaths.live),
                    onFaq: () => _showFaqSheet(context, data.faqs),
                  ),
                ),
                const SizedBox(height: MkSpacing.xl),

                // Live Broadcast Banner if scheduled/live/replay
                if (data.homeFeed.broadcast != null) ...[
                  MkStaggeredEntrance(
                    index: 2,
                    child: _LiveBannerCard(
                      broadcast: data.homeFeed.broadcast!,
                      onTap: () => context.push(RoutePaths.live),
                    ),
                  ),
                  const SizedBox(height: MkSpacing.xl),
                ],

                // Upcoming Events & Schedule
                _SectionHeader(
                  eyebrow: 'PAGEANT CALENDAR',
                  title: 'Upcoming Events',
                  actionLabel: 'View All',
                  onAction: () => context.go(RoutePaths.events),
                ),
                const SizedBox(height: MkSpacing.sm),
                if (data.homeFeed.upcomingSchedules.isEmpty)
                  MkCard(
                    child: Text(
                      'Audition and bootcamp schedules for ${edition.editionLabel} will be published soon.',
                      style: MkTypography.body.copyWith(
                        color: MkColors.inkSecondary,
                      ),
                    ),
                  )
                else
                  ...data.homeFeed.upcomingSchedules.take(3).map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: MkSpacing.sm),
                          child: _SchedulePreviewCard(
                            item: s,
                            onTap: () => context.push(
                              RoutePaths.eventDetailPath(s.id),
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: MkSpacing.xl),

                // Official Announcements
                _SectionHeader(
                  eyebrow: 'OFFICIAL DISPATCH',
                  title: 'Latest Announcements',
                ),
                const SizedBox(height: MkSpacing.sm),
                if (data.homeFeed.announcements.isEmpty)
                  MkCard(
                    child: Text(
                      'No new announcements for this edition yet.',
                      style: MkTypography.body.copyWith(
                        color: MkColors.inkSecondary,
                      ),
                    ),
                  )
                else
                  ...data.homeFeed.announcements.map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: MkSpacing.sm),
                      child: MkCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const MkStatusBadge(
                                  label: 'OFFICIAL',
                                  tone: MkBadgeTone.gold,
                                  compact: true,
                                ),
                                const Spacer(),
                                if (a.updatedAt != null)
                                  Text(
                                    DateFormat('d MMM').format(a.updatedAt!),
                                    style: MkTypography.caption,
                                  ),
                              ],
                            ),
                            const SizedBox(height: MkSpacing.xs),
                            Text(a.title, style: MkTypography.cardTitle),
                            if (a.bodyText.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                a.bodyText,
                                style: MkTypography.body.copyWith(
                                  color: MkColors.inkSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: MkSpacing.xl),

                // Past Winners / Official Highlights
                if (data.winners.isNotEmpty) ...[
                  _SectionHeader(
                    eyebrow: 'HALL OF GRACE',
                    title: 'Titleholders & Winners',
                  ),
                  const SizedBox(height: MkSpacing.sm),
                  SizedBox(
                    height: 184,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: data.winners.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: MkSpacing.sm),
                      itemBuilder: (context, i) {
                        final w = data.winners[i];
                        return SizedBox(
                          width: 210,
                          child: MkRoyalCard(
                            padding: const EdgeInsets.all(MkSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (w.photoAssetId != null &&
                                        w.photoAssetId!.isNotEmpty)
                                      ClipRRect(
                                        borderRadius: MkRadii.pillAll,
                                        child: CachedNetworkImage(
                                          imageUrl: repo.publicMediaUrl(
                                            w.photoAssetId!,
                                          ),
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, __, ___) =>
                                              const CircleAvatar(
                                            radius: 22,
                                            backgroundColor:
                                                MkColors.deepPlumElevated,
                                            child: MkCrownEmblem(size: 22),
                                          ),
                                        ),
                                      )
                                    else
                                      const CircleAvatar(
                                        radius: 22,
                                        backgroundColor:
                                            MkColors.deepPlumElevated,
                                        child: MkCrownEmblem(size: 22),
                                      ),
                                    const SizedBox(width: MkSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        w.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: MkTypography.eyebrow.copyWith(
                                          color: MkColors.champagneGold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: MkSpacing.sm),
                                Text(
                                  w.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MkTypography.sectionTitle.copyWith(
                                    color: MkColors.ivory,
                                    fontSize: 19,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: Text(
                                    w.bio ?? 'Official Miss Karnataka Titleholder',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: MkTypography.caption.copyWith(
                                      color: MkColors.inkOnDarkMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: MkSpacing.xl),
                ],

                // Sponsors & Official Partners
                _SectionHeader(
                  eyebrow: 'OFFICIAL PATRONS',
                  title: 'Sponsors & Partners',
                  actionLabel: 'Partner Inquiry',
                  onAction: () => _showPartnerInquirySheet(context, edition.id),
                ),
                const SizedBox(height: MkSpacing.sm),
                if (data.homeFeed.sponsors.isEmpty)
                  MkCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.workspace_premium_outlined,
                          color: MkColors.goldText,
                        ),
                        const SizedBox(width: MkSpacing.sm),
                        Expanded(
                          child: Text(
                            'Sponsor announcements for ${edition.title} are curated by our partners team.',
                            style: MkTypography.body.copyWith(
                              color: MkColors.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    height: 124,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: data.homeFeed.sponsors.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: MkSpacing.sm),
                      itemBuilder: (context, i) {
                        final s = data.homeFeed.sponsors[i];
                        return SizedBox(
                          width: 170,
                          child: MkCard(
                            onTap: () => _showSponsorDetailSheet(context, s, repo),
                            padding: const EdgeInsets.all(MkSpacing.sm),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (s.logoAssetId != null &&
                                    s.logoAssetId!.isNotEmpty)
                                  SizedBox(
                                    height: 38,
                                    child: CachedNetworkImage(
                                      imageUrl:
                                          repo.publicMediaUrl(s.logoAssetId!),
                                      fit: BoxFit.contain,
                                      placeholder: (_, __) => const Icon(
                                        Icons.diamond_outlined,
                                        color: MkColors.goldText,
                                        size: 26,
                                      ),
                                      errorWidget: (_, __, ___) => const Icon(
                                        Icons.diamond_outlined,
                                        color: MkColors.goldText,
                                        size: 26,
                                      ),
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.diamond_outlined,
                                    color: MkColors.goldText,
                                    size: 26,
                                  ),
                                const SizedBox(height: MkSpacing.xs),
                                Text(
                                  s.brandName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MkTypography.cardTitle.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                if (s.tierName != null)
                                  Text(
                                    s.tierName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MkTypography.caption,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: MkSpacing.xxl),
              ]),
            ),
          ),
        ],
      ),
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
              height: 72,
              padding: const EdgeInsets.all(MkSpacing.sm),
              decoration: BoxDecoration(
                color: MkColors.ivory,
                borderRadius: MkRadii.lgAll,
                border: Border.all(color: MkColors.border),
              ),
              child: CachedNetworkImage(
                imageUrl: repo.publicMediaUrl(sponsor.logoAssetId!),
                fit: BoxFit.contain,
                placeholder: (_, __) => const Icon(
                  Icons.diamond_outlined,
                  color: MkColors.goldText,
                  size: 32,
                ),
                errorWidget: (_, __, ___) => const Icon(
                  Icons.diamond_outlined,
                  color: MkColors.goldText,
                  size: 32,
                ),
              ),
            )
          else
            const Icon(
              Icons.diamond_outlined,
              color: MkColors.goldText,
              size: 36,
            ),
          if (sponsor.description != null &&
              sponsor.description!.trim().isNotEmpty) ...[
            const SizedBox(height: MkSpacing.md),
            Text(
              sponsor.description!,
              style: MkTypography.body.copyWith(color: MkColors.inkSecondary),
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
                  color: MkColors.deepPlum,
                ),
                const SizedBox(width: MkSpacing.xs),
                Expanded(
                  child: Text(
                    sponsor.websiteUrl!,
                    style: MkTypography.caption.copyWith(
                      color: MkColors.deepPlum,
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
                  color: MkColors.deepPlum,
                ),
                const SizedBox(width: MkSpacing.xs),
                Expanded(
                  child: Text(
                    sponsor.instagramUrl!,
                    style: MkTypography.caption.copyWith(
                      color: MkColors.deepPlum,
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

  void _showFaqSheet(BuildContext context, List<PublicContentItem> faqs) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'CONTESTANT HANDBOOK',
      title: 'Frequently Asked Questions',
      child: SizedBox(
        height: 360,
        child: faqs.isEmpty
            ? const MkEmptyState(
                title: 'No FAQs Published Yet',
                message:
                    'Official eligibility and audition FAQs will appear here when published.',
              )
            : ListView.separated(
                itemCount: faqs.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: MkSpacing.sm),
                itemBuilder: (context, i) {
                  final f = faqs[i];
                  return MkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.title, style: MkTypography.cardTitle),
                        const SizedBox(height: 6),
                        Text(
                          f.bodyText,
                          style: MkTypography.body.copyWith(
                            color: MkColors.inkSecondary,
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

  void _showPartnerInquirySheet(BuildContext context, String eventId) {
    final orgCtrl = TextEditingController();
    final personCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'OFFICIAL PARTNERSHIPS',
      title: 'Sponsor & Partner Inquiry',
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            children: [
              MkTextField(
                label: 'Organization Name',
                controller: orgCtrl,
                validator: (v) =>
                    (v ?? '').trim().length < 2 ? 'Required' : null,
              ),
              const SizedBox(height: MkSpacing.sm),
              MkTextField(
                label: 'Contact Person',
                controller: personCtrl,
                validator: (v) =>
                    (v ?? '').trim().length < 2 ? 'Required' : null,
              ),
              const SizedBox(height: MkSpacing.sm),
              MkTextField(
                label: 'Business Email',
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    !(v ?? '').contains('@') ? 'Valid email required' : null,
              ),
              const SizedBox(height: MkSpacing.sm),
              MkTextField(
                label: 'Phone',
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    (v ?? '').trim().length < 8 ? 'Valid phone required' : null,
              ),
              const SizedBox(height: MkSpacing.sm),
              MkTextField(
                label: 'Partnership Message',
                controller: msgCtrl,
                maxLines: 3,
                validator: (v) =>
                    (v ?? '').trim().length < 10 ? 'Min 10 characters' : null,
              ),
              const SizedBox(height: MkSpacing.md),
              MkPrimaryButton(
                label: 'Submit Inquiry',
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  try {
                    await ref
                        .read(publicDiscoveryRepositoryProvider)
                        .submitPartnerInquiry(
                          eventId: eventId,
                          organizationName: orgCtrl.text.trim(),
                          contactPerson: personCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          message: msgCtrl.text.trim(),
                        );
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      MkDialogs.showSnackBar(
                        context,
                        'Partner inquiry submitted to Miss Karnataka team.',
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      MkDialogs.showSnackBar(
                        context,
                        e.toString(),
                        isError: true,
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParallaxHeroHeader extends StatelessWidget {
  const _ParallaxHeroHeader({
    required this.scrollController,
    required this.edition,
    required this.editions,
    required this.isAuthenticated,
    required this.contestantLabel,
    required this.onSelectEdition,
    required this.onAvatarTap,
  });

  final ScrollController scrollController;
  final EditionSummary edition;
  final List<EditionSummary> editions;
  final bool isAuthenticated;
  final String? contestantLabel;
  final ValueChanged<String> onSelectEdition;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: MkGradients.royalPlum,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: MkParallaxLayer(
              scrollController: scrollController,
              speed: 0.25,
              child: const DecoratedBox(
                decoration: BoxDecoration(gradient: MkGradients.crownSpotlight),
              ),
            ),
          ),
          const Positioned.fill(
            child: MkFloatingParticles(particleCount: 10),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              MkSpacing.lg,
              topPad + MkSpacing.md,
              MkSpacing.lg,
              MkSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const MkCrownEmblem(size: 32),
                    const SizedBox(width: MkSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAuthenticated
                                ? 'NAMASKARA, ${(contestantLabel ?? 'CONTESTANT').toUpperCase()}'
                                : 'MISS KARNATAKA OFFICIAL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagneGold,
                            ),
                          ),
                          Text(
                            'Your Royal Journey',
                            style: MkTypography.caption.copyWith(
                              color: MkColors.inkOnDarkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: onAvatarTap,
                      borderRadius: MkRadii.pillAll,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: MkColors.deepPlumElevated,
                        child: Icon(
                          isAuthenticated
                              ? Icons.person_rounded
                              : Icons.login_rounded,
                          color: MkColors.champagneGold,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MkSpacing.lg),
                Row(
                  children: [
                    MkStatusBadge(
                      label: edition.state.replaceAll('_', ' '),
                      tone: edition.isRegistrationOpen
                          ? MkBadgeTone.gold
                          : MkBadgeTone.plum,
                      compact: true,
                    ),
                    if (edition.formattedFeeLabel != null) ...[
                      const SizedBox(width: MkSpacing.xs),
                      MkStatusBadge(
                        label: edition.isFreeEntry
                            ? 'FREE ENTRY'
                            : 'FEE ${edition.formattedFeeLabel}',
                        tone: edition.isFreeEntry
                            ? MkBadgeTone.success
                            : MkBadgeTone.gold,
                        compact: true,
                      ),
                    ],
                    if (editions.length > 1) ...[
                      const SizedBox(width: MkSpacing.xs),
                      PopupMenuButton<String>(
                        onSelected: onSelectEdition,
                        color: MkColors.pearlWhite,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: MkColors.deepPlumElevated
                                .withValues(alpha: 0.7),
                            borderRadius: MkRadii.pillAll,
                            border: Border.all(color: MkColors.deepPlumBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Switch Edition',
                                style: MkTypography.caption.copyWith(
                                  color: MkColors.goldLight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: MkColors.goldLight,
                              ),
                            ],
                          ),
                        ),
                        itemBuilder: (context) => editions
                            .map(
                              (e) => PopupMenuItem<String>(
                                value: e.id,
                                child: Text('${e.title} (${e.editionLabel})'),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: MkSpacing.sm),
                Text(
                  edition.title,
                  style: MkTypography.heroDisplay.copyWith(
                    color: MkColors.ivory,
                    fontSize: 34,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  edition.editionLabel.isNotEmpty
                      ? '${edition.editionLabel} • ${edition.timezone}'
                      : edition.timezone,
                  style: MkTypography.body.copyWith(
                    color: MkColors.inkOnDarkMuted,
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

class _PrimaryActionSpotlight extends StatelessWidget {
  const _PrimaryActionSpotlight({
    required this.edition,
    required this.isAuthenticated,
    required this.application,
    required this.checklist,
    required this.nextActionCode,
    required this.strings,
    required this.onPrimaryTap,
  });

  final EditionSummary edition;
  final bool isAuthenticated;
  final dynamic application;
  final dynamic checklist;
  final String? nextActionCode;
  final AppStrings strings;
  final VoidCallback onPrimaryTap;

  @override
  Widget build(BuildContext context) {
    final progress = checklist?.progress as double? ?? 0.0;
    final completed = checklist?.completedCount as int? ?? 0;
    final total = checklist?.totalCount as int? ?? 5;

    final (title, subtitle, cta) = !isAuthenticated
        ? (
            'Begin Your Application',
            edition.isRegistrationOpen
                ? 'Sign in or register to check eligibility and build your contestant portfolio.'
                : 'Sign in to view your contestant profile and edition updates.',
            strings.signIn,
          )
        : application == null
            ? (
                'Ready to Register?',
                edition.isFreeEntry
                    ? 'Free registration for this edition. Complete the official eligibility check to start your draft.'
                    : 'Complete the official edition eligibility check to start your Miss Karnataka draft.',
                strings.startJourney,
              )
            : application.isPaymentRequired
                ? (edition.isFreeEntry
                    ? (
                        'Ready to Submit (Free)',
                        'Registration fee is now ₹0 for this edition. Tap to complete submission and receive your contestant code.',
                        'Complete Free Submission',
                      )
                    : (
                        'Payment Required to Submit',
                        'Your draft and media are locked. Complete Razorpay registration fee to receive your contestant code.',
                        'Complete Payment',
                      ))
                : application.isManualEligibilityReview
                    ? (
                        'Eligibility Under Review',
                        'Your domicile/eligibility evidence is awaiting organizer verification.',
                        'View My Journey',
                      )
                    : application.isWithdrawnOrRequested
                        ? (
                            'Application ${application.applicationState.replaceAll('_', ' ')}',
                            'View your recorded application timeline and notifications.',
                            'View Details',
                          )
                        : application.isSubmitted
                            ? (
                                'Application Submitted',
                                'Contestant Code: ${application.contestantCode ?? 'Pending'} • Review: ${application.reviewState}',
                                'Track My Journey',
                              )
                            : (
                                'Application Draft In Progress',
                                'Step $completed/$total • Next: ${_humanNextAction(nextActionCode, isFreeEntry: edition.isFreeEntry)}',
                                strings.continueJourney,
                              );

    return MkCard(
      borderColor: MkColors.champagneGold.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MkProgressRing(
                progress: progress,
                size: 76,
                strokeWidth: 6.5,
                trackColor: MkColors.border,
                onDark: false,
                centerCaption: '$completed/$total',
              ),
              const SizedBox(width: MkSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NEXT RECOMMENDED STEP', style: MkTypography.eyebrow),
                    const SizedBox(height: 4),
                    Text(title, style: MkTypography.sectionTitle.copyWith(fontSize: 20)),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: cta,
            icon: Icons.arrow_forward_rounded,
            onPressed: onPrimaryTap,
          ),
        ],
      ),
    );
  }

  String _humanNextAction(String? code, {bool isFreeEntry = false}) {
    return switch (code) {
      'COMPLETE_DRAFT_AND_UPLOADS' =>
        'Complete personal details, 4 portfolio photos & ID document',
      'AWAIT_ELIGIBILITY_REVIEW' =>
        'Awaiting organizer eligibility verification',
      'COMPLETE_REGISTRATION_PAYMENT' => isFreeEntry
          ? 'Submit your locked application'
          : 'Complete registration fee checkout',
      'REUPLOAD_FLAGGED_MEDIA' =>
        'Replace flagged portfolio or ID asset',
      _ => 'Continue your application checklist',
    };
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.onPortfolio,
    required this.onDocuments,
    required this.onLive,
    required this.onFaq,
  });

  final VoidCallback onPortfolio;
  final VoidCallback onDocuments;
  final VoidCallback onLive;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.photo_library_outlined, 'Portfolio', onPortfolio),
      (Icons.badge_outlined, 'ID Vault', onDocuments),
      (Icons.live_tv_rounded, 'Live Stage', onLive),
      (Icons.help_outline_rounded, 'FAQs', onFaq),
    ];

    return Row(
      children: items.map((item) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: MkCard(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 14,
              ),
              onTap: item.$3,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: MkColors.amethystPale,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item.$1, size: 20, color: MkColors.deepPlum),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.label.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _LiveBannerCard extends StatelessWidget {
  const _LiveBannerCard({required this.broadcast, required this.onTap});

  final LiveBroadcast broadcast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MkRoyalCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: broadcast.isLive
                  ? MkColors.error
                  : MkColors.deepPlumElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(
              broadcast.isLive ? Icons.sensors_rounded : Icons.play_arrow_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: MkSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  broadcast.isLive
                      ? 'LIVE NOW • YOUTUBE BROADCAST'
                      : 'BROADCAST • ${broadcast.state.replaceAll('_', ' ')}',
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.champagneGold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  broadcast.title,
                  style: MkTypography.cardTitle.copyWith(color: MkColors.ivory),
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
    );
  }
}

class _SchedulePreviewCard extends StatelessWidget {
  const _SchedulePreviewCard({required this.item, required this.onTap});

  final ScheduleItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MkCard(
      onTap: onTap,
      padding: MkSpacing.compactCardPadding,
      child: Row(
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: MkColors.goldPale,
              borderRadius: MkRadii.mdAll,
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('d').format(item.startsAt.toLocal()),
                  style: MkTypography.sectionTitle.copyWith(
                    color: MkColors.deepPlum,
                    fontSize: 20,
                  ),
                ),
                Text(
                  DateFormat('MMM').format(item.startsAt.toLocal()).toUpperCase(),
                  style: MkTypography.eyebrow.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: MkSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.scheduleType,
                  style: MkTypography.eyebrow.copyWith(fontSize: 10),
                ),
                const SizedBox(height: 2),
                Text(item.title, style: MkTypography.cardTitle),
                if (item.venueDetails != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.venueDetails!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MkTypography.caption,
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.eyebrow,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String eyebrow;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eyebrow, style: MkTypography.eyebrow),
              const SizedBox(height: 2),
              Text(title, style: MkTypography.sectionTitle),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel!,
              style: MkTypography.label.copyWith(color: MkColors.deepPlum),
            ),
          ),
      ],
    );
  }
}
