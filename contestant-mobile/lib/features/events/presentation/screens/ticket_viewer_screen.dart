import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import 'event_detail_screen.dart';

/// Full-screen dark-ink contestant pass viewer backed by [scheduleDetailProvider]
/// and [applicationViewModelProvider].
class TicketViewerScreen extends ConsumerStatefulWidget {
  const TicketViewerScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  ConsumerState<TicketViewerScreen> createState() => _TicketViewerScreenState();
}

class _TicketViewerScreenState extends ConsumerState<TicketViewerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) {
      if (!_scanController.isAnimating) {
        _scanController.repeat(reverse: true);
      }
    } else {
      _scanController.stop();
      _scanController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventId = ref.watch(selectedEditionIdProvider);
    final edition = ref.watch(homeViewModelProvider).dataOrNull?.selectedEdition;
    final app = ref.watch(applicationViewModelProvider).dataOrNull?.application;
    final code = app?.contestantCode?.trim().isNotEmpty == true
        ? app!.contestantCode!.trim()
        : (app != null ? 'DRAFT-${app.id.substring(0, app.id.length.clamp(0, 6)).toUpperCase()}' : 'GUEST');

    return Scaffold(
      backgroundColor: MkColors.primaryInk,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MkColors.pearlLavender.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MkColors.champagne.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      MkCircleIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close pass',
                        onDark: true,
                        onTap: () => MkNavigation.popOrGo(
                          context,
                          fallbackPath: RoutePaths.events,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Official Entry Pass',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MkTypography.serifDisplayFont(
                            fontSize: 22,
                            color: MkColors.pureWhite,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: eventId == null
                      ? const MkEmptyState(
                          title: 'Edition Missing',
                          message: 'Select an edition from Home first.',
                        )
                      : ref
                          .watch(
                              scheduleDetailProvider((eventId, widget.scheduleId)))
                          .when(
                            loading: () => const MkDashboardSkeleton(),
                            error: (err, _) => MkErrorState(
                              title: 'Pass Unavailable',
                              message: ErrorMapper.fromObject(err).message,
                              onRetry: () => ref.invalidate(
                                scheduleDetailProvider(
                                    (eventId, widget.scheduleId)),
                              ),
                            ),
                            data: (item) {
                              final start = item.startsAt.toLocal();
                              final confirmed = app?.isSubmitted == true;
                              return Center(
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.all(24),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 420,
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: MkColors.pureWhite,
                                        borderRadius: BorderRadius.circular(32),
                                        boxShadow: MkShadows.pastelLifted,
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(24),
                                            decoration: const BoxDecoration(
                                              color: MkColors.deepRoyalPlum,
                                              borderRadius: BorderRadius.vertical(
                                                top: Radius.circular(32),
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  (edition?.title ??
                                                          'MISS KARNATAKA')
                                                      .toUpperCase(),
                                                  style: MkTypography.eyebrow
                                                      .copyWith(
                                                    color: MkColors.champagne,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  item.title,
                                                  style: MkTypography
                                                      .serifDisplayFont(
                                                    fontSize: 24,
                                                    color: MkColors.pureWhite,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(26),
                                            child: Column(
                                              children: [
                                                Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    Container(
                                                      width: 176,
                                                      height: 176,
                                                      decoration: BoxDecoration(
                                                        color: MkColors.canvas,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                                22),
                                                        border: Border.all(
                                                          color: MkColors.border,
                                                        ),
                                                      ),
                                                      child: const Icon(
                                                        Icons.qr_code_2_rounded,
                                                        size: 136,
                                                        color: MkColors.primaryInk,
                                                      ),
                                                    ),
                                                    AnimatedBuilder(
                                                      animation:
                                                          _scanController,
                                                      builder: (context, _) {
                                                        final dy = -72 +
                                                            (_scanController
                                                                    .value *
                                                                144);
                                                        return Transform
                                                            .translate(
                                                          offset: Offset(0, dy),
                                                          child: Container(
                                                            width: 156,
                                                            height: 2.5,
                                                            decoration:
                                                                BoxDecoration(
                                                              color: MkColors
                                                                  .softViolet,
                                                              boxShadow: [
                                                                BoxShadow(
                                                                  color: MkColors
                                                                      .softViolet
                                                                      .withValues(
                                                                          alpha:
                                                                              0.5),
                                                                  blurRadius: 8,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 18),
                                                MkFloatingPill(
                                                  label: confirmed
                                                      ? 'VERIFIED ENTRY · $code'
                                                      : 'CONTESTANT CODE · $code',
                                                  onDark: false,
                                                ),
                                                const SizedBox(height: 20),
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: _meta(
                                                        'DATE',
                                                        DateFormat('d MMM y')
                                                            .format(start),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: _meta(
                                                        'TIME',
                                                        DateFormat('h:mm a')
                                                            .format(start),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: _meta(
                                                        'STATUS',
                                                        confirmed
                                                            ? 'CONFIRMED'
                                                            : 'DRAFT',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (item.venueDetails !=
                                                    null) ...[
                                                  const SizedBox(height: 14),
                                                  _meta(
                                                    'VENUE',
                                                    item.venueDetails!,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                      },
                    ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: MkTypography.eyebrow.copyWith(
            fontSize: 9,
            color: MkColors.secondaryInk,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: MkTypography.bodyMedium.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
