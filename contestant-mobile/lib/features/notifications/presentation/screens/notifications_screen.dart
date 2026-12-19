import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../view_models/notifications_view_model.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshAlerts();
      }
    });
  }

  Future<void> _refreshAlerts() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      await ref.read(homeViewModelProvider.notifier).load();
      final selectedEdition =
          ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
      final auth = ref.read(authProvider);
      if (auth.isAuthenticated) {
        await ref
            .read(notificationsViewModelProvider.notifier)
            .syncFromServer();
      }
      final eventId = selectedEdition?.id;
      if (auth.isAuthenticated && eventId != null) {
        await ref.read(applicationViewModelProvider.notifier).loadForEvent(
              eventId,
              isAuthenticated: true,
              activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
            );
      }
      final journey =
          ref.read(applicationViewModelProvider).dataOrNull?.journey;
      await ref.read(notificationsViewModelProvider.notifier).syncFromJourney(
            journey,
          );
    } catch (_) {
      // Keep the screen usable if a refresh provider is temporarily unavailable.
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifState = ref.watch(notificationsViewModelProvider);
    final notifier = ref.read(notificationsViewModelProvider.notifier);
    final visible = notifState.visibleItems;

    return MkScaffold(
      body: RefreshIndicator(
        color: MkColors.softViolet,
        onRefresh: _refreshAlerts,
        child: MkPageScroll(
          bottomPadding: MkPageScroll.floatingNavClearance(context),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Demo Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (GoRouter.maybeOf(context)?.canPop() == true ||
                      Navigator.of(context).canPop()) ...[
                    MkCircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null && router.canPop()) {
                          router.pop();
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'THE LATEST',
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.softViolet,
                            fontSize: 10,
                            letterSpacing: 2.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Notifications',
                          style: MkTypography.serifDisplayFont(
                            color: MkColors.primaryInk,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (notifState.unreadCount > 0) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: notifier.markAllRead,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: MkColors.pureWhite,
                          borderRadius: MkRadii.pillAll,
                          boxShadow: MkShadows.pastelSoft,
                        ),
                        child: Text(
                          'Mark All Read',
                          style: MkTypography.label.copyWith(
                            color: MkColors.softViolet,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    MkFilterPill(
                      label: 'All (${notifState.items.length})',
                      selected: notifState.filter == NotificationFilter.all,
                      onTap: () => notifier.setFilter(NotificationFilter.all),
                    ),
                    const SizedBox(width: 10),
                    MkFilterPill(
                      label: 'Unread (${notifState.unreadCount})',
                      selected:
                          notifState.filter == NotificationFilter.unread,
                      onTap: () =>
                          notifier.setFilter(NotificationFilter.unread),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else if (visible.isEmpty)
                MkEmptyState(
                  title: notifState.filter == NotificationFilter.unread
                      ? 'All Caught Up'
                      : 'No Notifications Yet',
                  message:
                      'Official application status updates, payment confirmations, and event alerts will arrive here.',
                  icon: Icons.notifications_none_rounded,
                )
              else
                ...List.generate(visible.length, (i) {
                  final item = visible[i];
                  final isUnread = !item.isRead;
                  final (iconData, iconColor) =
                      _resolveVisual(item.title, item.body);

                  const cardRadius = BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(8),
                    bottomLeft: Radius.circular(8),
                    bottomRight: Radius.circular(24),
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: MkStaggeredEntrance(
                      index: i,
                      child: Dismissible(
                        key: ValueKey('notif_${item.id}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) =>
                            notifier.dismissNotification(item.id),
                        background: Container(
                          padding: const EdgeInsets.only(right: 24),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: MkColors.liveCoral,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: MkColors.pureWhite,
                            size: 26,
                          ),
                        ),
                        child: GestureDetector(
                          onTap: () async {
                            await notifier.markAsRead(item.id);
                            if (context.mounted &&
                                item.deepLinkPath != null &&
                                item.deepLinkPath!.isNotEmpty) {
                              MkNavigation.openRoute(
                                context,
                                item.deepLinkPath!,
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: isUnread
                                  ? MkColors.pureWhite
                                  : MkColors.pureWhite.withValues(alpha: 0.65),
                              borderRadius: cardRadius,
                              border: Border.all(
                                color: isUnread
                                    ? MkColors.softViolet
                                        .withValues(alpha: 0.30)
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                              boxShadow: isUnread
                                  ? [
                                      BoxShadow(
                                        color: MkColors.softViolet
                                            .withValues(alpha: 0.10),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: iconColor.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    iconData,
                                    color: iconColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: MkTypography.bodyMedium
                                                  .copyWith(
                                                color: MkColors.primaryInk,
                                                fontSize: 14,
                                                fontWeight: isUnread
                                                    ? FontWeight.w700
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            DateFormat('d MMM • h:mm a')
                                                .format(item.sentAt.toLocal()),
                                            style: MkTypography.caption.copyWith(
                                              color: MkColors.primaryInk
                                                  .withValues(alpha: 0.42),
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (item.body.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          item.body,
                                          style: MkTypography.body.copyWith(
                                            color: MkColors.primaryInk
                                                .withValues(
                                                    alpha:
                                                        isUnread ? 0.72 : 0.52),
                                            fontSize: 12.5,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                      if (item.imageUrl != null &&
                                          item.imageUrl!.trim().isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: Image.network(
                                            item.imageUrl!.trim(),
                                            height: 140,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const SizedBox.shrink(),
                                          ),
                                        ),
                                      ],
                                      if (item.deepLinkPath != null &&
                                          item.deepLinkPath!.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Text(
                                              'Open details',
                                              style:
                                                  MkTypography.caption.copyWith(
                                                color: MkColors.softViolet,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 14,
                                              color: MkColors.softViolet,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isUnread)
                                  Container(
                                    margin:
                                        const EdgeInsets.only(left: 12, top: 6),
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: MkColors.softViolet,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: MkColors.softViolet
                                              .withValues(alpha: 0.5),
                                          blurRadius: 6,
                                          spreadRadius: 2,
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
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  (IconData, Color) _resolveVisual(String title, String body) {
    final lower = '$title $body'.toLowerCase();
    if (lower.contains('reupload') ||
        lower.contains('blurry') ||
        lower.contains('action') ||
        lower.contains('payment')) {
      return (Icons.warning_amber_rounded, MkColors.warning);
    }
    if (lower.contains('approved') ||
        lower.contains('verified') ||
        lower.contains('submitted') ||
        lower.contains('confirmed')) {
      return (Icons.check_circle_outline_rounded, MkColors.success);
    }
    if (lower.contains('live') || lower.contains('stage')) {
      return (Icons.sensors_rounded, MkColors.liveCoral);
    }
    return (Icons.campaign_outlined, MkColors.softViolet);
  }
}
