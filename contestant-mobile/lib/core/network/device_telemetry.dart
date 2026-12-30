import 'dart:io' show Platform;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'api_client.dart';

class DeviceTelemetrySnapshot {
  const DeviceTelemetrySnapshot({
    required this.deviceId,
    required this.platform,
    this.brand,
    this.model,
    this.osVersion,
    this.appVersion,
  });

  final String deviceId;
  final String platform;
  final String? brand;
  final String? model;
  final String? osVersion;
  final String? appVersion;

  Map<String, String> toHeaders() {
    return <String, String>{
      'X-Device-Id': deviceId,
      'X-Device-Platform': platform,
      if (brand != null && brand!.trim().isNotEmpty)
        'X-Device-Brand': brand!.trim(),
      if (model != null && model!.trim().isNotEmpty)
        'X-Device-Model': model!.trim(),
      if (osVersion != null && osVersion!.trim().isNotEmpty)
        'X-Device-OS': osVersion!.trim(),
      if (appVersion != null && appVersion!.trim().isNotEmpty)
        'X-App-Version': appVersion!.trim(),
    };
  }
}

/// Collects and caches stable device metadata and sends lightweight
/// foreground presence pings (`POST /me/telemetry`) without blocking UI.
class DeviceTelemetryService {
  DeviceTelemetryService({
    Future<DeviceTelemetrySnapshot> Function()? loader,
  }) : _customLoader = loader;

  static const String _prefsKey = 'mk_device_install_id';
  static const Duration _pingCooldown = Duration(seconds: 60);

  final Future<DeviceTelemetrySnapshot> Function()? _customLoader;
  Future<DeviceTelemetrySnapshot>? _cachedFuture;
  DateTime? _lastPingAt;
  bool _pingInFlight = false;

  Future<DeviceTelemetrySnapshot> getSnapshot() {
    return _cachedFuture ??= (_customLoader?.call() ?? _loadFromPlatform());
  }

  Future<void> sendPresencePing(
    ApiClient client, {
    bool force = false,
  }) async {
    if (_pingInFlight) return;
    final now = DateTime.now();
    if (!force &&
        _lastPingAt != null &&
        now.difference(_lastPingAt!) < _pingCooldown) {
      return;
    }

    _pingInFlight = true;
    _lastPingAt = now;
    try {
      await client.post<void>(
        '/me/telemetry',
        data: const <String, dynamic>{},
        parser: (_) {},
      );
    } catch (_) {
      // Telemetry failures must never disrupt contestant flows.
    } finally {
      _pingInFlight = false;
    }
  }

  static Future<String> _resolveInstallId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_prefsKey);
      if (existing != null && existing.trim().isNotEmpty) {
        return existing.trim();
      }
      final created = 'dev_${const Uuid().v4()}';
      await prefs.setString(_prefsKey, created);
      return created;
    } catch (_) {
      return 'dev_${const Uuid().v4()}';
    }
  }

  static Future<DeviceTelemetrySnapshot> _loadFromPlatform() async {
    if (!kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true') {
      return const DeviceTelemetrySnapshot(
        deviceId: 'dev_flutter_test',
        platform: 'ANDROID',
      );
    }

    final deviceId = await _resolveInstallId().timeout(
      const Duration(milliseconds: 800),
      onTimeout: () => 'dev_${const Uuid().v4()}',
    );
    String platform = kIsWeb ? 'WEB' : 'ANDROID';
    String? brand;
    String? model;
    String? osVersion;
    String? appVersion;

    try {
      final pkg = await PackageInfo.fromPlatform().timeout(
        const Duration(milliseconds: 800),
      );
      final ver = pkg.version.trim();
      final build = pkg.buildNumber.trim();
      if (ver.isNotEmpty) {
        appVersion = build.isNotEmpty ? '$ver+$build' : ver;
      }
    } catch (_) {}

    if (!kIsWeb) {
      try {
        final plugin = DeviceInfoPlugin();
        if (Platform.isAndroid) {
          platform = 'ANDROID';
          final info = await plugin.androidInfo.timeout(
            const Duration(milliseconds: 800),
          );
          brand = info.manufacturer.trim().isNotEmpty
              ? info.manufacturer.trim()
              : info.brand.trim();
          model = info.model.trim();
          final release = info.version.release.trim();
          if (release.isNotEmpty) {
            osVersion = 'Android $release';
          }
        } else if (Platform.isIOS) {
          platform = 'IOS';
          final info = await plugin.iosInfo.timeout(
            const Duration(milliseconds: 800),
          );
          brand = 'Apple';
          model = info.utsname.machine.trim().isNotEmpty
              ? info.utsname.machine.trim()
              : info.model.trim();
          final sysVer = info.systemVersion.trim();
          if (sysVer.isNotEmpty) {
            osVersion = 'iOS $sysVer';
          }
        }
      } catch (_) {}
    }

    return DeviceTelemetrySnapshot(
      deviceId: deviceId,
      platform: platform,
      brand: brand,
      model: model,
      osVersion: osVersion,
      appVersion: appVersion,
    );
  }
}
