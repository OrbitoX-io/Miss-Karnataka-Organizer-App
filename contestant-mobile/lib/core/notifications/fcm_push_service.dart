import 'dart:async';
import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../firebase_options.dart';

const String mkNotificationChannelId = 'mk_updates_channel';
const String mkNotificationChannelName = 'Miss Karnataka Updates';
const String mkNotificationChannelDesc =
    'Official Miss Karnataka registration, payment, KYC, and event alerts.';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {
      // Allow graceful handling when default native options are already loaded.
    }
  }
}

typedef FcmTokenRegisterCallback = Future<void> Function(
  String platform,
  String token,
);
typedef FcmForegroundMessageCallback = void Function(RemoteMessage message);
typedef FcmDeepLinkTapCallback = void Function(String deepLinkPath);

class FcmPushService {
  FcmPushService({
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _localNotifications;
  bool _initialized = false;
  bool _localInitDone = false;
  bool _tokenRegistered = false;
  bool _handledInitialMessage = false;
  FcmTokenRegisterCallback? _onRegisterToken;
  FcmForegroundMessageCallback? _onForegroundMessage;
  FcmDeepLinkTapCallback? _onDeepLinkTap;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;

  static String resolveDeepLink({
    Map<String, dynamic> data = const {},
    String? title,
    String? body,
  }) {
    final explicit = data['deepLinkPath']?.toString().trim();
    if (explicit != null && explicit.startsWith('/')) {
      return explicit;
    }

    final category = data['category']?.toString().toUpperCase() ?? '';
    if (category == 'PAYMENT') return '/journey/payment';
    if (category == 'KYC') return '/profile/kyc-status';

    final lower = '${title ?? ''} ${body ?? ''}'.toLowerCase();
    if (lower.contains('payment') || lower.contains('receipt')) {
      return '/journey/payment';
    }
    if (lower.contains('kyc') ||
        lower.contains('identity') ||
        lower.contains('document')) {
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
    if (lower.contains('welcome') || lower.contains('greeting')) {
      return '/home';
    }
    return '/journey';
  }

  Future<void> _ensureLocalNotifications() async {
    if (_localInitDone || kIsWeb) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    try {
      await _localNotifications.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: (details) {
          final payload = details.payload?.trim();
          if (payload != null && payload.startsWith('/')) {
            _onDeepLinkTap?.call(payload);
          }
        },
      );

      final androidImpl = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        await androidImpl.requestNotificationsPermission();
        await androidImpl.createNotificationChannel(
          const AndroidNotificationChannel(
            mkNotificationChannelId,
            mkNotificationChannelName,
            description: mkNotificationChannelDesc,
            importance: Importance.high,
          ),
        );
      }
      final iosImpl = _localNotifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      _localInitDone = true;
    } catch (_) {}
  }

  Future<void> showForegroundBanner(RemoteMessage message) async {
    if (kIsWeb || !_localInitDone) return;
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    if (title == null || title.trim().isEmpty) return;

    final deepLink = resolveDeepLink(
      data: message.data,
      title: title,
      body: body,
    );
    final id = (message.data['notificationId']?.toString() ??
            message.messageId ??
            title)
        .hashCode;

    try {
      await _localNotifications.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            mkNotificationChannelId,
            mkNotificationChannelName,
            channelDescription: mkNotificationChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: deepLink,
      );
    } catch (_) {}
  }

  Future<bool> initializeAndRegister({
    required FcmTokenRegisterCallback onRegisterToken,
    required FcmForegroundMessageCallback onForegroundMessage,
    required FcmDeepLinkTapCallback onDeepLinkTap,
  }) async {
    _onRegisterToken = onRegisterToken;
    _onForegroundMessage = onForegroundMessage;
    _onDeepLinkTap = onDeepLinkTap;

    if (Firebase.apps.isEmpty || kIsWeb) return false;
    try {
      final messaging = FirebaseMessaging.instance;
      await _ensureLocalNotifications();

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      final authorized =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!authorized) return false;

      if (!kIsWeb && Platform.isIOS) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      final platform = Platform.isIOS ? 'IOS' : 'ANDROID';
      if (!_tokenRegistered) {
        try {
          final fcmToken = await messaging.getToken();
          if (fcmToken != null && fcmToken.length >= 20) {
            await onRegisterToken(platform, fcmToken);
            _tokenRegistered = true;
          }
        } catch (_) {
          // Keep listeners active so foreground/background taps and token refresh still work.
        }
      }

      if (!_initialized) {
        _initialized = true;

        _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
          if (newToken.length >= 20) {
            final registerCb = _onRegisterToken;
            if (registerCb != null) {
              unawaited(
                registerCb(platform, newToken).then(
                  (_) => _tokenRegistered = true,
                  onError: (_) {},
                ),
              );
            }
          }
        });

        _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
          _onForegroundMessage?.call(message);
          if (kIsWeb || !Platform.isIOS) {
            // On iOS, setForegroundNotificationPresentationOptions already shows the banner.
            unawaited(showForegroundBanner(message));
          }
        });

        _onOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
          final title = message.notification?.title ??
              message.data['title']?.toString();
          final body =
              message.notification?.body ?? message.data['body']?.toString();
          final deepLink = resolveDeepLink(
            data: message.data,
            title: title,
            body: body,
          );
          _onDeepLinkTap?.call(deepLink);
        });

        if (!_handledInitialMessage) {
          _handledInitialMessage = true;
          final initialMessage = await messaging.getInitialMessage();
          if (initialMessage != null) {
            final title = initialMessage.notification?.title ??
                initialMessage.data['title']?.toString();
            final body = initialMessage.notification?.body ??
                initialMessage.data['body']?.toString();
            final deepLink = resolveDeepLink(
              data: initialMessage.data,
              title: title,
              body: body,
            );
            _onDeepLinkTap?.call(deepLink);
          }
        }
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _onMessageSub?.cancel();
    await _onOpenedSub?.cancel();
    _tokenRefreshSub = null;
    _onMessageSub = null;
    _onOpenedSub = null;
    _onRegisterToken = null;
    _onForegroundMessage = null;
    _onDeepLinkTap = null;
    _initialized = false;
    _tokenRegistered = false;
  }
}
