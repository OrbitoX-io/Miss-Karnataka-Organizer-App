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

  static const String liveApiOrigin = 'https://api.femina.maxoratech.in';
  static const String liveApiBaseUrl = '$liveApiOrigin/api/v1';

  bool get isProduction => name == AppEnvName.production;
  bool get isDevelopment => name == AppEnvName.development;

  /// Root HTTP origin without the `/api/v1` prefix (e.g. `https://api.femina.maxoratech.in`).
  String get apiOrigin => originFromBaseUrl(apiBaseUrl);

  /// Live probe endpoint excluded from the `/api/v1` global prefix (`GET /health/live`).
  String get healthLiveUrl => '$apiOrigin/health/live';

  /// Readiness probe endpoint excluded from the `/api/v1` global prefix (`GET /health/ready`).
  String get healthReadyUrl => '$apiOrigin/health/ready';

  static String originFromBaseUrl(String baseUrl) {
    var normalized = baseUrl.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.endsWith('/api/v1')) {
      return normalized.substring(0, normalized.length - '/api/v1'.length);
    }
    return normalized;
  }

  /// Normalizes a domain, health URL, or base URL override into the canonical `/api/v1` base URL.
  static String normalizeApiBaseUrl(String rawUrl) {
    var normalized = rawUrl.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    for (final probeSuffix in const ['/health/live', '/health/ready']) {
      if (normalized.endsWith(probeSuffix)) {
        normalized = normalized.substring(
          0,
          normalized.length - probeSuffix.length,
        );
      }
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.endsWith('/api/v1')) {
      return normalized;
    }
    return '$normalized/api/v1';
  }

  static String _defaultDevBaseUrl() {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  factory AppEnvironment.fromDartDefines([AppEnvName? overrideEnv]) {
    const rawEnv =
        String.fromEnvironment('MK_ENV', defaultValue: 'production');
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
          'dev' || 'development' => AppEnvName.development,
          'stage' || 'staging' => AppEnvName.staging,
          _ => AppEnvName.production,
        };

    final baseUrl = customBaseUrl.isNotEmpty
        ? normalizeApiBaseUrl(customBaseUrl)
        : switch (resolvedEnv) {
            AppEnvName.production => liveApiBaseUrl,
            AppEnvName.staging => liveApiBaseUrl,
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
