import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/notifications/fcm_push_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../application/data/models/application_models.dart';
import '../../../profile/data/repositories/account_repository.dart';

enum NotificationFilter { all, unread }

final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

@immutable
class ContestantNotification {
  const ContestantNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.sentAt,
    required this.channel,
    required this.isRead,
    this.eventId,
    this.imageUrl,
    this.deepLinkPath,
  });

  final String id;
  final String title;
  final String body;
  final DateTime sentAt;
  final String channel;
  final bool isRead;
  final String? eventId;
  final String? imageUrl;
  final String? deepLinkPath;

  ContestantNotification copyWith({bool? isRead}) {
    return ContestantNotification(
      id: id,
      title: title,
      body: body,
      sentAt: sentAt,
      channel: channel,
      isRead: isRead ?? this.isRead,
      eventId: eventId,
      imageUrl: imageUrl,
      deepLinkPath: deepLinkPath,
    );
  }
}

@immutable
class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.filter = NotificationFilter.all,
    this.pushEnabled = false,
  });

  final List<ContestantNotification> items;
  final NotificationFilter filter;
  final bool pushEnabled;

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<ContestantNotification> get visibleItems =>
      filter == NotificationFilter.unread
          ? items.where((n) => !n.isRead).toList()
          : items;

  NotificationsState copyWith({
    List<ContestantNotification>? items,
    NotificationFilter? filter,
    bool? pushEnabled,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      filter: filter ?? this.filter,
      pushEnabled: pushEnabled ?? this.pushEnabled,
    );
  }
}

class NotificationsViewModel extends StateNotifier<NotificationsState> {
  NotificationsViewModel({
    required AccountRepository accountRepository,
    required SecureStorageService storage,
    FcmPushService? pushService,
  })  : _accountRepo = accountRepository,
        _storage = storage,
        _pushService = pushService ?? FcmPushService(),
        super(const NotificationsState());

  final AccountRepository _accountRepo;
  final SecureStorageService _storage;
  final FcmPushService _pushService;

  Future<void> syncFromServer() async {
    try {
      final page = await _accountRepo.listNotifications(limit: 50);
      final readIds = await _storage.readNotificationIds();
      final map = <String, ContestantNotification>{
        for (final existing in state.items) existing.id: existing,
      };

      for (final item in page.items) {
        final deepLink = (item.deepLinkPath != null &&
                item.deepLinkPath!.startsWith('/'))
            ? item.deepLinkPath
            : FcmPushService.resolveDeepLink(
                data: {'category': item.category},
                title: item.title,
                body: item.body,
              );
        map[item.id] = ContestantNotification(
          id: item.id,
          title: item.title,
          body: item.body,
          sentAt: item.createdAt,
          channel: item.channel,
          isRead: item.isRead || readIds.contains(item.id),
          eventId: item.eventId,
          imageUrl: item.imageUrl,
          deepLinkPath: deepLink,
        );
      }

      final sorted = map.values.toList()
        ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
      state = state.copyWith(items: sorted);
    } catch (_) {
      // Allow graceful fallback to journey notifications when offline or in mocked tests.
    }
  }

  Future<void> syncFromJourney(
    ApplicationJourney? journey, {
    List<dynamic> announcements = const [],
  }) async {
    final readIds = await _storage.readNotificationIds();
    final map = <String, ContestantNotification>{
      for (final existing in state.items) existing.id: existing,
    };

    if (journey != null) {
      for (final item in journey.notifications) {
        final deepLink = FcmPushService.resolveDeepLink(
          title: item.title,
          body: item.body,
        );
        map[item.notificationId] = ContestantNotification(
          id: item.notificationId,
          title: item.title,
          body: item.body,
          sentAt: item.sentAt,
          channel: item.channel,
          isRead: readIds.contains(item.notificationId),
          eventId: item.eventId,
          deepLinkPath: deepLink,
        );
      }
    }

    final sorted = map.values.toList()
      ..sort((a, b) => b.sentAt.compareTo(a.sentAt));

    state = state.copyWith(items: sorted);
  }

  Future<void> registerPushIfAvailable({
    FcmDeepLinkTapCallback? onDeepLinkTap,
  }) async {
    if (Firebase.apps.isEmpty || kIsWeb) return;
    final enabled = await _pushService.initializeAndRegister(
      onRegisterToken: (platform, fcmToken) async {
        final tokenId = await _accountRepo.registerDeviceToken(
          platform: platform,
          fcmToken: fcmToken,
        );
        if (tokenId.isNotEmpty) {
          await _storage.saveDeviceTokenId(tokenId);
        }
      },
      onForegroundMessage: (msg) {
        final nid = msg.data['notificationId']?.toString() ??
            msg.data['campaignId']?.toString() ??
            msg.messageId ??
            DateTime.now().millisecondsSinceEpoch.toString();
        final imageUrl = msg.data['imageUrl']?.toString() ??
            msg.notification?.android?.imageUrl ??
            msg.notification?.apple?.imageUrl;
        ingestPushMessage(
          notificationId: nid,
          title: msg.notification?.title ??
              msg.data['title']?.toString() ??
              'Miss Karnataka Update',
          body: msg.notification?.body ?? msg.data['body']?.toString() ?? '',
          eventId: msg.data['eventId']?.toString(),
          imageUrl: imageUrl,
          deepLinkPath: msg.data['deepLinkPath']?.toString(),
        );
      },
      onDeepLinkTap: onDeepLinkTap ?? (_) {},
    );
    if (enabled) {
      state = state.copyWith(pushEnabled: true);
    }
  }

  Future<void> unregisterPushOnLogout() async {
    final tokenId = await _storage.readDeviceTokenId();
    if (tokenId != null && tokenId.isNotEmpty) {
      try {
        await _accountRepo.deleteDeviceToken(tokenId);
      } catch (_) {}
    }
    if (Firebase.apps.isNotEmpty && !kIsWeb) {
      try {
        await FirebaseMessaging.instance.deleteToken();
      } catch (_) {}
    }
    await _pushService.dispose();
    state = const NotificationsState();
  }

  Future<void> ingestPushMessage({
    required String notificationId,
    required String title,
    required String body,
    String? eventId,
    String? imageUrl,
    String? deepLinkPath,
  }) async {
    final readIds = await _storage.readNotificationIds();
    final resolvedDeepLink =
        (deepLinkPath != null && deepLinkPath.startsWith('/'))
            ? deepLinkPath
            : FcmPushService.resolveDeepLink(title: title, body: body);
    final updated = List<ContestantNotification>.from(state.items)
      ..removeWhere((n) => n.id == notificationId)
      ..insert(
        0,
        ContestantNotification(
          id: notificationId,
          title: title,
          body: body,
          sentAt: DateTime.now(),
          channel: 'FCM',
          isRead: readIds.contains(notificationId),
          eventId: eventId,
          imageUrl: imageUrl,
          deepLinkPath: resolvedDeepLink,
        ),
      );
    state = state.copyWith(items: updated);
  }

  void setFilter(NotificationFilter filter) {
    state = state.copyWith(filter: filter);
  }

  Future<void> markAsRead(String id) async {
    final readIds = await _storage.readNotificationIds();
    readIds.add(id);
    await _storage.saveReadNotificationIds(readIds);
    state = state.copyWith(
      items: state.items
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList(),
    );
    if (_uuidPattern.hasMatch(id)) {
      try {
        await _accountRepo.markNotificationRead(id);
      } catch (_) {}
    }
  }

  Future<void> markAllRead() async {
    final readIds = await _storage.readNotificationIds();
    for (final item in state.items) {
      readIds.add(item.id);
    }
    await _storage.saveReadNotificationIds(readIds);
    state = state.copyWith(
      items: state.items.map((n) => n.copyWith(isRead: true)).toList(),
    );
    try {
      await _accountRepo.markAllNotificationsRead();
    } catch (_) {}
  }

  Future<void> dismissNotification(String id) async {
    final readIds = await _storage.readNotificationIds();
    readIds.add(id);
    await _storage.saveReadNotificationIds(readIds);
    state = state.copyWith(
      items: state.items.where((n) => n.id != id).toList(),
    );
    if (_uuidPattern.hasMatch(id)) {
      try {
        await _accountRepo.markNotificationRead(id);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _pushService.dispose();
    super.dispose();
  }
}

final notificationsViewModelProvider =
    StateNotifierProvider<NotificationsViewModel, NotificationsState>((ref) {
  return NotificationsViewModel(
    accountRepository: ref.watch(accountRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
  );
});
