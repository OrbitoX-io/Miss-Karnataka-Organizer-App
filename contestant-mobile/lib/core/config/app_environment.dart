import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnvName { development, staging, production }

@immutable
class AppEnvironment {
  const AppEnvironment({
    required this.name,
    required this.apiBaseUrl,
    required this.appVersion,
    required this.enableFirebase,
    required this.enableAppCheck,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.sendTimeout,
  });

  final AppEnvName name;
  final String apiBaseUrl;
  final String appVersion;
  final bool enableFirebase;
  final bool enableAppCheck;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;

  bool get isProduction => name == AppEnvName.production;
  bool get isDevelopment => name == AppEnvName.development;

  static String _defaultDevBaseUrl() {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  factory AppEnvironment.fromDartDefines([AppEnvName? overrideEnv]) {
    const rawEnv =
        String.fromEnvironment('MK_ENV', defaultValue: 'development');
    const customBaseUrl =
        String.fromEnvironment('MK_API_BASE_URL', defaultValue: '');
    const appVersion =
        String.fromEnvironment('MK_APP_VERSION', defaultValue: '1.0.0');
    const enableFirebaseFlag =
        bool.fromEnvironment('MK_ENABLE_FIREBASE', defaultValue: true);
    const enableAppCheckFlag =
        bool.fromEnvironment('MK_ENABLE_APP_CHECK', defaultValue: false);

    final resolvedEnv = overrideEnv ??
        switch (rawEnv.toLowerCase()) {
          'prod' || 'production' => AppEnvName.production,
          'stage' || 'staging' => AppEnvName.staging,
          _ => AppEnvName.development,
        };

    final baseUrl = customBaseUrl.isNotEmpty
        ? customBaseUrl
        : switch (resolvedEnv) {
            AppEnvName.production => 'https://api.misskarnataka.in/api/v1',
            AppEnvName.staging => 'https://staging-api.misskarnataka.in/api/v1',
            AppEnvName.development => _defaultDevBaseUrl(),
          };

    return AppEnvironment(
      name: resolvedEnv,
      apiBaseUrl: baseUrl,
      appVersion: appVersion,
      enableFirebase:
          resolvedEnv != AppEnvName.development || enableFirebaseFlag,
      enableAppCheck:
          resolvedEnv != AppEnvName.development || enableAppCheckFlag,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 45),
    );
  }
}

final appEnvironmentProvider = Provider<AppEnvironment>((ref) {
  return AppEnvironment.fromDartDefines();
});
