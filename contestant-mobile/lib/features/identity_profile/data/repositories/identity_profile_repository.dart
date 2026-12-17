import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../models/identity_profile_models.dart';

@immutable
class IdentityProfileUploadSession {
  const IdentityProfileUploadSession({
    required this.sessionId,
    required this.side,
    required this.expectedBytes,
  });

  final String sessionId;
  final String side;
  final int expectedBytes;

  factory IdentityProfileUploadSession.fromJson(Map<String, dynamic> json) {
    return IdentityProfileUploadSession(
      sessionId: json['sessionId']?.toString() ?? '',
      side: json['side']?.toString() ?? 'FRONT',
      expectedBytes: (json['expectedBytes'] as num?)?.toInt() ?? 0,
    );
  }
}

abstract class IdentityProfileRepository {
  Future<GovernmentIdProfile> getIdentityProfile();

  Future<IdentityProfileUploadSession> createUploadSession({
    required String side,
    required int expectedBytes,
    required String declaredMimeType,
  });

  Future<void> uploadBinaryContent({
    required String sessionId,
    required Uint8List bytes,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  });

  Future<GovernmentIdProfile> saveIdentityVersion({
    required String documentType,
    required String idNumber,
    required String frontUploadSessionId,
    String? backUploadSessionId,
    required bool consentGranted,
    required String policyVersion,
    String? expectedCurrentVersionId,
  });

  /// Requests a short-lived single-use Redis-backed preview ticket and streams
  /// decrypted bytes directly into volatile memory (never cached on disk).
  Future<Uint8List> fetchPrivatePreviewBytes({
    String? versionId,
    String side = 'FRONT',
  });
}

class ApiIdentityProfileRepository implements IdentityProfileRepository {
  ApiIdentityProfileRepository(this._client);

  final ApiClient _client;

  @override
  Future<GovernmentIdProfile> getIdentityProfile() {
    return _client.get(
      '/me/identity-profile',
      parser: (json) =>
          GovernmentIdProfile.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<IdentityProfileUploadSession> createUploadSession({
    required String side,
    required int expectedBytes,
    required String declaredMimeType,
  }) {
    return _client.post(
      '/me/identity-profile/upload-sessions',
      idempotent: true,
      data: {
        'side': side,
        'expectedBytes': expectedBytes,
        'declaredMimeType': declaredMimeType,
      },
      parser: (json) =>
          IdentityProfileUploadSession.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<void> uploadBinaryContent({
    required String sessionId,
    required Uint8List bytes,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    await _client.putBinary<Map<String, dynamic>>(
      '/media-upload-sessions/$sessionId/content',
      bytes: bytes,
      onSendProgress: onProgress,
      cancelToken: cancelToken,
      parser: (json) => (json as Map<String, dynamic>?) ?? const {},
    );
  }

  @override
  Future<GovernmentIdProfile> saveIdentityVersion({
    required String documentType,
    required String idNumber,
    required String frontUploadSessionId,
    String? backUploadSessionId,
    required bool consentGranted,
    required String policyVersion,
    String? expectedCurrentVersionId,
  }) {
    return _client.post(
      '/me/identity-profile/versions',
      idempotent: true,
      data: {
        'documentType': documentType,
        'idNumber': idNumber,
        'frontUploadSessionId': frontUploadSessionId,
        if (backUploadSessionId != null)
          'backUploadSessionId': backUploadSessionId,
        'consentGranted': consentGranted,
        'policyVersion': policyVersion,
        if (expectedCurrentVersionId != null)
          'expectedCurrentVersionId': expectedCurrentVersionId,
      },
      parser: (json) =>
          GovernmentIdProfile.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<Uint8List> fetchPrivatePreviewBytes({
    String? versionId,
    String side = 'FRONT',
  }) async {
    final ticketData = await _client.post<Map<String, dynamic>>(
      '/me/identity-profile/preview-ticket',
      data: {
        if (versionId != null) 'versionId': versionId,
        'side': side,
      },
      parser: (json) => json as Map<String, dynamic>,
    );
    final ticket = ticketData['ticket']?.toString() ?? '';
    return _client.getBytes(
      '/me/identity-profile/document-content',
      requiresAuth: false,
      queryParameters: {
        'ticket': ticket,
        if (versionId != null) 'versionId': versionId,
        'side': side,
      },
    );
  }
}

final identityProfileRepositoryProvider =
    Provider<IdentityProfileRepository>((ref) {
  return ApiIdentityProfileRepository(ref.watch(apiClientProvider));
});
