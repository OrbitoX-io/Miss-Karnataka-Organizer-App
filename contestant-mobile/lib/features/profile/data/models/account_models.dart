import 'package:flutter/foundation.dart';

@immutable
class UserConsentRecord {
  const UserConsentRecord({
    required this.consentType,
    required this.policyVersion,
    required this.granted,
    required this.recordedAt,
  });

  final String
      consentType; // TERMS_AND_PRIVACY | MARKETING_OPT_IN | PUBLICITY_RELEASE
  final String policyVersion;
  final bool granted;
  final DateTime recordedAt;

  factory UserConsentRecord.fromJson(Map<String, dynamic> json) {
    return UserConsentRecord(
      consentType: json['consentType']?.toString() ?? '',
      policyVersion: json['policyVersion']?.toString() ?? 'v1',
      granted: json['granted'] == true,
      recordedAt: DateTime.tryParse(json['recordedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class ContestantAccount {
  const ContestantAccount({
    required this.id,
    required this.externalAuthProvider,
    this.displayName,
    this.phoneNumber,
    required this.phoneVerified,
    this.email,
    required this.emailVerified,
    required this.accountState,
    required this.consents,
  });

  final String id;
  final String externalAuthProvider;
  final String? displayName;
  final String? phoneNumber;
  final bool phoneVerified;
  final String? email;
  final bool emailVerified;
  final String accountState;
  final List<UserConsentRecord> consents;

  bool latestConsentGranted(String type) {
    for (final c in consents) {
      if (c.consentType == type) return c.granted;
    }
    return false;
  }

  factory ContestantAccount.fromJson(Map<String, dynamic> json) {
    return ContestantAccount(
      id: json['id']?.toString() ?? '',
      externalAuthProvider:
          json['externalAuthProvider']?.toString() ?? 'FIREBASE',
      displayName: json['displayName']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      phoneVerified: json['phoneVerified'] == true,
      email: json['email']?.toString(),
      emailVerified: json['emailVerified'] == true,
      accountState: json['accountState']?.toString() ?? 'ACTIVE',
      consents: (json['consents'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(UserConsentRecord.fromJson)
          .toList(),
    );
  }
}

@immutable
class PrivacyRequestRecord {
  const PrivacyRequestRecord({
    required this.id,
    required this.requestType,
    required this.state,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String requestType; // ACCESS | CORRECTION | DELETION
  final String state;
  final DateTime createdAt;
  final DateTime? updatedAt;

  factory PrivacyRequestRecord.fromJson(Map<String, dynamic> json) {
    return PrivacyRequestRecord(
      id: json['id']?.toString() ?? '',
      requestType: json['requestType']?.toString() ?? 'ACCESS',
      state: json['state']?.toString() ?? 'SUBMITTED',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

@immutable
class ServerUserNotification {
  const ServerUserNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.channel,
    required this.createdAt,
    this.eventId,
    this.campaignId,
    this.imageUrl,
    this.deepLinkPath,
    this.readAt,
  });

  final String id;
  final String? eventId;
  final String? campaignId;
  final String category;
  final String title;
  final String body;
  final String? imageUrl;
  final String? deepLinkPath;
  final String channel;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isRead => readAt != null;

  factory ServerUserNotification.fromJson(Map<String, dynamic> json) {
    return ServerUserNotification(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString(),
      campaignId: json['campaignId']?.toString(),
      category: json['category']?.toString() ?? 'ANNOUNCEMENT',
      title: json['title']?.toString() ?? 'Miss Karnataka Update',
      body: json['body']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      deepLinkPath: json['deepLinkPath']?.toString(),
      channel: json['channel']?.toString() ?? 'FCM',
      readAt: json['readAt'] != null
          ? DateTime.tryParse(json['readAt'].toString())
          : null,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class ServerNotificationsPage {
  const ServerNotificationsPage({
    required this.items,
    required this.unreadCount,
    this.nextCursor,
  });

  final List<ServerUserNotification> items;
  final int unreadCount;
  final String? nextCursor;

  factory ServerNotificationsPage.fromJson(Map<String, dynamic> json) {
    return ServerNotificationsPage(
      items: (json['items'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ServerUserNotification.fromJson)
          .toList(),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      nextCursor: json['nextCursor']?.toString(),
    );
  }
}
