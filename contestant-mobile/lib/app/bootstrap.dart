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
import '../core/errors/api_error.dart';
import '../core/errors/app_issues_provider.dart';
import '../core/network/api_client.dart';
import '../firebase_options.dart';
import 'app.dart';

Future<void> bootstrap({AppEnvName? environmentOverride}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final env = AppEnvironment.fromDartDefines(environmentOverride);
  final fbConfig = FirebaseRuntimeConfig.fromDartDefines();

  if (env.enableFirebase ||
      fbConfig.hasDartDefineOptions ||
      fbConfig.useAuthEmulator) {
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
              ? AppleProvider.appAttestWithDeviceCheckFallback
              : AppleProvider.debug,
        );
      }
    } catch (err) {
      if (kDebugMode) {
        debugPrint('[Bootstrap] Firebase init/AppCheck setup error: $err');
      }
      // Allow local dev builds without bundled GoogleService-Info.plist / google-services.json
      // to operate cleanly against public endpoints and Bearer token testing.
    }
  }

  Future<String?>? inFlightAppCheckFetch;
  DateTime? lastAppCheckFailureAt;
  ProviderContainer? boundContainer;
  AppIssueEntry? pendingInitialIssue;

  void recordAppCheckFailure(Object err) {
    final entry = AppIssueEntry(
      id: 'appcheck_${DateTime.now().microsecondsSinceEpoch}',
      timestamp: DateTime.now(),
      title: 'Firebase App Check Token Exchange Failed',
      message: err.toString(),
      code: ApiErrorCode.appCheckFailed,
      severity: AppIssueSeverity.error,
      source: 'FirebaseAppCheck.getToken',
      hint: issueResolutionHint(ApiErrorCode.appCheckFailed),
    );
    if (boundContainer != null) {
      boundContainer.read(appIssuesProvider.notifier).record(entry);
    } else {
      pendingInitialIssue = entry;
    }
  }

  Future<String?> fetchAppCheckToken() {
    if (!env.enableAppCheck || Firebase.apps.isEmpty) {
      return Future<String?>.value(null);
    }
    if (lastAppCheckFailureAt != null &&
        DateTime.now().difference(lastAppCheckFailureAt!) <
            const Duration(seconds: 10)) {
      return Future<String?>.value(null);
    }
    if (inFlightAppCheckFetch != null) {
      return inFlightAppCheckFetch!;
    }

    final future = () async {
      try {
        final token = await FirebaseAppCheck.instance.getToken(false);
        if (token != null && token.isNotEmpty) {
          lastAppCheckFailureAt = null;
          return token;
        }
        lastAppCheckFailureAt = DateTime.now();
        return null;
      } catch (err) {
        lastAppCheckFailureAt = DateTime.now();
        recordAppCheckFailure(err);
        if (kDebugMode) {
          debugPrint(
            '[AppCheck] getToken failed ($err). '
            'Verify Firebase App Check API is enabled/allowed on this API key '
            'and register the Simulator/Device debug token in Firebase Console.',
          );
        }
        return null;
      } finally {
        inFlightAppCheckFetch = null;
      }
    }();
    inFlightAppCheckFetch = future;
    return future;
  }

  final initialAppCheckToken = await fetchAppCheckToken();

  final container = ProviderContainer(
    overrides: [
      appEnvironmentProvider.overrideWithValue(env),
      cachedAppCheckTokenProvider.overrideWith((ref) => initialAppCheckToken),
      tokenProviderCallbackProvider.overrideWith((ref) {
        final gateway = ref.watch(authGatewayProvider);
        return ({bool forceRefresh = false}) =>
            gateway.getCurrentToken(forceRefresh: forceRefresh);
      }),
      appCheckProviderCallbackProvider.overrideWith((ref) {
        return fetchAppCheckToken;
      }),
      sessionExpiredCallbackProvider.overrideWith((ref) {
        return () => ref.read(authProvider.notifier).handleSessionExpired();
      }),
    ],
  );
  boundContainer = container;
  if (pendingInitialIssue != null) {
    container.read(appIssuesProvider.notifier).record(pendingInitialIssue!);
  }

  if (env.enableAppCheck && Firebase.apps.isNotEmpty) {
    FirebaseAppCheck.instance.onTokenChange.listen((token) {
      if (token != null && token.isNotEmpty) {
        lastAppCheckFailureAt = null;
        container.read(cachedAppCheckTokenProvider.notifier).state = token;
      }
    });
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MissKarnatakaContestantApp(),
    ),
  );
}
