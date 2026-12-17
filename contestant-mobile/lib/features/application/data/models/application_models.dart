import 'package:flutter/foundation.dart';

@immutable
class EligibilityRules {
  const EligibilityRules({
    required this.id,
    required this.eventId,
    required this.versionNumber,
    required this.ageMinYears,
    required this.ageMaxYears,
    required this.ageCutoffDate,
    required this.minHeightCm,
    required this.nationalityCategories,
    required this.maritalStatusRule,
    required this.karnatakaRule,
    required this.requiredDeclarations,
    required this.requiredDocumentTypes,
    required this.rulesTextVersion,
  });

  final String id;
  final String eventId;
  final int versionNumber;
  final int ageMinYears;
  final int ageMaxYears;
  final DateTime ageCutoffDate;
  final int minHeightCm;
  final List<String> nationalityCategories;
  final String maritalStatusRule;
  final String karnatakaRule;
  final List<String> requiredDeclarations;
  final List<String> requiredDocumentTypes;
  final String rulesTextVersion;

  factory EligibilityRules.fromJson(Map<String, dynamic> json) {
    List<String> stringList(dynamic val) =>
        val is List ? val.map((e) => e.toString()).toList() : const <String>[];

    return EligibilityRules(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      ageMinYears: (json['ageMinYears'] as num?)?.toInt() ?? 18,
      ageMaxYears: (json['ageMaxYears'] as num?)?.toInt() ?? 27,
      ageCutoffDate:
          DateTime.tryParse(json['ageCutoffDate']?.toString() ?? '') ??
              DateTime.utc(2027, 1, 1),
      minHeightCm: (json['minHeightCm'] as num?)?.toInt() ?? 160,
      nationalityCategories: stringList(json['nationalityCategories']),
      maritalStatusRule: json['maritalStatusRule']?.toString() ?? 'UNMARRIED',
      karnatakaRule: json['karnatakaRule']?.toString() ?? '',
      requiredDeclarations: stringList(json['requiredDeclarations']),
      requiredDocumentTypes: stringList(json['requiredDocumentTypes']),
      rulesTextVersion: json['rulesTextVersion']?.toString() ?? 'v1',
    );
  }
}

@immutable
class EligibilityEvaluationInput {
  const EligibilityEvaluationInput({
    required this.dateOfBirth,
    required this.heightCm,
    required this.nationalityCategory,
    required this.maritalStatus,
    required this.karnatakaConnection,
    required this.declarations,
  });

  final String dateOfBirth; // YYYY-MM-DD
  final int heightCm;
  final String nationalityCategory;
  final String maritalStatus;
  final String karnatakaConnection;
  final List<String> declarations;

  Map<String, dynamic> toJson() => {
        'dateOfBirth': dateOfBirth,
        'heightCm': heightCm,
        'nationalityCategory': nationalityCategory,
        'maritalStatus': maritalStatus,
        'karnatakaConnection': karnatakaConnection,
        'declarations': declarations,
      };
}

@immutable
class EligibilityEvaluationResult {
  const EligibilityEvaluationResult({
    required this.ruleVersionId,
    required this.versionNumber,
    required this.outcome,
    required this.ageAtCutoff,
    required this.reasonCodes,
  });

  final String ruleVersionId;
  final int versionNumber;
  final String outcome; // PASSED | MANUAL_REVIEW | FAILED
  final int ageAtCutoff;
  final List<String> reasonCodes;

  bool get canStartApplication =>
      outcome == 'PASSED' || outcome == 'MANUAL_REVIEW';

  factory EligibilityEvaluationResult.fromJson(Map<String, dynamic> json) {
    return EligibilityEvaluationResult(
      ruleVersionId: json['ruleVersionId']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      outcome: json['outcome']?.toString() ?? 'FAILED',
      ageAtCutoff: (json['ageAtCutoff'] as num?)?.toInt() ?? 0,
      reasonCodes: json['reasonCodes'] is List
          ? (json['reasonCodes'] as List).map((e) => e.toString()).toList()
          : const <String>[],
    );
  }
}

enum AssetSlotType {
  closeUp('CLOSE_UP', 'Close-up Portrait',
      'Clear front-facing headshot in natural light'),
  midLength('MID_LENGTH', 'Mid-length Portrait',
      'Waist-up framed portrait showing posture'),
  fullLength('FULL_LENGTH', 'Full-length Frame',
      'Head-to-toe full silhouette photograph'),
  noMakeup('NO_MAKEUP', 'No-Makeup Natural',
      'Unedited natural face photograph without filters'),
  identityDocument('IDENTITY_DOCUMENT', 'KYC Document',
      'KYC (identity document verification): Aadhaar, Passport, Voter ID, or Driving License (JPEG, PNG, or PDF)');

  const AssetSlotType(this.wireValue, this.label, this.guidance);
  final String wireValue;
  final String label;
  final String guidance;

  bool get isPortfolioSlot => this != AssetSlotType.identityDocument;

  static List<AssetSlotType> get portfolioSlots => const [
        closeUp,
        midLength,
        fullLength,
        noMakeup,
      ];

  static AssetSlotType fromWire(String? raw) {
    for (final s in AssetSlotType.values) {
      if (s.wireValue == raw) return s;
    }
    return AssetSlotType.closeUp;
  }
}

@immutable
class ApplicationAssetModel {
  const ApplicationAssetModel({
    required this.id,
    required this.slot,
    required this.state,
    required this.reviewState,
    this.reviewFeedback,
    this.validationState,
    this.validationFailureCode,
    this.validationFailureMessage,
    this.failureSource,
  });

  final String id;
  final AssetSlotType slot;
  final String
      state; // NOT_UPLOADED | PENDING_VALIDATION | AVAILABLE_FOR_REVIEW | REJECTED | DELETED
  final String
      reviewState; // NOT_UPLOADED | PENDING_REVIEW | APPROVED | REUPLOAD_REQUESTED | REJECTED
  final String? reviewFeedback;
  final String? validationState; // QUARANTINED | PASSED | FAILED
  final String? validationFailureCode;
  final String? validationFailureMessage;
  final String? failureSource; // AUTOMATED_VALIDATION | ORGANIZER_REVIEW

  bool get isReadyForSubmission => state == 'AVAILABLE_FOR_REVIEW';
  bool get needsReupload => reviewState == 'REUPLOAD_REQUESTED';
  bool get isRejected => state == 'REJECTED' || reviewState == 'REJECTED';

  /// Best user-facing explanation for a rejected or reupload-requested asset.
  String? get displayFeedback {
    final vMsg = validationFailureMessage?.trim();
    if (vMsg != null && vMsg.isNotEmpty) return vMsg;
    final rMsg = reviewFeedback?.trim();
    if (rMsg != null && rMsg.isNotEmpty) return rMsg;
    if (isRejected) {
      return 'Validation failed on the server. Tap to inspect and retry.';
    }
    return null;
  }

  factory ApplicationAssetModel.fromJson(Map<String, dynamic> json) {
    return ApplicationAssetModel(
      id: json['id']?.toString() ?? '',
      slot: AssetSlotType.fromWire(json['slot']?.toString()),
      state: json['state']?.toString() ?? 'NOT_UPLOADED',
      reviewState: json['reviewState']?.toString() ?? 'NOT_UPLOADED',
      reviewFeedback: json['reviewFeedback']?.toString(),
      validationState: json['validationState']?.toString(),
      validationFailureCode: json['validationFailureCode']?.toString(),
      validationFailureMessage: json['validationFailureMessage']?.toString(),
      failureSource: json['failureSource']?.toString(),
    );
  }
}

@immutable
class ApplicationPrivateDetailsModel {
  const ApplicationPrivateDetailsModel({
    this.identityProfileVersionId,
    this.idDocumentType,
    this.maskedIdNumber,
    this.idVerifiedAt,
    this.idVerificationNotes,
    this.identityReuseConfirmedAt,
    this.identityReusePolicyVersion,
  });

  final String? identityProfileVersionId;
  final String? idDocumentType;
  final String? maskedIdNumber;
  final DateTime? idVerifiedAt;
  final String? idVerificationNotes;
  final DateTime? identityReuseConfirmedAt;
  final String? identityReusePolicyVersion;

  factory ApplicationPrivateDetailsModel.fromJson(Map<String, dynamic> json) {
    return ApplicationPrivateDetailsModel(
      identityProfileVersionId: json['identityProfileVersionId']?.toString(),
      idDocumentType: json['idDocumentType']?.toString(),
      maskedIdNumber: json['maskedIdNumber']?.toString(),
      idVerifiedAt: json['idVerifiedAt'] != null
          ? DateTime.tryParse(json['idVerifiedAt'].toString())
          : null,
      idVerificationNotes: json['idVerificationNotes']?.toString(),
      identityReuseConfirmedAt: json['identityReuseConfirmedAt'] != null
          ? DateTime.tryParse(json['identityReuseConfirmedAt'].toString())
          : null,
      identityReusePolicyVersion:
          json['identityReusePolicyVersion']?.toString(),
    );
  }
}

@immutable
class ApplicationModel {
  const ApplicationModel({
    required this.id,
    required this.eventId,
    this.contestantCode,
    required this.applicationState,
    required this.eligibilityState,
    required this.identityVerificationState,
    required this.reviewState,
    this.currentSelectionResult,
    this.finalOutcome,
    this.fullName,
    this.preferredDisplayName,
    this.dateOfBirth,
    this.heightCm,
    this.instagramHandle,
    this.birthDistrictId,
    this.nativeDistrictId,
    this.currentDistrictId,
    this.outsideKarnatakaNote,
    required this.assets,
    required this.acceptedDeclarationCodes,
    this.privateDetails,
    this.updatedAt,
  });

  final String id;
  final String eventId;
  final String? contestantCode;
  final String applicationState;
  final String eligibilityState;
  final String identityVerificationState;
  final String reviewState;
  final String? currentSelectionResult;
  final String? finalOutcome;
  final String? fullName;
  final String? preferredDisplayName;
  final String? dateOfBirth;
  final int? heightCm;
  final String? instagramHandle;
  final String? birthDistrictId;
  final String? nativeDistrictId;
  final String? currentDistrictId;
  final String? outsideKarnatakaNote;
  final List<ApplicationAssetModel> assets;
  final Set<String> acceptedDeclarationCodes;
  final ApplicationPrivateDetailsModel? privateDetails;
  final DateTime? updatedAt;

  bool get isEditable => applicationState == 'DRAFT';
  bool get isPaymentRequired => applicationState == 'PAYMENT_REQUIRED';
  bool get isSubmitted => applicationState == 'SUBMITTED';
  bool get isManualEligibilityReview =>
      applicationState == 'ELIGIBILITY_REVIEW_REQUIRED';
  bool get isWithdrawnOrRequested =>
      applicationState == 'WITHDRAWN' ||
      applicationState == 'WITHDRAWAL_REQUESTED';

  ApplicationAssetModel? assetForSlot(AssetSlotType slot) {
    for (final asset in assets) {
      if (asset.slot == slot) return asset;
    }
    return null;
  }

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    final assetsRaw =
        json['assets'] is List ? json['assets'] as List : const [];
    final declsRaw =
        json['declarations'] is List ? json['declarations'] as List : const [];

    final accepted = <String>{};
    for (final d in declsRaw) {
      if (d is Map<String, dynamic> && d['accepted'] == true) {
        final code = d['declarationCode']?.toString();
        if (code != null) accepted.add(code);
      }
    }

    final rawDob = json['dateOfBirth']?.toString();
    final dobShort = rawDob != null && rawDob.length >= 10
        ? rawDob.substring(0, 10)
        : rawDob;

    return ApplicationModel(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      contestantCode: json['contestantCode']?.toString(),
      applicationState: json['applicationState']?.toString() ?? 'DRAFT',
      eligibilityState: json['eligibilityState']?.toString() ?? 'NOT_EVALUATED',
      identityVerificationState:
          json['identityVerificationState']?.toString() ?? 'NOT_STARTED',
      reviewState: json['reviewState']?.toString() ?? 'NOT_STARTED',
      currentSelectionResult: json['currentSelectionResult']?.toString(),
      finalOutcome: json['finalOutcome']?.toString(),
      fullName: json['fullName']?.toString(),
      preferredDisplayName: json['preferredDisplayName']?.toString(),
      dateOfBirth: dobShort,
      heightCm: (json['heightCm'] as num?)?.toInt(),
      instagramHandle: json['instagramHandle']?.toString(),
      birthDistrictId: json['birthDistrictId']?.toString(),
      nativeDistrictId: json['nativeDistrictId']?.toString(),
      currentDistrictId: json['currentDistrictId']?.toString(),
      outsideKarnatakaNote: json['outsideKarnatakaNote']?.toString(),
      assets: assetsRaw
          .whereType<Map<String, dynamic>>()
          .map(ApplicationAssetModel.fromJson)
          .toList(),
      acceptedDeclarationCodes: accepted,
      privateDetails: json['privateDetails'] is Map<String, dynamic>
          ? ApplicationPrivateDetailsModel.fromJson(
              json['privateDetails'] as Map<String, dynamic>,
            )
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

@immutable
class TimelineMilestone {
  const TimelineMilestone({
    required this.id,
    required this.dimension,
    this.fromState,
    required this.toState,
    this.publicMessage,
    required this.createdAt,
  });

  final String id;
  final String dimension;
  final String? fromState;
  final String toState;
  final String? publicMessage;
  final DateTime createdAt;

  factory TimelineMilestone.fromJson(Map<String, dynamic> json) {
    return TimelineMilestone(
      id: json['id']?.toString() ?? '',
      dimension: json['dimension']?.toString() ?? 'APPLICATION',
      fromState: json['fromState']?.toString(),
      toState: json['toState']?.toString() ?? '',
      publicMessage: json['publicMessage']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class JourneyNotificationItem {
  const JourneyNotificationItem({
    required this.notificationId,
    required this.campaignId,
    required this.title,
    required this.body,
    required this.channel,
    required this.sentAt,
    this.eventId,
  });

  final String notificationId;
  final String campaignId;
  final String title;
  final String body;
  final String channel;
  final DateTime sentAt;
  final String? eventId;

  factory JourneyNotificationItem.fromJson(Map<String, dynamic> json) {
    return JourneyNotificationItem(
      notificationId: json['notificationId']?.toString() ?? '',
      campaignId: json['campaignId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      channel: json['channel']?.toString() ?? 'FCM',
      sentAt:
          DateTime.tryParse(json['sentAt']?.toString() ?? '') ?? DateTime.now(),
      eventId: json['eventId']?.toString(),
    );
  }
}

@immutable
class ApplicationJourney {
  const ApplicationJourney({
    required this.applicationId,
    this.contestantCode,
    required this.applicationState,
    required this.eligibilityState,
    required this.identityVerificationState,
    required this.reviewState,
    this.currentSelectionResult,
    this.finalOutcome,
    required this.nextAction,
    required this.assets,
    required this.timeline,
    required this.notifications,
    this.updatedAt,
  });

  final String applicationId;
  final String? contestantCode;
  final String applicationState;
  final String eligibilityState;
  final String identityVerificationState;
  final String reviewState;
  final String? currentSelectionResult;
  final String? finalOutcome;
  final String nextAction;
  final List<ApplicationAssetModel> assets;
  final List<TimelineMilestone> timeline;
  final List<JourneyNotificationItem> notifications;
  final DateTime? updatedAt;

  factory ApplicationJourney.fromJson(Map<String, dynamic> json) {
    return ApplicationJourney(
      applicationId: json['applicationId']?.toString() ?? '',
      contestantCode: json['contestantCode']?.toString(),
      applicationState: json['applicationState']?.toString() ?? 'DRAFT',
      eligibilityState: json['eligibilityState']?.toString() ?? 'NOT_EVALUATED',
      identityVerificationState:
          json['identityVerificationState']?.toString() ?? 'NOT_STARTED',
      reviewState: json['reviewState']?.toString() ?? 'NOT_STARTED',
      currentSelectionResult: json['currentSelectionResult']?.toString(),
      finalOutcome: json['finalOutcome']?.toString(),
      nextAction: json['nextAction']?.toString() ?? 'WAIT_FOR_ORGANIZER_UPDATE',
      assets: (json['assets'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ApplicationAssetModel.fromJson)
          .toList(),
      timeline: (json['timeline'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TimelineMilestone.fromJson)
          .toList(),
      notifications: (json['notifications'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(JourneyNotificationItem.fromJson)
          .toList(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}
