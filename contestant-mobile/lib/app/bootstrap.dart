import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/authentication/auth_provider.dart';
import '../core/authentication/auth_service.dart';
import '../core/config/app_environment.dart';
import '../core/config/firebase_config.dart';
import '../core/network/api_client.dart';
import '../firebase_options.dart';
import 'app.dart';

Future<void> bootstrap({AppEnvName? environmentOverride}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final env = AppEnvironment.fromDartDefines(environmentOverride);
  final fbConfig = FirebaseRuntimeConfig.fromDartDefines();

  if (env.enableFirebase || fbConfig.hasDartDefineOptions || fbConfig.useAuthEmulator) {
    try {
      final options = fbConfig.toFirebaseOptions() ??
          DefaultFirebaseOptions.currentPlatform;
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }
      if (fbConfig.useAuthEmulator && Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.useAuthEmulator(
          fbConfig.authEmulatorHost,
          fbConfig.authEmulatorPort,
        );
      }
      if (env.enableAppCheck && Firebase.apps.isNotEmpty) {
        await FirebaseAppCheck.instance.activate(
          androidProvider: kReleaseMode
              ? AndroidProvider.playIntegrity
              : AndroidProvider.debug,
          appleProvider: kReleaseMode
              ? AppleProvider.appAttest
              : AppleProvider.debug,
        );
      }
    } catch (_) {
      // Allow local dev builds without bundled GoogleService-Info.plist / google-services.json
      // to operate cleanly against public endpoints and Bearer token testing.
    }
  }

  final container = ProviderContainer(
    overrides: [
      appEnvironmentProvider.overrideWithValue(env),
      tokenProviderCallbackProvider.overrideWith((ref) {
        final gateway = ref.watch(authGatewayProvider);
        return ({bool forceRefresh = false}) =>
            gateway.getCurrentToken(forceRefresh: forceRefresh);
      }),
      appCheckProviderCallbackProvider.overrideWith((ref) {
        return () async {
          if (!env.enableAppCheck || Firebase.apps.isEmpty) return null;
          return FirebaseAppCheck.instance.getToken(false);
        };
      }),
      sessionExpiredCallbackProvider.overrideWith((ref) {
        return () => ref.read(authProvider.notifier).handleSessionExpired();
      }),
    ],
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MissKarnatakaContestantApp(),
    ),
  );
}
