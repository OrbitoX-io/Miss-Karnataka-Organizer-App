import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../application/data/models/application_models.dart';
import '../../../profile/data/repositories/account_repository.dart';

enum NotificationFilter { all, unread }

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
    this.deepLinkPath,
  });

  final String id;
  final String title;
  final String body;
  final DateTime sentAt;
  final String channel;
  final bool isRead;
  final String? eventId;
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
  })  : _accountRepo = accountRepository,
        _storage = storage,
        super(const NotificationsState());

  final AccountRepository _accountRepo;
  final SecureStorageService _storage;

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
        final deepLink = _inferDeepLink(item.title, item.body);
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

  Future<void> registerPushIfAvailable() async {
    if (Firebase.apps.isEmpty || kIsWeb) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      final authorized =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!authorized) return;

      final fcmToken = await messaging.getToken();
      if (fcmToken == null || fcmToken.length < 20) return;

      final platform = Platform.isIOS ? 'IOS' : 'ANDROID';
      final tokenId = await _accountRepo.registerDeviceToken(
        platform: platform,
        fcmToken: fcmToken,
      );
      if (tokenId.isNotEmpty) {
        await _storage.saveDeviceTokenId(tokenId);
      }
      state = state.copyWith(pushEnabled: true);

      FirebaseMessaging.onMessage.listen((msg) {
        final nid = msg.data['notificationId']?.toString() ??
            msg.data['campaignId']?.toString() ??
            msg.messageId ??
            DateTime.now().millisecondsSinceEpoch.toString();
        ingestPushMessage(
          notificationId: nid,
          title: msg.notification?.title ?? 'Miss Karnataka Update',
          body: msg.notification?.body ?? '',
          eventId: msg.data['eventId']?.toString(),
        );
      });
    } catch (_) {}
  }

  Future<void> unregisterPushOnLogout() async {
    final tokenId = await _storage.readDeviceTokenId();
    if (tokenId != null && tokenId.isNotEmpty) {
      try {
        await _accountRepo.deleteDeviceToken(tokenId);
      } catch (_) {}
    }
    state = state.copyWith(pushEnabled: false);
  }

  Future<void> ingestPushMessage({
    required String notificationId,
    required String title,
    required String body,
    String? eventId,
  }) async {
    final readIds = await _storage.readNotificationIds();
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
          deepLinkPath: _inferDeepLink(title, body),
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
  }

  Future<void> dismissNotification(String id) async {
    final readIds = await _storage.readNotificationIds();
    readIds.add(id);
    await _storage.saveReadNotificationIds(readIds);
    state = state.copyWith(
      items: state.items.where((n) => n.id != id).toList(),
    );
  }

  String _inferDeepLink(String title, String body) {
    final lower = '$title $body'.toLowerCase();
    if (lower.contains('payment') || lower.contains('receipt')) {
      return '/journey/payment';
    }
    if (lower.contains('identity') || lower.contains('document')) {
      return '/journey/documents';
    }
    if (lower.contains('portfolio') || lower.contains('photo')) {
      return '/journey/portfolio';
    }
    if (lower.contains('audition') ||
        lower.contains('schedule') ||
        lower.contains('event')) {
      return '/events';
    }
    return '/journey';
  }
}

final notificationsViewModelProvider =
    StateNotifierProvider<NotificationsViewModel, NotificationsState>((ref) {
  return NotificationsViewModel(
    accountRepository: ref.watch(accountRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
  );
});
