import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../models/account_models.dart';

abstract class AccountRepository {
  Future<ContestantAccount> getMe();
  Future<ContestantAccount> updateMe({
    String? displayName,
    String? email,
    String? consentType,
    String? policyVersion,
    bool? consentGranted,
  });
  Future<ServerNotificationsPage> listNotifications({
    String? cursor,
    int limit = 25,
  });
  Future<void> markNotificationRead(String notificationId);
  Future<void> markAllNotificationsRead();
  Future<String> registerDeviceToken({
    required String platform,
    required String fcmToken,
  });
  Future<void> deleteDeviceToken(String tokenId);
  Future<PrivacyRequestRecord> createPrivacyRequest({
    required String requestType,
    String? reason,
  });
  Future<List<PrivacyRequestRecord>> listPrivacyRequests();
}

class ApiAccountRepository implements AccountRepository {
  ApiAccountRepository(this._client);

  final ApiClient _client;

  @override
  Future<ContestantAccount> getMe() {
    return _client.get(
      '/me',
      parser: (json) =>
          ContestantAccount.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ContestantAccount> updateMe({
    String? displayName,
    String? email,
    String? consentType,
    String? policyVersion,
    bool? consentGranted,
  }) {
    return _client.patch(
      '/me',
      data: {
        if (displayName != null) 'displayName': displayName,
        if (email != null) 'email': email,
        if (consentType != null) 'consentType': consentType,
        if (policyVersion != null) 'policyVersion': policyVersion,
        if (consentGranted != null) 'consentGranted': consentGranted,
      },
      parser: (json) =>
          ContestantAccount.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ServerNotificationsPage> listNotifications({
    String? cursor,
    int limit = 25,
  }) {
    return _client.get(
      '/me/notifications',
      queryParameters: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
      parser: (json) =>
          ServerNotificationsPage.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<void> markNotificationRead(String notificationId) {
    return _client.patch(
      '/me/notifications/$notificationId/read',
      parser: (_) {},
    );
  }

  @override
  Future<void> markAllNotificationsRead() {
    return _client.post(
      '/me/notifications/read-all',
      parser: (_) {},
    );
  }

  @override
  Future<String> registerDeviceToken({
    required String platform,
    required String fcmToken,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      '/me/device-tokens',
      data: {'platform': platform, 'fcmToken': fcmToken},
      parser: (json) => json as Map<String, dynamic>,
    );
    return res['id']?.toString() ?? '';
  }

  @override
  Future<void> deleteDeviceToken(String tokenId) {
    return _client.delete('/me/device-tokens/$tokenId');
  }

  @override
  Future<PrivacyRequestRecord> createPrivacyRequest({
    required String requestType,
    String? reason,
  }) {
    return _client.post(
      '/me/privacy-requests',
      data: {
        'requestType': requestType,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      parser: (json) =>
          PrivacyRequestRecord.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<List<PrivacyRequestRecord>> listPrivacyRequests() {
    return _client.get(
      '/me/privacy-requests',
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(PrivacyRequestRecord.fromJson)
          .toList(),
    );
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return ApiAccountRepository(ref.watch(apiClientProvider));
});
