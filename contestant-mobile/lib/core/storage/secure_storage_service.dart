import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Platform secure storage wrapper for session metadata and contestant preferences.
/// Private identity documents are NEVER stored here or cached on disk.
abstract class SecureStoragePort {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class FlutterSecureStorageAdapter implements SecureStoragePort {
  FlutterSecureStorageAdapter([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

class SecureStorageService {
  SecureStorageService(this._port);

  final SecureStoragePort _port;

  static const _keyBearerToken = 'mk_bearer_token';
  static const _keyUserDisplay = 'mk_user_display';
  static const _keyUserPhone = 'mk_user_phone';
  static const _keyUserEmail = 'mk_user_email';
  static const _keyAuthProvider = 'mk_auth_provider';
  static const _keyBiometricEnabled = 'mk_biometric_enabled';
  static const _keyOnboardingSeen = 'mk_onboarding_seen';
  static const _keySelectedEventId = 'mk_selected_event_id';
  static const _keyReadNotifications = 'mk_read_notifications';
  static const _keyDeviceTokenId = 'mk_fcm_device_token_id';
  static const _keyLanguage = 'mk_language';

  Future<void> saveSession({
    required String token,
    required String provider,
    String? displayName,
    String? phoneNumber,
    String? email,
  }) async {
    await _port.write(_keyBearerToken, token);
    await _port.write(_keyAuthProvider, provider);
    if (displayName != null) await _port.write(_keyUserDisplay, displayName);
    if (phoneNumber != null) await _port.write(_keyUserPhone, phoneNumber);
    if (email != null) await _port.write(_keyUserEmail, email);
  }

  Future<String?> readBearerToken() => _port.read(_keyBearerToken);
  Future<String?> readAuthProvider() => _port.read(_keyAuthProvider);
  Future<String?> readDisplayName() => _port.read(_keyUserDisplay);
  Future<String?> readPhoneNumber() => _port.read(_keyUserPhone);
  Future<String?> readEmail() => _port.read(_keyUserEmail);

  Future<void> clearSession() async {
    await _port.delete(_keyBearerToken);
    await _port.delete(_keyAuthProvider);
    await _port.delete(_keyUserDisplay);
    await _port.delete(_keyUserPhone);
    await _port.delete(_keyUserEmail);
    await _port.delete(_keyDeviceTokenId);
  }

  Future<bool> isBiometricEnabled() async =>
      (await _port.read(_keyBiometricEnabled)) == 'true';

  Future<void> setBiometricEnabled(bool enabled) =>
      _port.write(_keyBiometricEnabled, enabled ? 'true' : 'false');

  Future<bool> isOnboardingSeen() async =>
      (await _port.read(_keyOnboardingSeen)) == 'true';

  Future<void> setOnboardingSeen() =>
      _port.write(_keyOnboardingSeen, 'true');

  Future<String?> readSelectedEventId() => _port.read(_keySelectedEventId);

  Future<void> saveSelectedEventId(String eventId) =>
      _port.write(_keySelectedEventId, eventId);

  Future<String?> readDeviceTokenId() => _port.read(_keyDeviceTokenId);

  Future<void> saveDeviceTokenId(String id) =>
      _port.write(_keyDeviceTokenId, id);

  Future<String?> readLanguage() => _port.read(_keyLanguage);

  Future<void> saveLanguage(String code) => _port.write(_keyLanguage, code);

  Future<Set<String>> readNotificationIds() async {
    final raw = await _port.read(_keyReadNotifications);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toSet();
      }
    } catch (_) {}
    return <String>{};
  }

  Future<void> saveReadNotificationIds(Set<String> ids) async {
    await _port.write(_keyReadNotifications, jsonEncode(ids.toList()));
  }
}

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService(FlutterSecureStorageAdapter());
});
