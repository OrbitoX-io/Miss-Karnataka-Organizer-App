import 'package:flutter/foundation.dart';
import '../../../application/data/models/application_models.dart';

@immutable
class MediaUploadSession {
  const MediaUploadSession({
    required this.sessionId,
    required this.slot,
    required this.state,
    required this.expectedBytes,
    this.receivedBytes,
    required this.expiresAt,
  });

  final String sessionId;
  final AssetSlotType slot;
  final String state;
  final int expectedBytes;
  final int? receivedBytes;
  final DateTime expiresAt;

  factory MediaUploadSession.fromJson(Map<String, dynamic> json) {
    return MediaUploadSession(
      sessionId: json['sessionId']?.toString() ?? '',
      slot: AssetSlotType.fromWire(json['slot']?.toString()),
      state: json['state']?.toString() ?? 'AUTHORIZED',
      expectedBytes: (json['expectedBytes'] as num?)?.toInt() ?? 0,
      receivedBytes: (json['receivedBytes'] as num?)?.toInt(),
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ??
          DateTime.now().add(const Duration(minutes: 15)),
    );
  }
}

@immutable
class MediaUploadContentReceipt {
  const MediaUploadContentReceipt({
    required this.sessionId,
    required this.state,
    required this.receivedBytes,
    required this.sha256,
  });

  final String sessionId;
  final String state;
  final int receivedBytes;
  final String sha256;

  factory MediaUploadContentReceipt.fromJson(Map<String, dynamic> json) {
    return MediaUploadContentReceipt(
      sessionId: json['sessionId']?.toString() ?? '',
      state: json['state']?.toString() ?? 'RECEIVED',
      receivedBytes: (json['receivedBytes'] as num?)?.toInt() ?? 0,
      sha256: json['sha256']?.toString() ?? '',
    );
  }
}

@immutable
class MediaCompleteResult {
  const MediaCompleteResult({
    required this.assetId,
    required this.versionId,
    required this.versionNumber,
    required this.state,
  });

  final String assetId;
  final String versionId;
  final int versionNumber;
  final String state;

  factory MediaCompleteResult.fromJson(Map<String, dynamic> json) {
    return MediaCompleteResult(
      assetId: json['assetId']?.toString() ?? '',
      versionId: json['versionId']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      state: json['state']?.toString() ?? 'PENDING_VALIDATION',
    );
  }
}

@immutable
class AssetMetadataDetail {
  const AssetMetadataDetail({
    required this.id,
    required this.applicationId,
    required this.eventId,
    required this.slot,
    required this.state,
    required this.reviewState,
    this.reviewFeedback,
    this.currentVersionId,
    this.validationState,
    this.validationFailureCode,
    this.validationFailureMessage,
    this.failureSource,
    this.updatedAt,
  });

  final String id;
  final String applicationId;
  final String eventId;
  final AssetSlotType slot;
  final String state;
  final String reviewState;
  final String? reviewFeedback;
  final String? currentVersionId;
  final String? validationState;
  final String? validationFailureCode;
  final String? validationFailureMessage;
  final String? failureSource;
  final DateTime? updatedAt;

  /// Best user-facing explanation for a rejected or failed validation state.
  String? get displayFeedback {
    final vMsg = validationFailureMessage?.trim();
    if (vMsg != null && vMsg.isNotEmpty) return vMsg;
    final rMsg = reviewFeedback?.trim();
    if (rMsg != null && rMsg.isNotEmpty) return rMsg;
    if (state == 'REJECTED' || reviewState == 'REJECTED') {
      return 'File failed server security/quality validation.';
    }
    return null;
  }

  factory AssetMetadataDetail.fromJson(Map<String, dynamic> json) {
    return AssetMetadataDetail(
      id: json['id']?.toString() ?? '',
      applicationId: json['applicationId']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      slot: AssetSlotType.fromWire(json['slot']?.toString()),
      state: json['state']?.toString() ?? 'NOT_UPLOADED',
      reviewState: json['reviewState']?.toString() ?? 'NOT_UPLOADED',
      reviewFeedback: json['reviewFeedback']?.toString(),
      currentVersionId: json['currentVersionId']?.toString(),
      validationState: json['validationState']?.toString(),
      validationFailureCode: json['validationFailureCode']?.toString(),
      validationFailureMessage: json['validationFailureMessage']?.toString(),
      failureSource: json['failureSource']?.toString(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

@immutable
class AssetVersionSummary {
  const AssetVersionSummary({
    required this.id,
    required this.versionNumber,
    required this.detectedMimeType,
    required this.sizeBytes,
    required this.validationState,
    this.validationFailureCode,
    this.validationFailureMessage,
    this.failureSource,
    this.uploadedAt,
    this.validatedAt,
  });

  final String id;
  final int versionNumber;
  final String detectedMimeType;
  final int sizeBytes;
  final String validationState;
  final String? validationFailureCode;
  final String? validationFailureMessage;
  final String? failureSource;
  final DateTime? uploadedAt;
  final DateTime? validatedAt;

  factory AssetVersionSummary.fromJson(Map<String, dynamic> json) {
    return AssetVersionSummary(
      id: json['id']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      detectedMimeType:
          json['detectedMimeType']?.toString() ?? 'application/octet-stream',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      validationState: json['validationState']?.toString() ?? 'QUARANTINED',
      validationFailureCode: json['validationFailureCode']?.toString(),
      validationFailureMessage: json['validationFailureMessage']?.toString(),
      failureSource: json['failureSource']?.toString(),
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'].toString())
          : null,
      validatedAt: json['validatedAt'] != null
          ? DateTime.tryParse(json['validatedAt'].toString())
          : null,
    );
  }
}
