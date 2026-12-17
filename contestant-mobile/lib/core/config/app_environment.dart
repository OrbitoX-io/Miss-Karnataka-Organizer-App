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
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.sendTimeout,
  });

  final AppEnvName name;
  final String apiBaseUrl;
  final String appVersion;
  final bool enableFirebase;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;

  static const String liveApiOrigin = 'https://api.femina.maxoratech.in';
  static const String liveApiBaseUrl = '$liveApiOrigin/api/v1';

  // ── Quick Environment Option ─────────────────────────────────────────────
  // Change `defaultEnvironment` anytime to switch modes without --dart-define:
  //   • AppEnvName.production  -> liveApiBaseUrl
  //   • AppEnvName.staging     -> liveApiBaseUrl
  //   • AppEnvName.development -> localhost:3000 / 10.0.2.2:3000 (or `defaultCustomApiUrl`)
  // static const AppEnvName defaultEnvironment = AppEnvName.production;
  static const AppEnvName defaultEnvironment = AppEnvName.development;
  // Leave '' for the mode's default URL, or set e.g. `liveApiOrigin` to run dev mode against the live API.
  static const String defaultCustomApiUrl = '';
  static const bool defaultEnableFirebaseInDev = true;
  // ─────────────────────────────────────────────────────────────────────────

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
    const rawEnv = String.fromEnvironment('MK_ENV', defaultValue: '');
    const customBaseUrl =
        String.fromEnvironment('MK_API_BASE_URL', defaultValue: '');
    const appVersion =
        String.fromEnvironment('MK_APP_VERSION', defaultValue: '1.0.0');
    const rawEnableFirebase =
        String.fromEnvironment('MK_ENABLE_FIREBASE', defaultValue: '');

    final resolvedEnv = overrideEnv ??
        (rawEnv.trim().isEmpty
            ? defaultEnvironment
            : switch (rawEnv.trim().toLowerCase()) {
                'dev' || 'development' => AppEnvName.development,
                'stage' || 'staging' => AppEnvName.staging,
                _ => AppEnvName.production,
              });

    final effectiveCustomUrl = customBaseUrl.trim().isNotEmpty
        ? customBaseUrl.trim()
        : defaultCustomApiUrl.trim();

    final baseUrl = effectiveCustomUrl.isNotEmpty
        ? normalizeApiBaseUrl(effectiveCustomUrl)
        : switch (resolvedEnv) {
            AppEnvName.production => liveApiBaseUrl,
            AppEnvName.staging => liveApiBaseUrl,
            AppEnvName.development => _defaultDevBaseUrl(),
          };

    final devFirebaseEnabled = rawEnableFirebase.trim().isEmpty
        ? defaultEnableFirebaseInDev
        : rawEnableFirebase.trim().toLowerCase() != 'false';

    return AppEnvironment(
      name: resolvedEnv,
      apiBaseUrl: baseUrl,
      appVersion: appVersion,
      enableFirebase:
          resolvedEnv != AppEnvName.development || devFirebaseEnabled,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 45),
    );
  }
}

final appEnvironmentProvider = Provider<AppEnvironment>((ref) {
  return AppEnvironment.fromDartDefines();
});
