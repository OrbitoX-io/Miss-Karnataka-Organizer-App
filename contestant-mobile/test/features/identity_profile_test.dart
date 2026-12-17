import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_pastel_dialogs.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/state/async_state.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/view_models/application_view_model.dart';
import 'package:miss_karnataka_contestant/features/documents/presentation/screens/documents_screen.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/models/identity_profile_models.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/repositories/identity_profile_repository.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/screens/identity_profile_form_screen.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/screens/kyc_flow_screens.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/view_models/identity_profile_view_model.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/widgets/government_id_card.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/widgets/kyc_components.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockIdentityProfileRepo extends Mock
    implements IdentityProfileRepository {}

class MockAppRepo extends Mock implements ApplicationRepository {}

class MockMediaRepo extends Mock implements MediaRepository {}

class _FixedAppViewModel extends ApplicationViewModel {
  _FixedAppViewModel(super.repo, this._initial) {
    state = LoadedState(_initial);
  }
  final ApplicationDashboardData _initial;
}

class _FixedIdentityViewModel extends IdentityProfileViewModel {
  _FixedIdentityViewModel(super.repo, this._initial) {
    state = LoadedState(_initial);
  }
  final GovernmentIdProfile _initial;

  @override
  Future<void> load({bool silent = false}) async {
    state = LoadedState(_initial);
  }
}

GovernmentIdProfile _buildProfile({
  String verificationState = 'PENDING_REVIEW',
  int versionNumber = 1,
  String documentType = 'AADHAAR',
  String masked = 'XXXX-XXXX-4321',
  String? reviewNotes,
}) {
  final ver = IdentityVersionSummary(
    id: 'ver-$versionNumber',
    versionNumber: versionNumber,
    documentType: documentType,
    maskedIdNumber: masked,
    frontMimeType: 'image/png',
    frontSizeBytes: 1024,
    frontValidationState: 'PASSED',
    hasBackSide: true,
    verificationState: verificationState,
    verifiedAt:
        verificationState == 'VERIFIED' ? DateTime.utc(2027, 2, 1) : null,
    reviewNotes: reviewNotes,
    createdAt: DateTime.utc(2027, 1, 20),
    isCurrent: true,
  );
  return GovernmentIdProfile(
    exists: true,
    verificationState: verificationState,
    currentVersionId: ver.id,
    documentType: documentType,
    maskedIdNumber: masked,
    verifiedAt: ver.verifiedAt,
    reviewNotes: reviewNotes,
    updatedAt: DateTime.utc(2027, 2, 1),
    currentVersion: ver,
    versions: [ver],
    supportedDocumentTypes: IdentityDocumentTypeSpec.defaults,
  );
}

ApplicationDashboardData _buildAppData({String? linkedVersionId}) {
  return ApplicationDashboardData(
    eventId: 'ev-1',
    application: ApplicationModel(
      id: 'app-1',
      eventId: 'ev-1',
      applicationState: 'DRAFT',
      eligibilityState: 'PASSED',
      identityVerificationState: 'NOT_STARTED',
      reviewState: 'NOT_STARTED',
      assets: const [],
      acceptedDeclarationCodes: const {},
      privateDetails: linkedVersionId != null
          ? ApplicationPrivateDetailsModel(
              identityProfileVersionId: linkedVersionId)
          : null,
    ),
  );
}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
    registerFallbackValue(Uint8List(0));
  });

  group('IdentityNumberValidator & models', () {
    test(
        'validates Aadhaar, Passport, Voter ID, and Driving License rules accurately',
        () {
      expect(IdentityNumberValidator.validate('AADHAAR', '012345678901'),
          isNotNull);
      expect(IdentityNumberValidator.validate('AADHAAR', '2345 6789 4321'),
          isNull);

      expect(
          IdentityNumberValidator.validate('PASSPORT', '12345678'), isNotNull);
      expect(IdentityNumberValidator.validate('PASSPORT', 'Z9876543'), isNull);

      expect(
          IdentityNumberValidator.validate('VOTER_ID', 'AB1234567'), isNotNull);
      expect(
          IdentityNumberValidator.validate('VOTER_ID', 'ABC1234567'), isNull);

      expect(IdentityNumberValidator.validate('DRIVING_LICENSE', 'BAD'),
          isNotNull);
      expect(
        IdentityNumberValidator.validate('DRIVING_LICENSE', 'KA0120190012345'),
        isNull,
      );
    });

    test('GovernmentIdProfile parses empty and versioned states cleanly', () {
      final empty = GovernmentIdProfile.empty();
      expect(empty.exists, isFalse);
      expect(empty.humanStatusLabel, 'Not Started');
      expect(empty.isUsableForApplication, isFalse);

      final verified = _buildProfile(verificationState: 'VERIFIED');
      expect(verified.isVerified, isTrue);
      expect(verified.isUsableForApplication, isTrue);
      expect(verified.humanStatusLabel, 'KYC Verified');

      final underReview = _buildProfile(verificationState: 'UNDER_REVIEW');
      expect(underReview.isUnderReview, isTrue);
      expect(underReview.isUsableForApplication, isTrue);
      expect(underReview.humanStatusLabel, 'Under Review');

      final rejected = _buildProfile(
        verificationState: 'REJECTED',
        reviewNotes: 'Blurry photo',
      );
      expect(rejected.isRejected, isTrue);
      expect(rejected.isUsableForApplication, isFalse);
      expect(rejected.humanStatusLabel, 'Not Approved');
    });
  });

  group('IdentityProfileViewModel', () {
    test('uploads front/back, saves new version, and clears memory on logout',
        () async {
      final repo = MockIdentityProfileRepo();
      final bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
      final expectedProfile =
          _buildProfile(verificationState: 'PENDING_REVIEW');

      when(
        () => repo.createUploadSession(
          side: 'FRONT',
          expectedBytes: bytes.length,
          declaredMimeType: 'image/png',
        ),
      ).thenAnswer(
        (_) async => IdentityProfileUploadSession(
          sessionId: 'sess-f',
          side: 'FRONT',
          expectedBytes: bytes.length,
        ),
      );
      when(
        () => repo.createUploadSession(
          side: 'BACK',
          expectedBytes: bytes.length,
          declaredMimeType: 'image/png',
        ),
      ).thenAnswer(
        (_) async => IdentityProfileUploadSession(
          sessionId: 'sess-b',
          side: 'BACK',
          expectedBytes: bytes.length,
        ),
      );
      when(
        () => repo.uploadBinaryContent(
          sessionId: any(named: 'sessionId'),
          bytes: any(named: 'bytes'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => repo.saveIdentityVersion(
          documentType: 'AADHAAR',
          idNumber: '234567894321',
          frontUploadSessionId: 'sess-f',
          backUploadSessionId: 'sess-b',
          consentGranted: true,
          policyVersion: 'v2027.1',
          expectedCurrentVersionId: null,
        ),
      ).thenAnswer((_) async => expectedProfile);

      final vm = IdentityProfileViewModel(repo);
      final ok = await vm.saveNewIdentityVersion(
        documentType: 'AADHAAR',
        idNumber: '234567894321',
        frontBytes: bytes,
        frontMimeType: 'image/png',
        backBytes: bytes,
        backMimeType: 'image/png',
        consentGranted: true,
      );

      expect(ok, isTrue);
      expect(vm.state.dataOrNull?.maskedIdNumber, 'XXXX-XXXX-4321');
      expect(vm.state.dataOrNull?.verificationState, 'PENDING_REVIEW');

      vm.clearSensitiveMemory();
      expect(vm.state, isA<InitialState<GovernmentIdProfile>>());
    });
  });

  group('GovernmentIdCard & DocumentsScreen integration', () {
    testWidgets(
        'GovernmentIdCard & KycChecklist distinguish Not Started, Incomplete, Pending, Under Review, Action Required, Verified, Rejected',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  GovernmentIdCard(
                    profile: GovernmentIdProfile.empty(),
                    onAddOrEdit: () {},
                  ),
                  GovernmentIdCard(
                    profile: _buildProfile(
                        verificationState: 'PENDING_REVIEW', versionNumber: 1),
                    onAddOrEdit: () {},
                  ),
                  GovernmentIdCard(
                    profile: _buildProfile(
                        verificationState: 'UNDER_REVIEW', versionNumber: 1),
                    onAddOrEdit: () {},
                  ),
                  GovernmentIdCard(
                    profile: _buildProfile(
                        verificationState: 'VERIFIED', versionNumber: 2),
                    onAddOrEdit: () {},
                    onViewDocument: () {},
                  ),
                  GovernmentIdCard(
                    profile: _buildProfile(
                      verificationState: 'REUPLOAD_REQUESTED',
                      reviewNotes: 'Glare across date of birth',
                    ),
                    onAddOrEdit: () {},
                  ),
                  const KycChecklist(
                    steps: [
                      KycChecklistStepData(
                          key: 'document_type',
                          label: 'Select KYC document type',
                          completed: true,
                          required: true),
                      KycChecklistStepData(
                          key: 'id_number',
                          label: 'Enter KYC number',
                          completed: false,
                          required: true),
                    ],
                    completedSteps: 1,
                    totalSteps: 2,
                    verificationStatus: CanonicalKycStatus.incomplete,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Add KYC'), findsOneWidget);
      expect(find.text('KYC Verified'), findsOneWidget);
      expect(find.text('Under Review'), findsOneWidget);
      expect(find.text('Action Required'), findsOneWidget);
      // Only ACTION_REQUIRED shows Update KYC; VERIFIED and UNDER_REVIEW hide it.
      expect(find.text('Update KYC'), findsOneWidget);
      expect(find.textContaining('Version v2'), findsOneWidget);
      expect(find.textContaining('Glare across date of birth'), findsOneWidget);
      expect(find.text('1 of 2 steps completed'), findsOneWidget);
      expect(
        find.text('Organizer Verification: Your KYC details are incomplete'),
        findsOneWidget,
      );
    });

    testWidgets(
        'DocumentsScreen handles missing, pending confirm, under review, rejected, and verified KYC reuse',
        (tester) async {
      final idRepo = MockIdentityProfileRepo();
      final appRepo = MockAppRepo();
      final mediaRepo = MockMediaRepo();

      Future<void> pumpDocs(
        String caseKey,
        GovernmentIdProfile prof,
        ApplicationDashboardData appData,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey<String>(caseKey),
            overrides: [
              identityProfileRepositoryProvider.overrideWithValue(idRepo),
              applicationRepositoryProvider.overrideWithValue(appRepo),
              mediaRepositoryProvider.overrideWithValue(mediaRepo),
              identityProfileViewModelProvider.overrideWith(
                (ref) => _FixedIdentityViewModel(idRepo, prof),
              ),
              applicationViewModelProvider.overrideWith(
                (ref) => _FixedAppViewModel(appRepo, appData),
              ),
            ],
            child: const MaterialApp(home: DocumentsScreen()),
          ),
        );
        await tester.pump();
      }

      // Case A: Missing profile KYC
      await pumpDocs('case-a', GovernmentIdProfile.empty(), _buildAppData());
      expect(find.text('Complete your KYC'), findsWidgets);
      expect(find.text('Add KYC'), findsOneWidget);

      // Case B: Profile KYC Pending Review
      await pumpDocs('case-b',
          _buildProfile(verificationState: 'PENDING_REVIEW'), _buildAppData());
      expect(find.text('KYC FOUND IN YOUR PROFILE'), findsOneWidget);
      expect(find.text('Use This KYC for My Application'), findsOneWidget);

      // Case B2: Profile KYC Under Review
      await pumpDocs('case-b2',
          _buildProfile(verificationState: 'UNDER_REVIEW'), _buildAppData());
      expect(find.text('YOUR KYC IS CURRENTLY UNDER REVIEW'), findsOneWidget);

      // Case C: Profile KYC Rejected
      await pumpDocs(
        'case-c',
        _buildProfile(
            verificationState: 'REJECTED', reviewNotes: 'Expired card'),
        _buildAppData(),
      );
      expect(find.text('KYC NOT APPROVED'), findsOneWidget);
      expect(find.text('Update Your KYC'), findsOneWidget);

      // Case D: Profile KYC Verified
      await pumpDocs(
        'case-d',
        _buildProfile(verificationState: 'VERIFIED', versionNumber: 3),
        _buildAppData(),
      );
      expect(find.text('KYC VERIFIED IN YOUR PROFILE'), findsOneWidget);
      expect(find.text('Use Verified KYC'), findsOneWidget);
    });

    testWidgets(
        '4-screen KYC flow navigates IdentityProfileFormScreen, KycStatusScreen, KycViewScreen, and KycImageViewerScreen',
        (tester) async {
      final idRepo = MockIdentityProfileRepo();
      final pngBytes = Uint8List.fromList(const [
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]);

      when(
        () => idRepo.fetchPrivatePreviewBytes(
          versionId: any(named: 'versionId'),
          side: any(named: 'side'),
        ),
      ).thenAnswer((_) async => pngBytes);

      final verifiedProfile = _buildProfile(
        verificationState: 'VERIFIED',
        versionNumber: 2,
      );
      final editableProfile = _buildProfile(
        verificationState: 'ACTION_REQUIRED',
        versionNumber: 2,
        reviewNotes: 'Blurry corner',
      );

      // 1a. Submitted/Verified profile locks IdentityProfileFormScreen from editing.
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ProviderScope(
            key: const ValueKey('locked-verified-kyc'),
            overrides: [
              identityProfileRepositoryProvider.overrideWithValue(idRepo),
              identityProfileViewModelProvider.overrideWith(
                (ref) => _FixedIdentityViewModel(idRepo, verifiedProfile),
              ),
            ],
            child: const MaterialApp(home: IdentityProfileFormScreen()),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('KYC Verified'), findsOneWidget);
      expect(find.text('Back to Home'), findsOneWidget);
      expect(find.text('Submit New KYC Version'), findsNothing);

      // 1b. Editable Action-Required profile renders chips & organic upload slots.
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ProviderScope(
            key: const ValueKey('editable-kyc'),
            overrides: [
              identityProfileRepositoryProvider.overrideWithValue(idRepo),
              identityProfileViewModelProvider.overrideWith(
                (ref) => _FixedIdentityViewModel(idRepo, editableProfile),
              ),
            ],
            child: const MaterialApp(home: IdentityProfileFormScreen()),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Verify Your Identity'), findsOneWidget);
      expect(find.text('Select Document'), findsOneWidget);
      expect(find.text('Front Side *'), findsOneWidget);

      await tester.tap(find.text('Indian Passport'));
      await tester.pump();

      // 2. Status Screen -> 3. View Screen -> 4. Full-Screen Image Viewer
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ProviderScope(
            key: const ValueKey('status-verified-kyc'),
            overrides: [
              identityProfileRepositoryProvider.overrideWithValue(idRepo),
              identityProfileViewModelProvider.overrideWith(
                (ref) => _FixedIdentityViewModel(idRepo, verifiedProfile),
              ),
            ],
            child: const MaterialApp(home: KycStatusScreen()),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Verification Complete'), findsOneWidget);
      expect(find.text('Update KYC Document'), findsNothing);
      expect(find.text('Back to Home'), findsOneWidget);

      // Tapping the verified emblem celebrates milestone completion.
      await tester.tap(find.byIcon(Icons.verified_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(MkCelebrationDialog), findsOneWidget);
      expect(find.text('KYC Complete!'), findsOneWidget);
      await tester.tap(find.text('Wonderful!'));
      await tester.pumpAndSettle();
      expect(find.byType(MkCelebrationDialog), findsNothing);

      await tester.tap(find.text('View Submitted Documents'));
      await tester.pumpAndSettle();
      expect(find.text('KYC Details'), findsOneWidget);
      expect(find.text('Update KYC Document'), findsNothing);
      expect(find.text('Uploaded Images'), findsOneWidget);
      expect(find.text('Front Side'), findsOneWidget);
      expect(find.text('Back Side'), findsOneWidget);

      await tester.tap(find.text('Front Side'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Uploaded Images'), findsOneWidget);
    });
  });
}
