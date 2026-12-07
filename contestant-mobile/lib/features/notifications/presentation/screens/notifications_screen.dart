import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../view_models/notifications_view_model.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifState = ref.watch(notificationsViewModelProvider);
    final notifier = ref.read(notificationsViewModelProvider.notifier);
    final visible = notifState.visibleItems;

    return Scaffold(
      appBar: MkAppBar(
        title: 'Notifications',
        subtitle: '${notifState.unreadCount} Unread',
        showBack: false,
        actions: [
          if (notifState.unreadCount > 0)
            TextButton(
              onPressed: notifier.markAllRead,
              child: Text(
                'Mark All Read',
                style: MkTypography.label.copyWith(color: MkColors.deepPlum),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MkSpacing.lg,
              MkSpacing.xs,
              MkSpacing.lg,
              MkSpacing.xs,
            ),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('All (${notifState.items.length})'),
                  selected: notifState.filter == NotificationFilter.all,
                  onSelected: (_) => notifier.setFilter(NotificationFilter.all),
                ),
                const SizedBox(width: MkSpacing.xs),
                ChoiceChip(
                  label: Text('Unread (${notifState.unreadCount})'),
                  selected: notifState.filter == NotificationFilter.unread,
                  onSelected: (_) =>
                      notifier.setFilter(NotificationFilter.unread),
                ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? MkEmptyState(
                    title: notifState.filter == NotificationFilter.unread
                        ? 'All Caught Up'
                        : 'No Notifications Yet',
                    message:
                        'Official application status updates, payment confirmations, and event alerts will arrive here.',
                    icon: Icons.notifications_none_rounded,
                  )
                : ListView.separated(
                    padding: MkSpacing.screenPadding,
                    itemCount: visible.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: MkSpacing.sm),
                    itemBuilder: (context, i) {
                      final item = visible[i];
                      return MkStaggeredEntrance(
                        index: i,
                        child: MkCard(
                          backgroundColor: item.isRead
                              ? MkColors.pearlWhite
                              : MkColors.goldPale.withValues(alpha: 0.45),
                          borderColor: item.isRead
                              ? MkColors.border
                              : MkColors.champagneGold.withValues(alpha: 0.55),
                          onTap: () async {
                            await notifier.markAsRead(item.id);
                            if (context.mounted && item.deepLinkPath != null) {
                              context.go(item.deepLinkPath!);
                            }
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  MkStatusBadge(
                                    label: item.isRead ? item.channel : 'NEW',
                                    tone: item.isRead
                                        ? MkBadgeTone.neutral
                                        : MkBadgeTone.gold,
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
                                    color: MkColors.inkSecondary,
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
        ],
      ),
    );
  }
}
