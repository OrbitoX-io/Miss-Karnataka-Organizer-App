import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/domain/eligibility_rules_domain.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';

void main() {
  group('EligibilityRulesDomain', () {
    final rules = EligibilityRules(
      id: 'rule-1',
      eventId: 'evt-1',
      versionNumber: 1,
      ageMinYears: 18,
      ageMaxYears: 27,
      ageCutoffDate: DateTime.utc(2027, 1, 1),
      minHeightCm: 160,
      nationalityCategories: const ['INDIAN_CITIZEN', 'OCI_HOLDER'],
      maritalStatusRule: 'UNMARRIED',
      karnatakaRule: 'STRICT_OR_MANUAL_DOMICILE',
      requiredDeclarations: const ['ELIGIBILITY_TRUE', 'TERMS_AND_PRIVACY'],
      requiredDocumentTypes: const ['AADHAAR', 'PASSPORT'],
      rulesTextVersion: 'v2027.1',
    );

    test('computes completed years accurately on cutoff boundary', () {
      expect(
        EligibilityRulesDomain.calculateCompletedYearsAtDate(
          DateTime.utc(2009, 1, 1),
          DateTime.utc(2027, 1, 1),
        ),
        18,
      );
      expect(
        EligibilityRulesDomain.calculateCompletedYearsAtDate(
          DateTime.utc(2009, 1, 2),
          DateTime.utc(2027, 1, 1),
        ),
        17,
      );
    });

    test('returns zero violations for eligible contestant', () {
      final violations = EligibilityRulesDomain.previewViolations(
        rules,
        dob: DateTime.utc(2003, 6, 15),
        heightCm: 168,
        nationalityCategory: 'INDIAN_CITIZEN',
        maritalStatus: 'UNMARRIED',
        karnatakaConnection: 'BIRTH',
        acceptedDeclarations: const {'ELIGIBILITY_TRUE', 'TERMS_AND_PRIVACY'},
      );
      expect(violations, isEmpty);
    });

    test('flags age, height, nationality, and declaration violations', () {
      final violations = EligibilityRulesDomain.previewViolations(
        rules,
        dob: DateTime.utc(2012, 6, 15),
        heightCm: 152,
        nationalityCategory: 'FOREIGN_NATIONAL',
        maritalStatus: 'MARRIED',
        karnatakaConnection: 'NONE',
        acceptedDeclarations: const {'ELIGIBILITY_TRUE'},
      );
      expect(
        violations,
        containsAll([
          'AGE_BELOW_MINIMUM',
          'HEIGHT_BELOW_MINIMUM',
          'NATIONALITY_NOT_ELIGIBLE',
          'MARITAL_STATUS_NOT_ELIGIBLE',
          'KARNATAKA_CONNECTION_REQUIRED',
          'MISSING_REQUIRED_DECLARATIONS',
        ]),
      );
    });
  });

  group('MediaValidationRules', () {
    test('rejects oversized uploads above 10 MB', () {
      final err = MediaValidationRules.validateBeforeUpload(
        slot: AssetSlotType.closeUp,
        byteLength: MediaValidationRules.maxUploadBytes + 1,
        mimeType: 'image/jpeg',
      );
      expect(err, isNotNull);
    });

    test('allows PDF only for identity document slot', () {
      expect(
        MediaValidationRules.validateBeforeUpload(
          slot: AssetSlotType.closeUp,
          byteLength: 1024,
          mimeType: 'application/pdf',
        ),
        isNotNull,
      );
      expect(
        MediaValidationRules.validateBeforeUpload(
          slot: AssetSlotType.identityDocument,
          byteLength: 1024,
          mimeType: 'application/pdf',
        ),
        isNull,
      );
    });

    test('detects PDF, PNG, and JPEG from magic bytes even without extension',
        () {
      expect(
        MediaValidationRules.detectSupportedMimeType(
          Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
          fileName: 'document',
        ),
        'application/pdf',
      );
      expect(
        MediaValidationRules.detectSupportedMimeType(
          Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D]),
          fileName: 'upload',
        ),
        'image/png',
      );
      expect(
        MediaValidationRules.detectSupportedMimeType(
          Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
          fileName: 'photo',
        ),
        'image/jpeg',
      );
      expect(
        MediaValidationRules.detectSupportedMimeType(
          Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]),
          fileName: 'archive.zip',
        ),
        isNull,
      );
    });
  });

  group('ApplicationChecklistSummary', () {
    test(
        'detects readyToSubmit only when profile, declarations, and all 5 slots pass',
        () {
      final assets = AssetSlotType.values
          .map(
            (slot) => ApplicationAssetModel(
              id: 'asset-${slot.wireValue}',
              slot: slot,
              state: 'AVAILABLE_FOR_REVIEW',
              reviewState: 'PENDING_REVIEW',
            ),
          )
          .toList();

      final app = ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        fullName: 'Ananya Rao',
        dateOfBirth: '2003-05-14',
        heightCm: 168,
        birthDistrictId: 'd-1',
        nativeDistrictId: 'd-1',
        currentDistrictId: 'd-1',
        assets: assets,
        acceptedDeclarationCodes: const {'ELIGIBILITY_TRUE'},
      );

      final summary = ApplicationChecklistSummary.build(app, null);
      expect(summary.completedCount, 4);
      expect(summary.readyToSubmit, isTrue);
      expect(summary.activeStepNumber, 5);
      expect(summary.currentStep?.id, 'payment');

      final freeSummary = ApplicationChecklistSummary.build(
        app,
        null,
        activeFeeTotalPaise: 0,
      );
      expect(freeSummary.steps.last.title, 'Final Submission (Free)');
      expect(freeSummary.steps.last.subtitle, contains('₹0'));
    });

    test('EditionSummary parses activeFeeVersion for free and paid editions',
        () {
      final freeEdition = EditionSummary.fromJson({
        'id': 'evt-free',
        'title': 'Free Edition',
        'editionLabel': '2027',
        'publicSlug': 'free-2027',
        'state': 'REGISTRATION_OPEN',
        'timezone': 'Asia/Kolkata',
        'activeFeeVersion': {
          'id': 'fee-1',
          'versionNumber': 2,
          'baseAmountPaise': 0,
          'taxAmountPaise': 0,
          'totalAmountPaise': 0,
          'currency': 'INR',
          'taxTreatment': 'NO_GST',
        },
      });
      expect(freeEdition.isFreeEntry, isTrue);
      expect(freeEdition.formattedFeeLabel, 'Free (₹0)');

      final paidEdition = EditionSummary.fromJson({
        'id': 'evt-paid',
        'title': 'Paid Edition',
        'editionLabel': '2027',
        'publicSlug': 'paid-2027',
        'state': 'REGISTRATION_OPEN',
        'timezone': 'Asia/Kolkata',
        'activeFeeVersion': {
          'id': 'fee-2',
          'versionNumber': 1,
          'baseAmountPaise': 99900,
          'taxAmountPaise': 0,
          'totalAmountPaise': 99900,
          'currency': 'INR',
          'taxTreatment': 'NO_GST',
        },
      });
      expect(paidEdition.isFreeEntry, isFalse);
      expect(paidEdition.activeFeeTotalPaise, 99900);
      expect(paidEdition.formattedFeeLabel, '₹999');
    });
  });

  group('ReviewPipelineSummary & HumanizedTimelineEvent', () {
    test(
        'computes review pipeline progress across ID, portfolio, overall & selection stages',
        () {
      final app = ApplicationModel(
        id: 'app-rev',
        eventId: 'evt-1',
        contestantCode: 'MK27-TEST01',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'IN_REVIEW',
        currentSelectionResult: 'SHORTLISTED',
        finalOutcome: 'NONE',
        assets: [
          const ApplicationAssetModel(
            id: 'a1',
            slot: AssetSlotType.closeUp,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'APPROVED',
          ),
          const ApplicationAssetModel(
            id: 'a2',
            slot: AssetSlotType.midLength,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'APPROVED',
          ),
          const ApplicationAssetModel(
            id: 'a3',
            slot: AssetSlotType.fullLength,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'PENDING_REVIEW',
          ),
          const ApplicationAssetModel(
            id: 'a4',
            slot: AssetSlotType.noMakeup,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'PENDING_REVIEW',
          ),
          const ApplicationAssetModel(
            id: 'a5',
            slot: AssetSlotType.identityDocument,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'APPROVED',
          ),
        ],
        acceptedDeclarationCodes: const {'ELIGIBILITY_TRUE'},
      );

      final pipeline = ReviewPipelineSummary.build(app);
      expect(pipeline.steps.length, 5);
      expect(pipeline.steps[0].status, ReviewStageStatus.completed);
      expect(pipeline.steps[1].status, ReviewStageStatus.completed);
      expect(pipeline.steps[2].status, ReviewStageStatus.inProgress);
      expect(pipeline.steps[2].subtitle,
          contains('2/4 portfolio frames approved'));
      expect(pipeline.steps[3].status, ReviewStageStatus.inProgress);
      expect(pipeline.steps[4].status, ReviewStageStatus.inProgress);
    });

    test(
        'deduplicates repeated same-slot media validations and formats enum titles cleanly',
        () {
      final base = DateTime.utc(2027, 1, 10, 10, 0);
      final normalized = HumanizedTimelineEvent.normalize([
        TimelineMilestone(
          id: 'e1',
          dimension: 'MEDIA',
          fromState: 'PENDING_VALIDATION',
          toState: 'AVAILABLE_FOR_REVIEW',
          publicMessage:
              'IDENTITY_DOCUMENT validated and encrypted for review.',
          createdAt: base,
        ),
        TimelineMilestone(
          id: 'e2',
          dimension: 'MEDIA',
          fromState: 'PENDING_VALIDATION',
          toState: 'AVAILABLE_FOR_REVIEW',
          publicMessage:
              'IDENTITY_DOCUMENT validated and encrypted for review.',
          createdAt: base.add(const Duration(seconds: 2)),
        ),
        TimelineMilestone(
          id: 'e3',
          dimension: 'IDENTITY',
          fromState: 'PENDING_REVIEW',
          toState: 'VERIFIED',
          publicMessage: 'Government photo ID verified by organizer.',
          createdAt: base.add(const Duration(minutes: 5)),
        ),
        TimelineMilestone(
          id: 'e4',
          dimension: 'SELECTION',
          toState: 'AUDITION_ROUND_1:SHORTLISTED',
          publicMessage: 'Bengaluru Audition status updated to SHORTLISTED.',
          createdAt: base.add(const Duration(hours: 1)),
        ),
      ]);

      expect(normalized.length, 3);
      expect(normalized[0].title, 'Audition Round 1 • Shortlisted');
      expect(normalized[1].title, 'KYC Verified');
      expect(normalized[2].id, 'e2');
      expect(normalized[2].title, 'KYC Document Validated');
      expect(
        normalized[2].subtitle,
        'KYC Document validated and encrypted for review.',
      );
    });
  });
}
