import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Runtime Firebase configuration sourced from `--dart-define` flags (never hardcoded secrets)
/// or native platform config (`GoogleService-Info.plist` / `google-services.json`).
@immutable
class FirebaseRuntimeConfig {
  const FirebaseRuntimeConfig({
    this.apiKey = '',
    this.appId = '',
    this.messagingSenderId = '',
    this.projectId = '',
    this.authDomain = '',
    this.storageBucket = '',
    this.iosBundleId = 'in.misskarnataka.missKarnatakaContestant',
    this.authEmulatorHost = '',
    this.authEmulatorPort = 9099,
  });

  final String apiKey;
  final String appId;
  final String messagingSenderId;
  final String projectId;
  final String authDomain;
  final String storageBucket;
  final String iosBundleId;
  final String authEmulatorHost;
  final int authEmulatorPort;

  bool get hasDartDefineOptions =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  bool get useAuthEmulator => authEmulatorHost.isNotEmpty;

  FirebaseOptions? toFirebaseOptions() {
    if (!hasDartDefineOptions) return null;
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain:
          authDomain.isNotEmpty ? authDomain : '$projectId.firebaseapp.com',
      storageBucket: storageBucket.isNotEmpty ? storageBucket : null,
      iosBundleId: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
          ? iosBundleId
          : null,
    );
  }

  factory FirebaseRuntimeConfig.fromDartDefines() {
    return const FirebaseRuntimeConfig(
      apiKey: String.fromEnvironment('MK_FIREBASE_API_KEY'),
      appId: String.fromEnvironment('MK_FIREBASE_APP_ID'),
      messagingSenderId:
          String.fromEnvironment('MK_FIREBASE_MESSAGING_SENDER_ID'),
      projectId: String.fromEnvironment('MK_FIREBASE_PROJECT_ID'),
      authDomain: String.fromEnvironment('MK_FIREBASE_AUTH_DOMAIN'),
      storageBucket: String.fromEnvironment('MK_FIREBASE_STORAGE_BUCKET'),
      authEmulatorHost:
          String.fromEnvironment('MK_FIREBASE_AUTH_EMULATOR_HOST'),
      authEmulatorPort: int.fromEnvironment(
        'MK_FIREBASE_AUTH_EMULATOR_PORT',
        defaultValue: 9099,
      ),
    );
  }
}
