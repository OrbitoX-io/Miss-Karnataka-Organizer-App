import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/version/app_update_dialog.dart';
import 'package:miss_karnataka_contestant/core/version/app_version_models.dart';
import 'package:miss_karnataka_contestant/core/version/app_version_service.dart';

class _FakeRemoteSource implements AppVersionRemoteSource {
  _FakeRemoteSource(this.config);
  final AppVersionConfig? config;

  @override
  Future<AppVersionConfig?> fetchConfig({required bool isIos}) async => config;
}

void main() {
  group('compareVersionStrings', () {
    test('compares semver segments correctly', () {
      expect(compareVersionStrings('1.0.1', '1.0.2'), lessThan(0));
      expect(compareVersionStrings('1.0.10', '1.0.2'), greaterThan(0));
      expect(compareVersionStrings('1.1', '1.1.0'), equals(0));
      expect(compareVersionStrings('2.0.0', '1.9.9'), greaterThan(0));
      expect(compareVersionStrings('1.0.1+5', '1.0.1'), equals(0));
    });
  });

  group('evaluateAppUpdate', () {
    test('returns no update when disabled', () {
      final info = evaluateAppUpdate(
        config: const AppVersionConfig(
          enabled: false,
          latestVersion: '9.9.9',
          minVersion: '9.9.9',
          forceUpdate: true,
        ),
        currentVersion: '1.0.1',
        currentBuild: 5,
        isIos: false,
      );
      expect(info.updateAvailable, isFalse);
      expect(info.isForceUpdate, isFalse);
    });

    test('detects optional update via semver or build number', () {
      final bySemver = evaluateAppUpdate(
        config: const AppVersionConfig(
          latestVersion: '1.1.0',
          minVersion: '1.0.0',
        ),
        currentVersion: '1.0.1',
        currentBuild: 5,
        isIos: false,
      );
      expect(bySemver.updateAvailable, isTrue);
      expect(bySemver.isForceUpdate, isFalse);
      expect(bySemver.title, AppVersionConfig.defaultOptionalTitle);

      final byBuild = evaluateAppUpdate(
        config: const AppVersionConfig(
          latestVersion: '1.0.1',
          latestBuildNumber: 6,
          minVersion: '1.0.0',
        ),
        currentVersion: '1.0.1',
        currentBuild: 5,
        isIos: false,
      );
      expect(byBuild.updateAvailable, isTrue);
      expect(byBuild.isForceUpdate, isFalse);
    });

    test('detects force update when below min or force_update flag is set', () {
      final belowMin = evaluateAppUpdate(
        config: const AppVersionConfig(
          latestVersion: '1.2.0',
          minVersion: '1.1.0',
        ),
        currentVersion: '1.0.1',
        currentBuild: 5,
        isIos: false,
      );
      expect(belowMin.updateAvailable, isTrue);
      expect(belowMin.isForceUpdate, isTrue);
      expect(belowMin.title, AppVersionConfig.defaultForceTitle);

      final flagForced = evaluateAppUpdate(
        config: const AppVersionConfig(
          latestVersion: '1.0.2',
          minVersion: '1.0.0',
          forceUpdate: true,
        ),
        currentVersion: '1.0.1',
        currentBuild: 5,
        isIos: false,
      );
      expect(flagForced.updateAvailable, isTrue);
      expect(flagForced.isForceUpdate, isTrue);
    });

    test('no update when installed version matches or exceeds latest', () {
      final info = evaluateAppUpdate(
        config: const AppVersionConfig(
          latestVersion: '1.0.1',
          latestBuildNumber: 5,
          minVersion: '1.0.0',
          forceUpdate: true,
        ),
        currentVersion: '1.0.1',
        currentBuild: 5,
        isIos: false,
      );
      expect(info.updateAvailable, isFalse);
      expect(info.isForceUpdate, isFalse);
    });

    test('supports platform override maps from Firestore', () {
      final iosConfig = AppVersionConfig.fromMap({
        'latest_version': '1.0.2',
        'android_store_url': 'https://play.google.com/store/apps/details?id=x',
        'ios': {
          'latest_version': '1.0.5',
          'ios_store_url': 'https://apps.apple.com/app/id123456789',
        },
      }, isIos: true);

      expect(iosConfig.latestVersion, '1.0.5');
      expect(iosConfig.iosStoreUrl, 'https://apps.apple.com/app/id123456789');
    });
  });

  group('AppVersionService', () {
    test('returns evaluated update info from remote source', () async {
      final service = AppVersionService(
        remoteSource: _FakeRemoteSource(
          const AppVersionConfig(
            latestVersion: '1.0.2',
            latestBuildNumber: 6,
            title: 'New Release',
            message: 'Performance upgrades.',
          ),
        ),
        versionReader: () async => (version: '1.0.1', buildNumber: 5),
      );

      final result = await service.checkForUpdate(isIosOverride: false);
      expect(result, isNotNull);
      expect(result!.updateAvailable, isTrue);
      expect(result.isForceUpdate, isFalse);
      expect(result.title, 'New Release');
      expect(result.message, 'Performance upgrades.');
      expect(result.targetLabel, '1.0.2+6');
    });

    test('returns null when remote source has no config', () async {
      final service = AppVersionService(
        remoteSource: _FakeRemoteSource(null),
        versionReader: () async => (version: '1.0.1', buildNumber: 5),
      );
      expect(await service.checkForUpdate(isIosOverride: false), isNull);
    });
  });

  group('AppUpdateDialog', () {
    testWidgets('optional update shows Later and Update Now buttons',
        (tester) async {
      var laterTapped = false;
      var updateTapped = false;

      const info = AppUpdateInfo(
        currentVersion: '1.0.1',
        currentBuildNumber: 5,
        latestVersion: '1.0.2',
        latestBuildNumber: 6,
        minVersion: '1.0.0',
        minBuildNumber: 1,
        updateAvailable: true,
        isForceUpdate: false,
        title: 'Update Available',
        message: 'A new version is ready.',
        storeUrl: AppVersionConfig.defaultAndroidStoreUrl,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppUpdateDialog(
                info: info,
                onLater: () => laterTapped = true,
                onUpdate: () => updateTapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Update Available'), findsOneWidget);
      expect(find.text('v1.0.1+5  →  v1.0.2+6'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);

      await tester.tap(find.text('Later'));
      await tester.tap(find.text('Update Now'));
      expect(laterTapped, isTrue);
      expect(updateTapped, isTrue);
    });

    testWidgets('force update hides Later button', (tester) async {
      const info = AppUpdateInfo(
        currentVersion: '1.0.1',
        currentBuildNumber: 5,
        latestVersion: '1.2.0',
        latestBuildNumber: 9,
        minVersion: '1.1.0',
        minBuildNumber: 7,
        updateAvailable: true,
        isForceUpdate: true,
        title: 'Update Required',
        message: 'Please update to continue.',
        storeUrl: AppVersionConfig.defaultAndroidStoreUrl,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: AppUpdateDialog(info: info)),
          ),
        ),
      );

      expect(find.text('Update Required'), findsOneWidget);
      expect(find.text('Later'), findsNothing);
      expect(find.text('Update Now'), findsOneWidget);
    });
  });
}
