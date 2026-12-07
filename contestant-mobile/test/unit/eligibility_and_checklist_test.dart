import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/domain/eligibility_rules_domain.dart';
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
  });

  group('ApplicationChecklistSummary', () {
    test('detects readyToSubmit only when profile, declarations, and all 5 slots pass', () {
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
    });
  });
}
