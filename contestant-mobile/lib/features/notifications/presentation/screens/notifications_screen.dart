import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../view_models/notifications_view_model.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _refreshAlerts(WidgetRef ref) async {
    await ref.read(homeViewModelProvider.notifier).load();
    final selectedEdition =
        ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final auth = ref.read(authProvider);
    final eventId = selectedEdition?.id;
    if (auth.isAuthenticated && eventId != null) {
      await ref.read(applicationViewModelProvider.notifier).loadForEvent(
            eventId,
            isAuthenticated: true,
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
  Widget build(BuildContext context, WidgetRef ref) {
    final notifState = ref.watch(notificationsViewModelProvider);
    final notifier = ref.read(notificationsViewModelProvider.notifier);
    final visible = notifState.visibleItems;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: MkColors.primaryPlum,
          onRefresh: () => _refreshAlerts(ref),
          child: MkPageScroll(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MkPageHeader(
                  eyebrow: 'ALERTS & UPDATES',
                  title: 'Alerts',
                  subtitle: notifState.unreadCount > 0
                      ? '${notifState.unreadCount} unread notifications'
                      : 'Official pageant communications & updates',
                  trailing: notifState.unreadCount > 0
                      ? TextButton(
                          onPressed: notifier.markAllRead,
                          child: Text(
                            'Mark All Read',
                            style: MkTypography.label.copyWith(
                              color: MkColors.primaryPlum,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: MkSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      MkFilterPill(
                        label: 'All (${notifState.items.length})',
                        selected: notifState.filter == NotificationFilter.all,
                        onTap: () => notifier.setFilter(NotificationFilter.all),
                      ),
                      const SizedBox(width: 8),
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
                const SizedBox(height: MkSpacing.md),
                if (visible.isEmpty)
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
                    return Padding(
                      padding: const EdgeInsets.only(bottom: MkSpacing.sm),
                      child: MkStaggeredEntrance(
                        index: i,
                        child: MkCard(
                          backgroundColor: isUnread
                              ? const Color(0xFFFCFAFD)
                              : MkColors.surface,
                          borderColor:
                              isUnread ? MkColors.lavender : MkColors.border,
                          onTap: () async {
                            await notifier.markAsRead(item.id);
                            if (context.mounted &&
                                item.deepLinkPath != null &&
                                item.deepLinkPath!.isNotEmpty) {
                              context.go(item.deepLinkPath!);
                            }
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (isUnread) ...[
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: MkColors.primaryPlum,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  MkStatusBadge(
                                    label: isUnread ? 'NEW' : item.channel,
                                    tone: isUnread
                                        ? MkBadgeTone.gold
                                        : MkBadgeTone.neutral,
                                    compact: true,
                                  ),
                                  const Spacer(),
                                  Text(
                                    DateFormat('d MMM • h:mm a')
                                        .format(item.sentAt.toLocal()),
                                    style: MkTypography.caption,
                                  ),
                                ],
                              ),
                              const SizedBox(height: MkSpacing.xs),
                              Text(item.title, style: MkTypography.cardTitle),
                              if (item.body.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  item.body,
                                  style: MkTypography.body.copyWith(
                                    color: MkColors.secondaryInk,
                                  ),
                                ),
                              ],
                              if (item.deepLinkPath != null &&
                                  item.deepLinkPath!.isNotEmpty) ...[
                                const SizedBox(height: MkSpacing.xs),
                                Row(
                                  children: [
                                    Text(
                                      'Open destination',
                                      style: MkTypography.caption.copyWith(
                                        color: MkColors.primaryPlum,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 14,
                                      color: MkColors.primaryPlum,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
