import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'app_version_models.dart';

typedef AppVersionReader = Future<({String version, int buildNumber})>
    Function();

/// Remote source for fetching app version policy from Firestore (`app_config/version`).
abstract class AppVersionRemoteSource {
  Future<AppVersionConfig?> fetchConfig({required bool isIos});
}

class FirestoreAppVersionSource implements AppVersionRemoteSource {
  const FirestoreAppVersionSource({
    this.collection = 'app_config',
    this.document = 'version',
    this.timeout = const Duration(seconds: 6),
  });

  final String collection;
  final String document;
  final Duration timeout;

  @override
  Future<AppVersionConfig?> fetchConfig({required bool isIos}) async {
    if (kIsWeb || Firebase.apps.isEmpty) {
      return null;
    }
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection(collection)
          .doc(document)
          .get(const GetOptions(source: Source.server))
          .timeout(timeout);
      if (!snapshot.exists) return null;
      final data = snapshot.data();
      if (data == null || data.isEmpty) return null;
      return AppVersionConfig.fromMap(data, isIos: isIos);
    } catch (err) {
      if (kDebugMode) {
        debugPrint('[AppVersionService] Firestore version check skipped: $err');
      }
      return null;
    }
  }
}

class AppVersionService {
  AppVersionService({
    AppVersionRemoteSource? remoteSource,
    AppVersionReader? versionReader,
  })  : _remoteSource = remoteSource ?? const FirestoreAppVersionSource(),
        _versionReader = versionReader ?? _defaultVersionReader;

  final AppVersionRemoteSource _remoteSource;
  final AppVersionReader _versionReader;

  static Future<({String version, int buildNumber})>
      _defaultVersionReader() async {
    final info = await PackageInfo.fromPlatform();
    return (
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }

  Future<AppUpdateInfo?> checkForUpdate({bool? isIosOverride}) async {
    final isIos =
        isIosOverride ?? defaultTargetPlatform == TargetPlatform.iOS;
    try {
      final config = await _remoteSource.fetchConfig(isIos: isIos);
      if (config == null) return null;
      final current = await _versionReader();
      return evaluateAppUpdate(
        config: config,
        currentVersion: current.version,
        currentBuild: current.buildNumber,
        isIos: isIos,
      );
    } catch (err) {
      if (kDebugMode) {
        debugPrint('[AppVersionService] Update evaluation skipped: $err');
      }
      return null;
    }
  }
}

final appVersionServiceProvider = Provider<AppVersionService>(
  (ref) => AppVersionService(),
);
