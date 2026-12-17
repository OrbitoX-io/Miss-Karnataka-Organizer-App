import 'package:flutter/foundation.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';

@immutable
class IdentityDocumentTypeSpec {
  const IdentityDocumentTypeSpec({
    required this.code,
    required this.label,
    required this.helperText,
    required this.supportsBackSide,
    required this.backSideRecommended,
  });

  final String code;
  final String label;
  final String helperText;
  final bool supportsBackSide;
  final bool backSideRecommended;

  static const List<IdentityDocumentTypeSpec> defaults = [
    IdentityDocumentTypeSpec(
      code: 'AADHAAR',
      label: 'Aadhaar Card',
      helperText: '12-digit Aadhaar number (never starts with 0 or 1)',
      supportsBackSide: true,
      backSideRecommended: true,
    ),
    IdentityDocumentTypeSpec(
      code: 'PASSPORT',
      label: 'Indian Passport',
      helperText: '8 characters: 1 uppercase letter followed by 7 digits',
      supportsBackSide: true,
      backSideRecommended: false,
    ),
    IdentityDocumentTypeSpec(
      code: 'VOTER_ID',
      label: 'Voter ID (EPIC)',
      helperText: '10 characters: 3 uppercase letters followed by 7 digits',
      supportsBackSide: true,
      backSideRecommended: true,
    ),
    IdentityDocumentTypeSpec(
      code: 'DRIVING_LICENSE',
      label: 'Driving License',
      helperText: '2-letter state code, 2-digit RTO code, and license digits',
      supportsBackSide: true,
      backSideRecommended: true,
    ),
  ];

  factory IdentityDocumentTypeSpec.fromJson(Map<String, dynamic> json) {
    return IdentityDocumentTypeSpec(
      code: json['code']?.toString() ?? 'AADHAAR',
      label: json['label']?.toString() ?? 'Government ID',
      helperText: json['helperText']?.toString() ?? '',
      supportsBackSide: json['supportsBackSide'] != false,
      backSideRecommended: json['backSideRecommended'] == true,
    );
  }
}

class IdentityNumberValidator {
  const IdentityNumberValidator._();

  static String? validate(String documentType, String rawInput) {
    final cleaned =
        rawInput.trim().replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
    if (cleaned.isEmpty) {
      return 'Enter your KYC document number.';
    }
    switch (documentType) {
      case 'AADHAAR':
        if (!RegExp(r'^[2-9][0-9]{11}$').hasMatch(cleaned)) {
          return 'Aadhaar must be 12 digits and cannot start with 0 or 1.';
        }
        return null;
      case 'PASSPORT':
        if (!RegExp(r'^[A-Z][0-9]{7}$').hasMatch(cleaned)) {
          return 'Passport must be 1 letter followed by 7 digits (e.g., Z1234567).';
        }
        return null;
      case 'VOTER_ID':
        if (!RegExp(r'^[A-Z]{3}[0-9]{7}$').hasMatch(cleaned)) {
          return 'Voter ID (EPIC) must be 3 letters followed by 7 digits (e.g., ABC1234567).';
        }
        return null;
      case 'DRIVING_LICENSE':
        if (!RegExp(r'^[A-Z]{2}[0-9]{2}[0-9A-Z]{9,13}$').hasMatch(cleaned)) {
          return 'Enter a valid Driving License (e.g., KA0120180001234).';
        }
        return null;
      default:
        return 'Select a supported document type.';
    }
  }
}

@immutable
class KycChecklistStepData {
  const KycChecklistStepData({
    required this.key,
    required this.label,
    required this.completed,
    required this.required,
  });

  final String key;
  final String label;
  final bool completed;
  final bool required;

  factory KycChecklistStepData.fromJson(Map<String, dynamic> json) {
    return KycChecklistStepData(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      completed: json['completed'] == true,
      required: json['required'] != false,
    );
  }
}

@immutable
class KycChecklistSummaryData {
  const KycChecklistSummaryData({
    required this.completedSteps,
    required this.totalSteps,
    required this.steps,
  });

  final int completedSteps;
  final int totalSteps;
  final List<KycChecklistStepData> steps;

  factory KycChecklistSummaryData.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'] is List ? json['steps'] as List : const [];
    return KycChecklistSummaryData(
      completedSteps: (json['completedSteps'] as num?)?.toInt() ?? 0,
      totalSteps: (json['totalSteps'] as num?)?.toInt() ?? 5,
      steps: rawSteps
          .whereType<Map<String, dynamic>>()
          .map(KycChecklistStepData.fromJson)
          .toList(),
    );
  }
}

@immutable
class KycTimelineEntry {
  const KycTimelineEntry({
    required this.id,
    required this.versionNumber,
    required this.status,
    required this.title,
    required this.subtitle,
    required this.timestamp,
  });

  final String id;
  final int versionNumber;
  final String status;
  final String title;
  final String subtitle;
  final DateTime timestamp;

  factory KycTimelineEntry.fromJson(Map<String, dynamic> json) {
    return KycTimelineEntry(
      id: json['id']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      status: json['status']?.toString() ?? 'PENDING_REVIEW',
      title: json['title']?.toString() ?? 'KYC Update',
      subtitle: json['subtitle']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class IdentityVersionSummary {
  const IdentityVersionSummary({
    required this.id,
    required this.versionNumber,
    required this.documentType,
    required this.maskedIdNumber,
    required this.frontMimeType,
    required this.frontSizeBytes,
    required this.frontValidationState,
    required this.hasBackSide,
    this.backMimeType,
    required this.verificationState,
    this.verifiedAt,
    this.reviewNotes,
    required this.createdAt,
    required this.isCurrent,
    this.purged = false,
  });

  final String id;
  final int versionNumber;
  final String documentType;
  final String maskedIdNumber;
  final String frontMimeType;
  final int frontSizeBytes;
  final String frontValidationState;
  final bool hasBackSide;
  final String? backMimeType;
  final String
      verificationState; // PENDING_REVIEW | VERIFIED | REUPLOAD_REQUESTED | REJECTED
  final DateTime? verifiedAt;
  final String? reviewNotes;
  final DateTime createdAt;
  final bool isCurrent;
  final bool purged;

  bool get isVerified => verificationState == 'VERIFIED' && !purged;
  bool get isPending => verificationState == 'PENDING_REVIEW' && !purged;
  bool get isUnderReview => verificationState == 'UNDER_REVIEW' && !purged;
  bool get needsAction => verificationState == 'REUPLOAD_REQUESTED' && !purged;
  bool get isRejected => verificationState == 'REJECTED' && !purged;

  bool get isUsableForApplication =>
      !purged &&
      frontValidationState == 'PASSED' &&
      (verificationState == 'VERIFIED' ||
          verificationState == 'PENDING_REVIEW' ||
          verificationState == 'UNDER_REVIEW');

  String get humanStatusLabel => switch (verificationState) {
        'VERIFIED' => 'KYC Verified',
        'UNDER_REVIEW' => 'Under Review',
        'PENDING_REVIEW' => 'Pending Review',
        'REUPLOAD_REQUESTED' => 'Action Required',
        'REJECTED' => 'Not Approved',
        'INCOMPLETE' => 'Incomplete',
        _ => 'Pending Review',
      };

  MkBadgeTone get statusTone => switch (verificationState) {
        'VERIFIED' => MkBadgeTone.success,
        'UNDER_REVIEW' => MkBadgeTone.plum,
        'PENDING_REVIEW' || 'INCOMPLETE' => MkBadgeTone.warning,
        'REUPLOAD_REQUESTED' || 'REJECTED' => MkBadgeTone.error,
        _ => MkBadgeTone.plum,
      };

  factory IdentityVersionSummary.fromJson(Map<String, dynamic> json) {
    return IdentityVersionSummary(
      id: json['id']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      documentType: json['documentType']?.toString() ?? 'AADHAAR',
      maskedIdNumber: json['maskedIdNumber']?.toString() ?? '',
      frontMimeType: json['frontMimeType']?.toString() ?? 'image/jpeg',
      frontSizeBytes: (json['frontSizeBytes'] as num?)?.toInt() ?? 0,
      frontValidationState:
          json['frontValidationState']?.toString() ?? 'PASSED',
      hasBackSide: json['hasBackSide'] == true,
      backMimeType: json['backMimeType']?.toString(),
      verificationState:
          json['verificationState']?.toString() ?? 'PENDING_REVIEW',
      verifiedAt: json['verifiedAt'] != null
          ? DateTime.tryParse(json['verifiedAt'].toString())
          : null,
      reviewNotes: json['reviewNotes']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isCurrent: json['isCurrent'] == true,
      purged: json['purged'] == true,
    );
  }
}

@immutable
class GovernmentIdProfile {
  const GovernmentIdProfile({
    required this.exists,
    required this.verificationState,
    this.kycStatus,
    this.kycDisplayMessage,
    this.kycChecklist,
    this.timeline = const [],
    this.currentVersionId,
    this.documentType,
    this.maskedIdNumber,
    this.verifiedAt,
    this.reviewNotes,
    this.consentGrantedAt,
    this.consentPolicyVersion,
    this.updatedAt,
    this.currentVersion,
    required this.versions,
    required this.supportedDocumentTypes,
  });

  final bool exists;
  final String verificationState;
  final String? kycStatus;
  final String? kycDisplayMessage;
  final KycChecklistSummaryData? kycChecklist;
  final List<KycTimelineEntry> timeline;
  final String? currentVersionId;
  final String? documentType;
  final String? maskedIdNumber;
  final DateTime? verifiedAt;
  final String? reviewNotes;
  final DateTime? consentGrantedAt;
  final String? consentPolicyVersion;
  final DateTime? updatedAt;
  final IdentityVersionSummary? currentVersion;
  final List<IdentityVersionSummary> versions;
  final List<IdentityDocumentTypeSpec> supportedDocumentTypes;

  bool get isVerified => verificationState == 'VERIFIED' && exists;
  bool get isPending => verificationState == 'PENDING_REVIEW' && exists;
  bool get isUnderReview => verificationState == 'UNDER_REVIEW' && exists;
  bool get needsAction => verificationState == 'REUPLOAD_REQUESTED' && exists;
  bool get isRejected => verificationState == 'REJECTED' && exists;
  bool get isIncomplete => kycStatus == 'INCOMPLETE';
  bool get isUsableForApplication =>
      exists && (currentVersion?.isUsableForApplication ?? false);

  String get effectiveKycStatus =>
      !exists ? (kycStatus ?? 'NOT_STARTED') : (kycStatus ?? verificationState);

  String get humanStatusLabel => !exists
      ? (isIncomplete ? 'Incomplete' : 'Not Started')
      : switch (effectiveKycStatus) {
          'VERIFIED' => 'KYC Verified',
          'UNDER_REVIEW' => 'Under Review',
          'PENDING_REVIEW' => 'Pending Review',
          'REUPLOAD_REQUESTED' || 'ACTION_REQUIRED' => 'Action Required',
          'REJECTED' => 'Not Approved',
          'INCOMPLETE' => 'Incomplete',
          _ => 'Pending Review',
        };

  MkBadgeTone get statusTone => !exists
      ? (isIncomplete ? MkBadgeTone.warning : MkBadgeTone.neutral)
      : switch (effectiveKycStatus) {
          'VERIFIED' => MkBadgeTone.success,
          'UNDER_REVIEW' => MkBadgeTone.plum,
          'PENDING_REVIEW' || 'INCOMPLETE' => MkBadgeTone.warning,
          'REUPLOAD_REQUESTED' ||
          'ACTION_REQUIRED' ||
          'REJECTED' =>
            MkBadgeTone.error,
          _ => MkBadgeTone.plum,
        };

  String get documentLabel {
    final code = documentType ?? '';
    for (final spec in supportedDocumentTypes) {
      if (spec.code == code) return spec.label;
    }
    return switch (code) {
      'AADHAAR' => 'Aadhaar Card',
      'PASSPORT' => 'Indian Passport',
      'VOTER_ID' => 'Voter ID (EPIC)',
      'DRIVING_LICENSE' => 'Driving License',
      _ => code.isEmpty ? 'KYC Document' : code,
    };
  }

  factory GovernmentIdProfile.empty() => const GovernmentIdProfile(
        exists: false,
        verificationState: 'NOT_STARTED',
        kycStatus: 'NOT_STARTED',
        kycDisplayMessage: 'Complete your KYC',
        versions: [],
        supportedDocumentTypes: IdentityDocumentTypeSpec.defaults,
      );

  factory GovernmentIdProfile.fromJson(Map<String, dynamic> json) {
    final versionsRaw =
        json['versions'] is List ? json['versions'] as List : const [];
    final specsRaw = json['supportedDocumentTypes'] is List
        ? json['supportedDocumentTypes'] as List
        : const [];
    final timelineRaw =
        json['timeline'] is List ? json['timeline'] as List : const [];
    final currentRaw = json['currentVersion'];
    final checklistRaw = json['kycChecklist'];

    final specs = specsRaw
        .whereType<Map<String, dynamic>>()
        .map(IdentityDocumentTypeSpec.fromJson)
        .toList();

    return GovernmentIdProfile(
      exists: json['exists'] == true,
      verificationState: json['verificationState']?.toString() ?? 'NOT_STARTED',
      kycStatus: json['kycStatus']?.toString(),
      kycDisplayMessage: json['kycDisplayMessage']?.toString(),
      kycChecklist: checklistRaw is Map<String, dynamic>
          ? KycChecklistSummaryData.fromJson(checklistRaw)
          : null,
      timeline: timelineRaw
          .whereType<Map<String, dynamic>>()
          .map(KycTimelineEntry.fromJson)
          .toList(),
      currentVersionId: json['currentVersionId']?.toString(),
      documentType: json['documentType']?.toString(),
      maskedIdNumber: json['maskedIdNumber']?.toString(),
      verifiedAt: json['verifiedAt'] != null
          ? DateTime.tryParse(json['verifiedAt'].toString())
          : null,
      reviewNotes: json['reviewNotes']?.toString(),
      consentGrantedAt: json['consentGrantedAt'] != null
          ? DateTime.tryParse(json['consentGrantedAt'].toString())
          : null,
      consentPolicyVersion: json['consentPolicyVersion']?.toString(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      currentVersion: currentRaw is Map<String, dynamic>
          ? IdentityVersionSummary.fromJson(currentRaw)
          : null,
      versions: versionsRaw
          .whereType<Map<String, dynamic>>()
          .map(IdentityVersionSummary.fromJson)
          .toList(),
      supportedDocumentTypes:
          specs.isNotEmpty ? specs : IdentityDocumentTypeSpec.defaults,
    );
  }
}
