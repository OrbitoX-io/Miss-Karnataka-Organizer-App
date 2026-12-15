import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:miss_karnataka_contestant/app/router/route_paths.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_pastel_dialogs.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/errors/api_error.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/screens/my_journey_screen.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/view_models/home_view_model.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/models/identity_profile_models.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/repositories/identity_profile_repository.dart';
import 'package:miss_karnataka_contestant/features/profile/data/repositories/account_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MemStorage implements SecureStoragePort {
  final Map<String, String> data = {};
  @override
  Future<void> delete(String key) async => data.remove(key);
  @override
  Future<void> deleteAll() async => data.clear();
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

class _MockPublicRepo extends Mock implements PublicDiscoveryRepository {}

class _MockAppRepo extends Mock implements ApplicationRepository {}

class _MockAccountRepo extends Mock implements AccountRepository {}

class _MockIdRepo extends Mock implements IdentityProfileRepository {}

class _MockAuthGateway extends Mock implements AuthGateway {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  const paidEdition = EditionSummary(
    id: 'evt-1',
    title: 'Miss Karnataka 2027',
    editionLabel: '2027 Edition',
    publicSlug: 'miss-karnataka-2027',
    state: 'REGISTRATION_OPEN',
    timezone: 'Asia/Kolkata',
    activeFee: EditionFeeSummary(
      id: 'fee-1',
      versionNumber: 1,
      baseAmountPaise: 250000,
      taxAmountPaise: 45000,
      totalAmountPaise: 295000,
      currency: 'INR',
      taxTreatment: 'GST_18',
    ),
  );

  const freeEdition = EditionSummary(
    id: 'evt-2',
    title: 'Miss Karnataka Heritage',
    editionLabel: 'Free Edition',
    publicSlug: 'mk-heritage',
    state: 'REGISTRATION_OPEN',
    timezone: 'Asia/Kolkata',
    activeFee: EditionFeeSummary(
      id: 'fee-2',
      versionNumber: 1,
      baseAmountPaise: 0,
      taxAmountPaise: 0,
      totalAmountPaise: 0,
      currency: 'INR',
      taxTreatment: 'NO_GST',
    ),
  );

  final rules = EligibilityRules(
    id: 'rule-1',
    eventId: 'evt-1',
    versionNumber: 1,
    ageMinYears: 18,
    ageMaxYears: 27,
    ageCutoffDate: DateTime.utc(2027, 1, 1),
    minHeightCm: 160,
    nationalityCategories: const ['INDIAN_CITIZEN'],
    maritalStatusRule: 'UNMARRIED',
    karnatakaRule: 'BIRTH',
    requiredDeclarations: const ['DECL_TRUE'],
    requiredDocumentTypes: const ['AADHAAR'],
    rulesTextVersion: 'v2027.1',
  );

  List<ApplicationAssetModel> readyPortfolioAndId() => const [
        ApplicationAssetModel(
          id: 'a1',
          slot: AssetSlotType.closeUp,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
        ApplicationAssetModel(
          id: 'a2',
          slot: AssetSlotType.midLength,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
        ApplicationAssetModel(
          id: 'a3',
          slot: AssetSlotType.fullLength,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
        ApplicationAssetModel(
          id: 'a4',
          slot: AssetSlotType.noMakeup,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
        ApplicationAssetModel(
          id: 'a5',
          slot: AssetSlotType.identityDocument,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
      ];

  late _MockPublicRepo publicRepo;
  late _MockAppRepo appRepo;
  late _MockAccountRepo accountRepo;
  late _MockIdRepo idRepo;
  late _MockAuthGateway gateway;
  late SecureStorageService storage;

  setUp(() {
    publicRepo = _MockPublicRepo();
    appRepo = _MockAppRepo();
    accountRepo = _MockAccountRepo();
    idRepo = _MockIdRepo();
    gateway = _MockAuthGateway();
    storage = SecureStorageService(_MemStorage());

    when(() => gateway.isFirebaseAvailable).thenReturn(false);
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => null);
    when(() => idRepo.getIdentityProfile())
        .thenAnswer((_) async => GovernmentIdProfile.empty());
    when(() => publicRepo.listDistricts()).thenAnswer((_) async => const []);
    when(() => publicRepo.listFaqs()).thenAnswer((_) async => const []);
    when(() => publicRepo.listWinners(any())).thenAnswer((_) async => const []);
  });

  void stubHomeEdition(EditionSummary? edition) {
    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => AppBootstrapData(activeEdition: edition),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => edition == null ? const [] : [edition]);
    if (edition != null) {
      when(() => publicRepo.getEventHome(edition.id)).thenAnswer(
        (_) async => EventHomeData(
          event: edition,
          sponsors: const [],
          upcomingSchedules: const [],
          announcements: const [],
        ),
      );
      when(() => appRepo.getEligibilityRules(edition.id))
          .thenAnswer((_) async => rules);
    }
  }

  Future<ProviderContainer> pumpJourney(
    WidgetTester tester, {
    required bool authenticated,
    EditionSummary? edition = paidEdition,
    List<String>? navigatedRoutes,
    Size? viewportSize,
    Object? eligibilityRulesError,
  }) async {
    stubHomeEdition(edition);
    if (edition != null && eligibilityRulesError != null) {
      when(() => appRepo.getEligibilityRules(edition.id))
          .thenThrow(eligibilityRulesError);
    }
    if (authenticated) {
      await storage.saveSession(
        token: 'jwt-valid',
        provider: 'FIREBASE',
        displayName: 'Ananya Rao',
      );
      when(() => gateway.getCurrentToken(forceRefresh: false))
          .thenAnswer((_) async => 'jwt-valid');
    } else {
      await storage.clearSession();
    }

    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        authGatewayProvider.overrideWithValue(gateway),
        publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
        applicationRepositoryProvider.overrideWithValue(appRepo),
        identityProfileRepositoryProvider.overrideWithValue(idRepo),
        accountRepositoryProvider.overrideWithValue(accountRepo),
      ],
    );

    if (edition != null) {
      await container
          .read(homeViewModelProvider.notifier)
          .load(preferredEventId: edition.id);
    } else {
      await container.read(homeViewModelProvider.notifier).load();
    }
    await container.read(authProvider.notifier).restoreSession();

    final router = GoRouter(
      initialLocation: RoutePaths.journey,
      routes: [
        GoRoute(
          path: RoutePaths.journey,
          builder: (_, __) => const MyJourneyScreen(),
        ),
        for (final path in [
          RoutePaths.home,
          RoutePaths.auth,
          RoutePaths.eligibility,
          RoutePaths.registration,
          RoutePaths.portfolio,
          RoutePaths.documents,
          RoutePaths.payment,
          RoutePaths.notifications,
        ])
          GoRoute(
            path: path,
            builder: (_, __) {
              navigatedRoutes?.add(path);
              return Scaffold(body: Text('DEST:$path'));
            },
          ),
      ],
    );

    if (viewportSize != null) {
      await tester.binding.setSurfaceSize(viewportSize);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MediaQuery(
          data: MediaQueryData(
            size: viewportSize ?? const Size(412, 892),
            disableAnimations: true,
          ),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
      '1 & 2. Guest and No Edition states route cleanly without fake progress',
      (tester) async {
    final routes = <String>[];
    final c1 = await pumpJourney(
      tester,
      authenticated: false,
      navigatedRoutes: routes,
    );
    expect(find.text('Your journey starts here.'), findsOneWidget);
    expect(find.text('Application checklist'), findsNothing);
    await tester.tap(find.text('Sign In / Register'));
    await tester.pumpAndSettle();
    expect(routes, contains(RoutePaths.auth));
    c1.dispose();

    final routes2 = <String>[];
    final c2 = await pumpJourney(
      tester,
      authenticated: true,
      edition: null,
      navigatedRoutes: routes2,
    );
    expect(find.text('Select an edition to begin.'), findsOneWidget);
    await tester.tap(find.text('Explore editions'));
    await tester.pumpAndSettle();
    expect(routes2, contains(RoutePaths.home));
    c2.dispose();
  });

  testWidgets(
      '3. No application shows eligibility criteria pills and navigates to /journey/eligibility',
      (tester) async {
    when(() => appRepo.getMyApplication(paidEdition.id)).thenThrow(
      const ApiError(code: ApiErrorCode.notFound, message: 'No application'),
    );
    final routes = <String>[];
    final c = await pumpJourney(
      tester,
      authenticated: true,
      navigatedRoutes: routes,
    );
    expect(find.text('Age 18–27 yrs'), findsOneWidget);
    expect(find.text('Min height 160 cm'), findsOneWidget);
    await tester.tap(find.text('Check Eligibility & Begin'));
    await tester.pumpAndSettle();
    expect(routes, contains(RoutePaths.eligibility));
    c.dispose();
  });

  testWidgets(
      '4 & 5. Incomplete draft -> /journey/registration; Ready draft -> lock confirm dialog -> /journey/payment',
      (tester) async {
    // Incomplete draft (eligibility done, profile incomplete)
    when(() => appRepo.getMyApplication(paidEdition.id)).thenAnswer(
      (_) async => const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        fullName: 'Ananya Rao',
        acceptedDeclarationCodes: {},
        assets: [],
      ),
    );
    when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
      (_) async => const ApplicationJourney(
        applicationId: 'app-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        nextAction: 'COMPLETE_DRAFT',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    final routes1 = <String>[];
    final c1 = await pumpJourney(
      tester,
      authenticated: true,
      navigatedRoutes: routes1,
    );
    expect(find.text('Complete personal details'), findsOneWidget);
    expect(find.text('4 steps left (1 of 5 complete).'), findsOneWidget);
    // Vertical demo timeline steps are directly visible; no Organizer Review card on Draft
    expect(find.text('1. Eligibility'), findsOneWidget);
    expect(find.text('2. Registration Details'), findsOneWidget);
    expect(find.text('Organizer review'), findsNothing);

    await tester.ensureVisible(find.text('Continue Registration'));
    await tester.tap(find.text('Continue Registration'));
    await tester.pumpAndSettle();
    expect(routes1, contains(RoutePaths.registration));
    c1.dispose();

    // Ready draft -> lock confirmation -> Payment route
    final readyApp = ApplicationModel(
      id: 'app-1',
      eventId: 'evt-1',
      applicationState: 'DRAFT',
      eligibilityState: 'PASSED',
      identityVerificationState: 'PENDING_REVIEW',
      reviewState: 'NOT_STARTED',
      fullName: 'Ananya Rao',
      dateOfBirth: '2002-05-14',
      heightCm: 168,
      birthDistrictId: 'd-1',
      nativeDistrictId: 'd-1',
      currentDistrictId: 'd-1',
      acceptedDeclarationCodes: const {'DECL_TRUE'},
      assets: readyPortfolioAndId(),
    );
    when(() => appRepo.getMyApplication(paidEdition.id))
        .thenAnswer((_) async => readyApp);
    when(() => appRepo.submitForPayment('evt-1', 'app-1')).thenAnswer(
      (_) async => ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'PAYMENT_REQUIRED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'NOT_STARTED',
        fullName: 'Ananya Rao',
        acceptedDeclarationCodes: const {'DECL_TRUE'},
        assets: readyPortfolioAndId(),
      ),
    );

    final routes2 = <String>[];
    final c2 = await pumpJourney(
      tester,
      authenticated: true,
      navigatedRoutes: routes2,
    );
    expect(find.text('Ready for submission'), findsOneWidget);
    expect(find.text('Organizer review'), findsNothing);
    await tester.ensureVisible(find.text('Lock & Proceed to Payment'));
    await tester.tap(find.text('Lock & Proceed to Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Lock Application for Payment?'), findsOneWidget);
    await tester.tap(find.text('Lock & Continue'));
    await tester.pumpAndSettle();
    expect(routes2, contains(RoutePaths.payment));
    c2.dispose();
  });

  testWidgets(
      '6, 7 & 8. Manual review, Paid Payment Required, and Free Edition direct submit',
      (tester) async {
    // Manual Eligibility Review
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'ELIGIBILITY_REVIEW_REQUIRED',
        eligibilityState: 'MANUAL_REVIEW',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        acceptedDeclarationCodes: {},
        assets: [],
      ),
    );
    when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
      (_) async => const ApplicationJourney(
        applicationId: 'app-1',
        applicationState: 'ELIGIBILITY_REVIEW_REQUIRED',
        eligibilityState: 'MANUAL_REVIEW',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        nextAction: 'WAIT',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    final c1 = await pumpJourney(tester, authenticated: true);
    expect(find.text('Eligibility under review'), findsOneWidget);
    expect(find.text('Lock & Proceed to Payment'), findsNothing);
    expect(find.text('Open Eligibility Check'), findsNothing);
    c1.dispose();

    // Paid Edition Payment Required
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'PAYMENT_REQUIRED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'NOT_STARTED',
        fullName: 'Ananya Rao',
        dateOfBirth: '2002-05-14',
        heightCm: 168,
        birthDistrictId: 'd-1',
        nativeDistrictId: 'd-1',
        currentDistrictId: 'd-1',
        acceptedDeclarationCodes: const {'DECL_TRUE'},
        assets: readyPortfolioAndId(),
      ),
    );
    final routesPay = <String>[];
    final c2 = await pumpJourney(
      tester,
      authenticated: true,
      navigatedRoutes: routesPay,
    );
    expect(find.text('Complete payment (₹2,950)'), findsOneWidget);
    await tester.ensureVisible(find.text('Pay Registration Fee (INR)'));
    await tester.tap(find.text('Pay Registration Fee (INR)'));
    await tester.pumpAndSettle();
    expect(routesPay, contains(RoutePaths.payment));
    c2.dispose();

    // Free Edition direct submission
    when(() => appRepo.getMyApplication('evt-2')).thenAnswer(
      (_) async => ApplicationModel(
        id: 'app-2',
        eventId: 'evt-2',
        applicationState: 'PAYMENT_REQUIRED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'NOT_STARTED',
        fullName: 'Ananya Rao',
        dateOfBirth: '2002-05-14',
        heightCm: 168,
        birthDistrictId: 'd-1',
        nativeDistrictId: 'd-1',
        currentDistrictId: 'd-1',
        acceptedDeclarationCodes: const {'DECL_TRUE'},
        assets: readyPortfolioAndId(),
      ),
    );
    when(() => appRepo.getJourney('evt-2', 'app-2')).thenAnswer(
      (_) async => const ApplicationJourney(
        applicationId: 'app-2',
        applicationState: 'PAYMENT_REQUIRED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'NOT_STARTED',
        nextAction: 'SUBMIT_FREE',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );
    when(() => appRepo.submitForPayment('evt-2', 'app-2')).thenAnswer(
      (_) async => ApplicationModel(
        id: 'app-2',
        eventId: 'evt-2',
        contestantCode: 'MK27-099',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'IN_REVIEW',
        fullName: 'Ananya Rao',
        acceptedDeclarationCodes: const {'DECL_TRUE'},
        assets: readyPortfolioAndId(),
      ),
    );
    final c3 = await pumpJourney(
      tester,
      authenticated: true,
      edition: freeEdition,
    );
    await tester.ensureVisible(find.text('Submit Application (Free)'));
    await tester.tap(find.text('Submit Application (Free)'));
    await tester.pumpAndSettle();
    verify(() => appRepo.submitForPayment('evt-2', 'app-2')).called(1);
    expect(find.byType(MkCelebrationDialog), findsOneWidget);
    expect(find.text('Application Submitted!'), findsOneWidget);
    expect(find.text('ENTRY · MK27-099'), findsOneWidget);
    await tester.tap(find.text('Track Journey'));
    await tester.pumpAndSettle();
    expect(find.byType(MkCelebrationDialog), findsNothing);
    expect(find.text('Application submitted'), findsOneWidget);
    expect(find.text('MK27-099'), findsOneWidget);
    c3.dispose();
  });

  testWidgets(
      '9 & 10. Submitted review summary + disclosure, Re-upload panel, Latest update & Alerts routing',
      (tester) async {
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        contestantCode: 'MK27-108',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'UNDER_REVIEW',
        reviewState: 'REUPLOAD_REQUESTED',
        fullName: 'Ananya Rao',
        dateOfBirth: '2002-05-14',
        heightCm: 168,
        birthDistrictId: 'd-1',
        nativeDistrictId: 'd-1',
        currentDistrictId: 'd-1',
        acceptedDeclarationCodes: const {'DECL_TRUE'},
        updatedAt: DateTime.utc(2026, 12, 10, 9),
        assets: const [
          ApplicationAssetModel(
            id: 'a1',
            slot: AssetSlotType.closeUp,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'REUPLOAD_REQUESTED',
            reviewFeedback: 'Please provide daylight lighting.',
          ),
          ApplicationAssetModel(
            id: 'a2',
            slot: AssetSlotType.identityDocument,
            state: 'AVAILABLE_FOR_REVIEW',
            reviewState: 'REUPLOAD_REQUESTED',
            reviewFeedback: 'Upload back side clearly.',
          ),
        ],
      ),
    );
    when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
      (_) async => ApplicationJourney(
        applicationId: 'app-1',
        contestantCode: 'MK27-108',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'UNDER_REVIEW',
        reviewState: 'REUPLOAD_REQUESTED',
        nextAction: 'REUPLOAD_FLAGGED_MEDIA',
        assets: const [],
        timeline: [
          TimelineMilestone(
            id: 't-2',
            dimension: 'REVIEW',
            toState: 'REUPLOAD_REQUESTED',
            publicMessage: 'CLOSE_UP requires daylight retake.',
            createdAt: DateTime.utc(2026, 12, 10, 8, 0, 10),
          ),
          TimelineMilestone(
            id: 't-1',
            dimension: 'APPLICATION',
            toState: 'SUBMITTED',
            publicMessage: 'Application submitted to edition.',
            createdAt: DateTime.utc(2026, 12, 9, 10),
          ),
        ],
        notifications: const [],
      ),
    );

    final routes = <String>[];
    final c = await pumpJourney(
      tester,
      authenticated: true,
      navigatedRoutes: routes,
    );
    expect(find.text('A reviewer requested an update'), findsOneWidget);
    expect(find.text('Please provide daylight lighting.'), findsWidgets);
    expect(find.text('Upload back side clearly.'), findsOneWidget);
    expect(find.text('Organizer review'), findsOneWidget);
    expect(find.text('1 of 5 stages complete'), findsOneWidget);
    expect(find.text('Next: Portfolio Review (4 Photos)'), findsOneWidget);
    // Review details timeline is collapsed by default
    expect(find.text('KYC Verification'), findsNothing);

    // Expanding View review details reveals all 5 review stages
    await tester.ensureVisible(find.text('View review details'));
    await tester.tap(find.text('View review details'));
    await tester.pumpAndSettle();
    expect(find.text('Hide review details'), findsOneWidget);
    expect(find.text('KYC Verification'), findsOneWidget);
    expect(find.text('Selection & Final Outcome'), findsOneWidget);

    // Submission Details bento grid displays strictly real data for submitted state
    expect(find.text('Submission Details'), findsOneWidget);
    expect(find.text('Application & Rules'), findsOneWidget);
    await tester.ensureVisible(find.text('Application & Rules'));
    await tester.tap(find.text('Application & Rules'));
    await tester.pumpAndSettle();
    expect(find.text('MK27-108'), findsWidgets);
    expect(find.text('18–27 years'), findsOneWidget);
    expect(find.text('160 cm'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Tapping a review stage opens the interactive stage detail bottom sheet
    await tester.ensureVisible(find.text('KYC Verification'));
    await tester.tap(find.text('KYC Verification'));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Latest update shows only the most recent event + View all updates
    expect(find.text('LATEST UPDATE'), findsOneWidget);
    expect(find.text('Close-up Portrait Re-Upload Requested'), findsOneWidget);
    expect(find.text('Application submitted to edition.'), findsNothing);

    // Tapping the Latest Update entry opens the Verification Timeline sheet
    await tester.ensureVisible(find.text('Close-up Portrait Re-Upload Requested'));
    await tester.tap(find.text('Close-up Portrait Re-Upload Requested'));
    await tester.pumpAndSettle();
    expect(find.text('Verification Timeline'), findsOneWidget);
    expect(find.text('Open Alerts Center'), findsOneWidget);
    await tester.tap(find.text('Open Alerts Center'));
    await tester.pumpAndSettle();
    expect(routes, contains(RoutePaths.notifications));
    c.dispose();
  });

  testWidgets('11 & 12. Withdrawn state & Recoverable error state',
      (tester) async {
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'WITHDRAWN',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'NOT_STARTED',
        fullName: 'Ananya Rao',
        acceptedDeclarationCodes: {},
        assets: [],
      ),
    );
    when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
      (_) async => const ApplicationJourney(
        applicationId: 'app-1',
        applicationState: 'WITHDRAWN',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'NOT_STARTED',
        nextAction: 'NONE',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    final c1 = await pumpJourney(tester, authenticated: true);
    expect(find.text('Application withdrawn'), findsOneWidget);
    expect(find.text('Withdraw'), findsNothing);
    expect(find.text('Lock & Proceed to Payment'), findsNothing);
    c1.dispose();

    // Error state
    final c2 = await pumpJourney(
      tester,
      authenticated: true,
      eligibilityRulesError: const ApiError(
        code: ApiErrorCode.networkUnavailable,
        message: 'Connection unavailable',
        requestId: 'req-404',
      ),
    );
    expect(find.text('Could Not Load Journey'), findsOneWidget);
    expect(find.text('Reference: req-404'), findsOneWidget);
    c2.dispose();
  });

  testWidgets(
      '13. Responsive viewport goldens (320px, 412px, 480px) on Submitted state with zero overflow',
      (tester) async {
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        contestantCode: 'MK27-A98C2D',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'IN_REVIEW',
        fullName: 'Ananya Rao',
        dateOfBirth: '2002-05-14',
        heightCm: 168,
        birthDistrictId: 'd-1',
        nativeDistrictId: 'd-1',
        currentDistrictId: 'd-1',
        acceptedDeclarationCodes: const {'DECL_TRUE'},
        updatedAt: DateTime.utc(2026, 12, 10, 9),
        assets: readyPortfolioAndId()
            .map(
              (a) => ApplicationAssetModel(
                id: a.id,
                slot: a.slot,
                state: 'AVAILABLE_FOR_REVIEW',
                reviewState: 'APPROVED',
              ),
            )
            .toList(),
      ),
    );
    when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
      (_) async => ApplicationJourney(
        applicationId: 'app-1',
        contestantCode: 'MK27-A98C2D',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'IN_REVIEW',
        nextAction: 'TRACK_REVIEW',
        assets: const [],
        timeline: [
          TimelineMilestone(
            id: 't-2',
            dimension: 'REVIEW',
            toState: 'APPROVED',
            publicMessage: 'All 4 portfolio photos approved for verification.',
            createdAt: DateTime.utc(2026, 12, 10, 11, 30),
          ),
          TimelineMilestone(
            id: 't-1',
            dimension: 'APPLICATION',
            toState: 'SUBMITTED',
            publicMessage: 'Application submitted.',
            createdAt: DateTime.utc(2026, 12, 9, 10),
          ),
        ],
        notifications: const [],
      ),
    );

    final viewports = <(String, Size)>[
      ('small', const Size(320, 720)),
      ('standard', const Size(412, 892)),
      ('large', const Size(480, 960)),
    ];

    for (final (label, size) in viewports) {
      final c = await pumpJourney(
        tester,
        authenticated: true,
        viewportSize: size,
      );
      expect(tester.takeException(), isNull, reason: 'No overflow on $label');
      await expectLater(
        find.byType(MyJourneyScreen),
        matchesGoldenFile('goldens/my_journey_$label.png'),
      );
      c.dispose();
    }
    await tester.binding.setSurfaceSize(null);
  });
}
