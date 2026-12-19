import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/authentication/auth_provider.dart';
import '../core/authentication/auth_session.dart';
import '../core/authentication/session_sync.dart';
import '../core/localization/app_strings.dart';
import '../features/home/presentation/view_models/home_view_model.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class MissKarnatakaContestantApp extends ConsumerStatefulWidget {
  const MissKarnatakaContestantApp({super.key});

  @override
  ConsumerState<MissKarnatakaContestantApp> createState() =>
      _MissKarnatakaContestantAppState();
}

class _MissKarnatakaContestantAppState
    extends ConsumerState<MissKarnatakaContestantApp> {
  bool _syncedCurrentSession = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = ref.read(authProvider);
      if (auth.status == AuthStatus.authenticated) {
        _syncAuthenticatedSession();
      }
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
