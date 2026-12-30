import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/authentication/auth_provider.dart';
import '../core/authentication/auth_session.dart';
import '../core/authentication/session_sync.dart';
import '../core/localization/app_strings.dart';
import '../core/network/api_client.dart';
import '../core/version/app_update_dialog.dart';
import '../core/version/app_version_models.dart';
import '../core/version/app_version_service.dart';
import '../features/home/presentation/view_models/home_view_model.dart';
import 'router/app_router.dart';
import 'router/route_paths.dart';
import 'theme/app_theme.dart';

class MissKarnatakaContestantApp extends ConsumerStatefulWidget {
  const MissKarnatakaContestantApp({super.key});

  @override
  ConsumerState<MissKarnatakaContestantApp> createState() =>
      _MissKarnatakaContestantAppState();
}

class _MissKarnatakaContestantAppState
    extends ConsumerState<MissKarnatakaContestantApp>
    with WidgetsBindingObserver {
  bool _syncedCurrentSession = false;
  bool _isCheckingUpdate = false;
  bool _isShowingUpdateDialog = false;
  String? _dismissedOptionalVersionKey;
  DateTime? _lastUpdateCheckAt;
  AppUpdateInfo? _pendingUpdateInfo;
  GoRouterDelegate? _routerDelegate;

  static const Duration _resumeCheckCooldown = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = ref.read(authProvider);
      if (auth.status == AuthStatus.authenticated) {
        _syncAuthenticatedSession();
      }
      _attachRouterListener();
      unawaited(_checkForAppUpdate(force: true));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _routerDelegate?.removeListener(_handleRouteChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkForAppUpdate());
      if (ref.read(authProvider).isAuthenticated) {
        unawaited(
          ref
              .read(deviceTelemetryServiceProvider)
              .sendPresencePing(ref.read(apiClientProvider)),
        );
      }
    }
  }

  void _attachRouterListener() {
    final delegate = ref.read(appRouterProvider).routerDelegate;
    if (_routerDelegate == delegate) return;
    _routerDelegate?.removeListener(_handleRouteChanged);
    _routerDelegate = delegate;
    delegate.addListener(_handleRouteChanged);
  }

  void _handleRouteChanged() {
    if (_pendingUpdateInfo != null && !_isShowingUpdateDialog) {
      _maybePresentPendingUpdate();
    }
  }

  Future<void> _checkForAppUpdate({bool force = false}) async {
    if (!mounted || _isCheckingUpdate || _isShowingUpdateDialog) return;
    final now = DateTime.now();
    if (!force &&
        _lastUpdateCheckAt != null &&
        now.difference(_lastUpdateCheckAt!) < _resumeCheckCooldown) {
      return;
    }

    _isCheckingUpdate = true;
    _lastUpdateCheckAt = now;
    try {
      final info = await ref.read(appVersionServiceProvider).checkForUpdate();
      if (!mounted || info == null || !info.updateAvailable) {
        _pendingUpdateInfo = null;
        return;
      }
      if (!info.isForceUpdate &&
          _dismissedOptionalVersionKey == info.versionKey) {
        return;
      }
      _pendingUpdateInfo = info;
      _maybePresentPendingUpdate();
    } finally {
      _isCheckingUpdate = false;
    }
  }

  void _maybePresentPendingUpdate() {
    final info = _pendingUpdateInfo;
    if (!mounted || info == null || _isShowingUpdateDialog) return;

    final router = ref.read(appRouterProvider);
    final currentPath = router.routerDelegate.currentConfiguration.uri.path;
    if (currentPath == RoutePaths.splash) {
      return;
    }

    final navContext = ref.read(rootNavigatorKeyProvider).currentContext;
    if (navContext == null || !navContext.mounted) return;

    _isShowingUpdateDialog = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !navContext.mounted) {
        _isShowingUpdateDialog = false;
        return;
      }
      unawaited(
        AppUpdateDialog.show(
          navContext,
          info,
          onLater: () {
            _dismissedOptionalVersionKey = info.versionKey;
          },
        ).whenComplete(() {
          _isShowingUpdateDialog = false;
          if (!info.isForceUpdate && _pendingUpdateInfo?.versionKey == info.versionKey) {
            _pendingUpdateInfo = null;
          }
        }),
      );
    });
  }

  void _syncAuthenticatedSession() {
    if (_syncedCurrentSession) return;
    _syncedCurrentSession = true;
    final router = ref.read(appRouterProvider);
    unawaited(
      SessionSyncCoordinator.syncAuthenticatedSession(
        ref,
        isMounted: () => mounted,
        onDeepLinkTap: (path) {
          if (path.startsWith('/')) {
            router.go(path);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (prev, next) {
      if (next.status == AuthStatus.authenticated) {
        final switchedAccount =
            SessionSyncCoordinator.didSwitchAccount(prev, next);
        if (switchedAccount) {
          SessionSyncCoordinator.clearUserSessionData(ref);
          _syncedCurrentSession = false;
        }
        if (prev?.status != AuthStatus.authenticated || switchedAccount) {
          _syncAuthenticatedSession();
        }
      } else {
        _syncedCurrentSession = false;
        if (prev?.status == AuthStatus.authenticated ||
            next.status == AuthStatus.unauthenticated ||
            next.status == AuthStatus.expired) {
          SessionSyncCoordinator.clearUserSessionData(ref);
        }
      }
    });

    ref.listen<String?>(selectedEditionIdProvider, (prevEventId, nextEventId) {
      if (nextEventId == null || nextEventId == prevEventId) return;
      unawaited(
        SessionSyncCoordinator.syncEditionScopedData(
          ref,
          eventId: nextEventId,
          isMounted: () => mounted,
        ),
      );
    });

    final router = ref.watch(appRouterProvider);
    final language = ref.watch(appLanguageProvider);

    return MaterialApp.router(
      title: 'Miss Karnataka',
      debugShowCheckedModeBanner: true,
      theme: AppTheme.light(),
      routerConfig: router,
      locale: Locale(language == AppLanguage.kn ? 'kn' : 'en'),
      supportedLocales: const [Locale('en'), Locale('kn')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
