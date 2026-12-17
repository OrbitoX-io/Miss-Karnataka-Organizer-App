import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../application/data/models/application_models.dart';
import '../models/media_models.dart';

/// Enforces the 10 MB server cap (`UPLOAD_MAX_BYTES = 10485760`) and slot MIME constraints.
class MediaValidationRules {
  const MediaValidationRules._();

  static const int maxUploadBytes = 10 * 1024 * 1024;
  static const Set<String> portfolioMimes = {'image/jpeg', 'image/png'};
  static const Set<String> identityMimes = {
    'image/jpeg',
    'image/png',
    'application/pdf',
  };

  /// Detects PDF, PNG, or JPEG from magic bytes first, falling back to file extension.
  /// Returns null when the file is not a supported format.
  static String? detectSupportedMimeType(
    Uint8List bytes, {
    String? fileName,
  }) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46) {
      return 'application/pdf';
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }

    final lower = (fileName ?? '').trim().toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return null;
  }

  static String? validateBeforeUpload({
    required AssetSlotType slot,
    required int byteLength,
    required String mimeType,
  }) {
    if (byteLength <= 0) return 'Selected file is empty.';
    if (byteLength > maxUploadBytes) {
      return 'File exceeds the 10 MB server upload limit.';
    }
    final allowed =
        slot == AssetSlotType.identityDocument ? identityMimes : portfolioMimes;
    if (!allowed.contains(mimeType)) {
      return slot == AssetSlotType.identityDocument
          ? 'Identity document must be JPEG, PNG, or PDF.'
          : 'Portfolio photos must be JPEG or PNG.';
    }
    return null;
  }
}

abstract class MediaRepository {
  Future<MediaUploadSession> createUploadSession({
    required String eventId,
    required String applicationId,
    required AssetSlotType slot,
    required int expectedBytes,
    required String declaredMimeType,
  });

  Future<MediaUploadSession> createReplacementSession({
    required String assetId,
    required int expectedBytes,
    required String declaredMimeType,
  });

  Future<MediaUploadContentReceipt> uploadBinaryContent({
    required String sessionId,
    required Uint8List bytes,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  });

  Future<MediaCompleteResult> completeUploadSession(String sessionId);

  Future<AssetMetadataDetail> getAssetMetadata(String assetId);

  Future<List<AssetVersionSummary>> listAssetVersions(String assetId);

  /// Issues a single-use Redis-tracked HMAC ticket and streams decrypted bytes
  /// strictly in-memory (never persisted for identity documents).
  Future<Uint8List> fetchPrivatePreviewBytes(
    String assetId, {
    String variant = 'preview',
    String purpose = 'CONTESTANT_SELF_PREVIEW',
  });
}

class ApiMediaRepository implements MediaRepository {
  ApiMediaRepository(this._client);

  final ApiClient _client;

  @override
  Future<MediaUploadSession> createUploadSession({
    required String eventId,
    required String applicationId,
    required AssetSlotType slot,
    required int expectedBytes,
    required String declaredMimeType,
  }) {
    return _client.post(
      '/events/$eventId/applications/$applicationId/media-upload-sessions',
      idempotent: true,
      data: {
        'slot': slot.wireValue,
        'expectedBytes': expectedBytes,
        'declaredMimeType': declaredMimeType,
      },
      parser: (json) =>
          MediaUploadSession.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<MediaUploadSession> createReplacementSession({
    required String assetId,
    required int expectedBytes,
    required String declaredMimeType,
  }) {
    return _client.post(
      '/assets/$assetId/replacement-sessions',
      idempotent: true,
      data: {
        'expectedBytes': expectedBytes,
        'declaredMimeType': declaredMimeType,
      },
      parser: (json) =>
          MediaUploadSession.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<MediaUploadContentReceipt> uploadBinaryContent({
    required String sessionId,
    required Uint8List bytes,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) {
    return _client.putBinary(
      '/media-upload-sessions/$sessionId/content',
      bytes: bytes,
      onSendProgress: onProgress,
      cancelToken: cancelToken,
      parser: (json) =>
          MediaUploadContentReceipt.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<MediaCompleteResult> completeUploadSession(String sessionId) {
    return _client.post(
      '/media-upload-sessions/$sessionId/complete',
      parser: (json) =>
          MediaCompleteResult.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<AssetMetadataDetail> getAssetMetadata(String assetId) {
    return _client.get(
      '/assets/$assetId',
      parser: (json) =>
          AssetMetadataDetail.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<List<AssetVersionSummary>> listAssetVersions(String assetId) {
    return _client.get(
      '/assets/$assetId/versions',
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(AssetVersionSummary.fromJson)
          .toList(),
    );
  }

  @override
  Future<Uint8List> fetchPrivatePreviewBytes(
    String assetId, {
    String variant = 'preview',
    String purpose = 'CONTESTANT_SELF_PREVIEW',
  }) async {
    final ticketData = await _client.post<Map<String, dynamic>>(
      '/assets/$assetId/preview-ticket',
      data: {'variant': variant, 'purpose': purpose},
      parser: (json) => json as Map<String, dynamic>,
    );
    final ticket = ticketData['ticket']?.toString() ?? '';
    return _client.getBytes(
      '/assets/$assetId/content',
      requiresAuth: false,
      queryParameters: {
        'variant': variant,
        'ticket': ticket,
        'purpose': purpose,
      },
    );
  }
}

final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  return ApiMediaRepository(ref.watch(apiClientProvider));
});
