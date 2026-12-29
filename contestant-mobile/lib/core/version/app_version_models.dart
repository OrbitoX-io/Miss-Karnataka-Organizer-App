/// Data models and version-comparison helpers for Firestore-managed app updates.
class AppVersionConfig {
  const AppVersionConfig({
    this.enabled = true,
    this.latestVersion = '',
    this.latestBuildNumber = 0,
    this.minVersion = '',
    this.minBuildNumber = 0,
    this.forceUpdate = false,
    this.title,
    this.message,
    this.androidStoreUrl = defaultAndroidStoreUrl,
    this.iosStoreUrl = '',
  });

  static const String defaultAndroidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.htcl.feminamissindiakarnataka';
  static const String defaultOptionalTitle = 'Update Available';
  static const String defaultForceTitle = 'Update Required';
  static const String defaultOptionalMessage =
      'A newer version of Miss Karnataka is available with improvements and fixes.';
  static const String defaultForceMessage =
      'Please update to the latest version of Miss Karnataka to continue using the app.';

  final bool enabled;
  final String latestVersion;
  final int latestBuildNumber;
  final String minVersion;
  final int minBuildNumber;
  final bool forceUpdate;
  final String? title;
  final String? message;
  final String androidStoreUrl;
  final String iosStoreUrl;

  factory AppVersionConfig.fromMap(
    Map<String, dynamic> data, {
    bool isIos = false,
  }) {
    final platformKey = isIos ? 'ios' : 'android';
    final platformOverride = data[platformKey];
    final effective = <String, dynamic>{
      ...data,
      if (platformOverride is Map)
        ...platformOverride.map(
          (key, value) => MapEntry(key.toString(), value),
        ),
    };

    return AppVersionConfig(
      enabled: _readBool(effective['enabled'], fallback: true),
      latestVersion: _readString(effective['latest_version']),
      latestBuildNumber: _readInt(effective['latest_build_number']),
      minVersion: _readString(effective['min_version']),
      minBuildNumber: _readInt(effective['min_build_number']),
      forceUpdate: _readBool(effective['force_update'], fallback: false),
      title: _readOptionalString(effective['title']),
      message: _readOptionalString(effective['message']),
      androidStoreUrl: _readString(
        effective['android_store_url'],
        fallback: defaultAndroidStoreUrl,
      ),
      iosStoreUrl: _readString(effective['ios_store_url']),
    );
  }

  static bool _readBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return fallback;
  }

  static int _readInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static String _readString(dynamic value, {String fallback = ''}) {
    if (value is String) return value.trim();
    return fallback;
  }

  static String? _readOptionalString(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.currentBuildNumber,
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.minVersion,
    required this.minBuildNumber,
    required this.updateAvailable,
    required this.isForceUpdate,
    required this.title,
    required this.message,
    required this.storeUrl,
  });

  final String currentVersion;
  final int currentBuildNumber;
  final String latestVersion;
  final int latestBuildNumber;
  final String minVersion;
  final int minBuildNumber;
  final bool updateAvailable;
  final bool isForceUpdate;
  final String title;
  final String message;
  final String storeUrl;

  String get currentLabel => currentBuildNumber > 0
      ? '$currentVersion+$currentBuildNumber'
      : currentVersion;

  String get targetLabel {
    final ver = latestVersion.isNotEmpty ? latestVersion : minVersion;
    final build =
        latestVersion.isNotEmpty ? latestBuildNumber : minBuildNumber;
    if (ver.isEmpty) return build > 0 ? '+$build' : '';
    return build > 0 ? '$ver+$build' : ver;
  }

  String get versionKey => '$latestVersion+$latestBuildNumber|$minVersion+$minBuildNumber|$isForceUpdate';
}

/// Compares two semantic version strings (e.g. "1.0.2" vs "1.1.0").
/// Returns negative if [a] < [b], zero if equal, positive if [a] > [b].
int compareVersionStrings(String a, String b) {
  final partsA = _parseVersionParts(a);
  final partsB = _parseVersionParts(b);
  final length = partsA.length > partsB.length ? partsA.length : partsB.length;

  for (var i = 0; i < length; i++) {
    final va = i < partsA.length ? partsA[i] : 0;
    final vb = i < partsB.length ? partsB[i] : 0;
    if (va != vb) return va.compareTo(vb);
  }
  return 0;
}

List<int> _parseVersionParts(String version) {
  final cleaned = version.trim().split('+').first.split('-').first;
  if (cleaned.isEmpty) return const [0];
  return cleaned
      .split('.')
      .map((segment) => int.tryParse(segment.trim()) ?? 0)
      .toList();
}

/// Compares installed `(currentVersion, currentBuild)` against a target.
/// Returns negative if current < target, zero if equal or target unset,
/// positive if current > target.
int compareAppVersions({
  required String currentVersion,
  required int currentBuild,
  required String targetVersion,
  int targetBuild = 0,
}) {
  final trimmedTarget = targetVersion.trim();
  if (trimmedTarget.isEmpty && targetBuild <= 0) return 0;

  if (trimmedTarget.isNotEmpty) {
    final semverCmp = compareVersionStrings(currentVersion, trimmedTarget);
    if (semverCmp != 0) return semverCmp;
  }

  if (targetBuild > 0) {
    return currentBuild.compareTo(targetBuild);
  }
  return 0;
}

AppUpdateInfo evaluateAppUpdate({
  required AppVersionConfig config,
  required String currentVersion,
  required int currentBuild,
  required bool isIos,
}) {
  final storeUrl = isIos ? config.iosStoreUrl : config.androidStoreUrl;
  if (!config.enabled) {
    return AppUpdateInfo(
      currentVersion: currentVersion,
      currentBuildNumber: currentBuild,
      latestVersion: config.latestVersion,
      latestBuildNumber: config.latestBuildNumber,
      minVersion: config.minVersion,
      minBuildNumber: config.minBuildNumber,
      updateAvailable: false,
      isForceUpdate: false,
      title: config.title ?? AppVersionConfig.defaultOptionalTitle,
      message: config.message ?? AppVersionConfig.defaultOptionalMessage,
      storeUrl: storeUrl,
    );
  }

  final belowMin = compareAppVersions(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        targetVersion: config.minVersion,
        targetBuild: config.minBuildNumber,
      ) <
      0;

  final belowLatest = compareAppVersions(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        targetVersion: config.latestVersion,
        targetBuild: config.latestBuildNumber,
      ) <
      0;

  final isForceUpdate = belowMin || (belowLatest && config.forceUpdate);
  final updateAvailable = isForceUpdate || belowLatest;

  final title = config.title ??
      (isForceUpdate
          ? AppVersionConfig.defaultForceTitle
          : AppVersionConfig.defaultOptionalTitle);
  final message = config.message ??
      (isForceUpdate
          ? AppVersionConfig.defaultForceMessage
          : AppVersionConfig.defaultOptionalMessage);

  return AppUpdateInfo(
    currentVersion: currentVersion,
    currentBuildNumber: currentBuild,
    latestVersion: config.latestVersion,
    latestBuildNumber: config.latestBuildNumber,
    minVersion: config.minVersion,
    minBuildNumber: config.minBuildNumber,
    updateAvailable: updateAvailable,
    isForceUpdate: isForceUpdate,
    title: title,
    message: message,
    storeUrl: storeUrl,
  );
}
