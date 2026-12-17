import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/authentication/auth_provider.dart';
import '../core/authentication/auth_session.dart';
import '../core/localization/app_strings.dart';
import '../features/notifications/presentation/view_models/notifications_view_model.dart';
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
        _syncMessagingForAuthenticatedSession();
      }
    });
  }

  void _syncMessagingForAuthenticatedSession() {
    if (_syncedCurrentSession) return;
    _syncedCurrentSession = true;
    final router = ref.read(appRouterProvider);
    final notifNotifier = ref.read(notificationsViewModelProvider.notifier);
    unawaited(
      notifNotifier.registerPushIfAvailable(
        onDeepLinkTap: (path) {
          if (path.startsWith('/')) {
            router.go(path);
          }
        },
      ),
    );
    unawaited(notifNotifier.syncFromServer());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (prev, next) {
      if (next.status == AuthStatus.authenticated &&
          prev?.status != AuthStatus.authenticated) {
        _syncMessagingForAuthenticatedSession();
      } else if (next.status != AuthStatus.authenticated) {
        _syncedCurrentSession = false;
      }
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
