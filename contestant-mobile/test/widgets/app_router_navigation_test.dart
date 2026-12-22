import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/app/router/app_router.dart';
import 'package:miss_karnataka_contestant/app/router/route_paths.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/registration_models.dart';
import 'package:miss_karnataka_contestant/core/authentication/registration_repository.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_bottom_nav.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/errors/api_error.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/models/identity_profile_models.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/repositories/identity_profile_repository.dart';
import 'package:miss_karnataka_contestant/features/profile/data/models/account_models.dart';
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

class _MockIdentityRepo extends Mock implements IdentityProfileRepository {}

class _MockAuthGateway extends Mock implements AuthGateway {}

class _MockBio extends Mock implements BiometricService {}

class _MockRegRepo extends Mock implements RegistrationRepository {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  const edition = EditionSummary(
    id: 'evt-1',
    title: 'Miss Karnataka 2027',
    editionLabel: '2027 Edition',
    publicSlug: 'miss-karnataka-2027',
    state: 'REGISTRATION_OPEN',
    timezone: 'Asia/Kolkata',
    activeFee: EditionFeeSummary(
      id: 'fee-1',
      versionNumber: 1,
      baseAmountPaise: 0,
      taxAmountPaise: 0,
      totalAmountPaise: 0,
      currency: 'INR',
      taxTreatment: 'NO_GST',
    ),
  );

  final schedule = ScheduleItem(
    id: 'sch-1',
    eventId: 'evt-1',
    title: 'Bengaluru Regional Auditions',
    scheduleType: 'AUDITION',
    startsAt: DateTime.utc(2027, 3, 15, 4, 0),
    endsAt: DateTime.utc(2027, 3, 15, 12, 0),
    venueDetails: 'Bengaluru Palace Grounds',
  );

  final rules = EligibilityRules(
    id: 'rule-1',
    eventId: 'evt-1',
    versionNumber: 1,
    ageMinYears: 18,
    ageMaxYears: 27,
    ageCutoffDate: DateTime.utc(2027, 6, 1),
    minHeightCm: 162,
    nationalityCategories: const ['INDIAN_CITIZEN'],
    maritalStatusRule: 'UNMARRIED',
    karnatakaRule: 'BIRTH',
    requiredDeclarations: const [],
    requiredDocumentTypes: const ['AADHAAR'],
    rulesTextVersion: 'v2027.1',
  );

  const application = ApplicationModel(
    id: 'app-1',
    eventId: 'evt-1',
    applicationState: 'DRAFT',
    eligibilityState: 'PASSED',
    identityVerificationState: 'VERIFIED',
    reviewState: 'NOT_STARTED',
    fullName: 'Ananya Rao',
    dateOfBirth: '2002-05-14',
    heightCm: 168,
    birthDistrictId: 'd-1',
    nativeDistrictId: 'd-1',
    currentDistrictId: 'd-1',
    acceptedDeclarationCodes: {'DECL_TRUE'},
    contestantCode: 'MK27-001',
    assets: [],
  );

  final verifiedIdentity = GovernmentIdProfile(
    exists: true,
    verificationState: 'VERIFIED',
    currentVersionId: 'ver-1',
    documentType: 'AADHAAR',
    maskedIdNumber: 'XXXX-XXXX-4321',
    verifiedAt: DateTime.utc(2026, 12, 12),
    supportedDocumentTypes: IdentityDocumentTypeSpec.defaults,
    currentVersion: IdentityVersionSummary(
      id: 'ver-1',
      versionNumber: 1,
      documentType: 'AADHAAR',
      maskedIdNumber: 'XXXX-XXXX-4321',
      frontMimeType: 'image/png',
      frontSizeBytes: 128,
      frontValidationState: 'PASSED',
      verificationState: 'VERIFIED',
      createdAt: DateTime.utc(2026, 12, 11),
      hasBackSide: true,
      isCurrent: true,
    ),
    versions: [
      IdentityVersionSummary(
        id: 'ver-1',
        versionNumber: 1,
        documentType: 'AADHAAR',
        maskedIdNumber: 'XXXX-XXXX-4321',
        frontMimeType: 'image/png',
        frontSizeBytes: 128,
        frontValidationState: 'PASSED',
        verificationState: 'VERIFIED',
        createdAt: DateTime.utc(2026, 12, 11),
        hasBackSide: true,
        isCurrent: true,
      ),
    ],
  );

  const account = ContestantAccount(
    id: 'usr-1',
    externalAuthProvider: 'FIREBASE',
    displayName: 'Ananya Rao',
    phoneNumber: '+919900112233',
    phoneVerified: true,
    email: 'ananya@example.com',
    emailVerified: true,
    accountState: 'ACTIVE',
    consents: [],
  );

  Widget buildApp(ProviderContainer container) {
    final router = container.read(appRouterProvider);
    return UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
  }

  ProviderContainer createContainer({
    required SecureStorageService storage,
    required _MockPublicRepo publicRepo,
    required _MockAppRepo appRepo,
    required _MockAccountRepo accountRepo,
    required _MockIdentityRepo idRepo,
    required _MockAuthGateway gateway,
    required _MockBio bio,
    String? initialToken,
  }) {
    when(() => gateway.isFirebaseAvailable).thenReturn(false);
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.getCurrentToken(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => initialToken);
    when(() => bio.isSupported()).thenAnswer((_) async => false);

    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => const AppBootstrapData(activeEdition: edition),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => [edition]);
    when(() => publicRepo.getEventHome(edition.id)).thenAnswer(
      (_) async => EventHomeData(
        event: edition,
        sponsors: const [],
        upcomingSchedules: [schedule],
        announcements: const [],
      ),
    );
    when(() => publicRepo.listWinners(edition.id))
        .thenAnswer((_) async => const []);
    when(() => publicRepo.listDistricts()).thenAnswer((_) async => const [
          DistrictItem(
            id: 'd-1',
            code: 'BLR',
            name: 'Bengaluru Urban',
            isKarnataka: true,
          ),
        ]);
    when(() => publicRepo.listFaqs()).thenAnswer((_) async => const []);
    when(() => publicRepo.publicMediaUrl(any()))
        .thenReturn('http://localhost:3000/api/v1/public/media/x/content');
    when(() => publicRepo.listSchedules(edition.id))
        .thenAnswer((_) async => [schedule]);
    when(() => publicRepo.getScheduleDetail(edition.id, schedule.id))
        .thenAnswer((_) async => schedule);
    when(() => publicRepo.getBroadcast(edition.id))
        .thenAnswer((_) async => null);
    when(() => publicRepo.listVideos(edition.id))
        .thenAnswer((_) async => const []);

    when(() => appRepo.getEligibilityRules(edition.id))
        .thenAnswer((_) async => rules);
    when(() => appRepo.getMyApplication(edition.id))
        .thenAnswer((_) async => application);
    when(() => appRepo.getJourney(edition.id, application.id)).thenAnswer(
      (_) async => const ApplicationJourney(
        applicationId: 'app-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'NOT_STARTED',
        nextAction: 'COMPLETE_DRAFT_AND_UPLOADS',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    when(() => accountRepo.getMe()).thenAnswer((_) async => account);
    when(() => accountRepo.listPrivacyRequests())
        .thenAnswer((_) async => const []);

    final pngBytes = Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);
    when(() => idRepo.getIdentityProfile())
        .thenAnswer((_) async => verifiedIdentity);
    when(
      () => idRepo.fetchPrivatePreviewBytes(
        versionId: any(named: 'versionId'),
        side: any(named: 'side'),
      ),
    ).thenAnswer((_) async => pngBytes);

    final regRepo = _MockRegRepo();
    when(() => regRepo.getAuthStatus()).thenAnswer(
      (_) async => const AuthStatusSnapshot(
        id: 'u-1',
        displayName: 'Ananya Rao',
        email: 'ananya@example.com',
        emailVerified: true,
        phoneNumber: '+919876543210',
        phoneVerified: true,
        accountState: 'ACTIVE',
        providers: ['password', 'phone'],
        requiresPhoneVerification: false,
        onboardingComplete: true,
      ),
    );

    return ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        authGatewayProvider.overrideWithValue(gateway),
        biometricServiceProvider.overrideWithValue(bio),
        registrationRepositoryProvider.overrideWithValue(regRepo),
        publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
        applicationRepositoryProvider.overrideWithValue(appRepo),
        accountRepositoryProvider.overrideWithValue(accountRepo),
        identityProfileRepositoryProvider.overrideWithValue(idRepo),
      ],
    );
  }

  testWidgets(
      'AppRouter shows bottom navbar for loaded guest tabs and handles protected redirects',
      (tester) async {
    final storage = SecureStorageService(_MemStorage());
    await storage.setOnboardingSeen();
    final publicRepo = _MockPublicRepo();
    final container = createContainer(
      storage: storage,
      publicRepo: publicRepo,
      appRepo: _MockAppRepo(),
      accountRepo: _MockAccountRepo(),
      idRepo: _MockIdentityRepo(),
      gateway: _MockAuthGateway(),
      bio: _MockBio(),
    );
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(buildApp(container));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Miss Karnataka'), findsOneWidget);
    // 1. Bottom navigation bar is shown once Home loads content, even for guests.
    expect(find.byType(MkFloatingBottomNav), findsOneWidget);

    // 2. Tapping Header Sign-in/Profile button opens Auth cleanly.
    await tester.tap(find.byTooltip('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME BACK'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Miss Karnataka'), findsOneWidget);

    // 3. Direct /profile guest access shows bottom navbar & lets guest switch back to Home.
    router.go(RoutePaths.profile);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to manage your contestant profile'), findsOneWidget);
    expect(find.byType(MkFloatingBottomNav), findsOneWidget);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Miss Karnataka'), findsOneWidget);

    // 4. Protected route redirects guest cleanly to Auth, and Back recovers Home.
    router.go(RoutePaths.eligibility);
    await tester.pumpAndSettle();
    expect(find.text('WELCOME BACK'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Miss Karnataka'), findsOneWidget);

    // 5. Unknown route renders Page Not Found with Return Home button.
    router.go('/unknown-route');
    await tester.pumpAndSettle();
    expect(find.text('Page Not Found'), findsOneWidget);
    await tester.tap(find.text('Return Home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Miss Karnataka'), findsOneWidget);
  });

  testWidgets(
      'AppRouter Home error view opens dedicated Errors & Issues diagnostics screen without bottom navbar',
      (tester) async {
    final storage = SecureStorageService(_MemStorage());
    await storage.setOnboardingSeen();
    final publicRepo = _MockPublicRepo();
    final container = createContainer(
      storage: storage,
      publicRepo: publicRepo,
      appRepo: _MockAppRepo(),
      accountRepo: _MockAccountRepo(),
      idRepo: _MockIdentityRepo(),
      gateway: _MockAuthGateway(),
      bio: _MockBio(),
    );
    addTearDown(container.dispose);

    when(() => publicRepo.getBootstrap()).thenThrow(
      const ApiError(
        code: ApiErrorCode.appCheckFailed,
        message: 'Valid Firebase App Check token is required.',
        requestId: 'mob_err_123',
      ),
    );

    await tester.pumpWidget(buildApp(container));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Could Not Load Editions'), findsOneWidget);
    expect(find.byType(MkFloatingBottomNav), findsNothing);
    expect(find.text('View Errors & Issues'), findsOneWidget);

    await tester.tap(find.text('View Errors & Issues'));
    await tester.pumpAndSettle();
    expect(find.text('Errors & Issues'), findsOneWidget);
    expect(find.text('Check Live Server'), findsOneWidget);
    expect(find.text('Firebase Core'), findsOneWidget);
  });

  testWidgets(
      'AppRouter authenticated flow shows bottom navbar across all 5 tabs, Profile sub-screens, and KYC stack',
      (tester) async {
    final storage = SecureStorageService(_MemStorage());
    await storage.setOnboardingSeen();
    await storage.saveSession(
      token: 'valid-jwt',
      displayName: 'Ananya Rao',
      phoneNumber: '+919900112233',
      provider: 'FIREBASE',
    );
    final container = createContainer(
      storage: storage,
      publicRepo: _MockPublicRepo(),
      appRepo: _MockAppRepo(),
      accountRepo: _MockAccountRepo(),
      idRepo: _MockIdentityRepo(),
      gateway: _MockAuthGateway(),
      bio: _MockBio(),
      initialToken: 'valid-jwt',
    );
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).restoreSession();
    final router = container.read(appRouterProvider);
    await tester.pumpWidget(buildApp(container));
    await tester.pump(const Duration(seconds: 1));
    router.go(RoutePaths.home);
    await tester.pumpAndSettle();

    expect(find.byType(MkFloatingBottomNav), findsOneWidget);

    // 1. Switch across Events & Alerts tabs via bottom navbar, then pop back to Home.
    await tester.tap(find.byTooltip('Events').last);
    await tester.pumpAndSettle();
    expect(find.text('Events & Auditions'), findsOneWidget);
    await tester.tap(find.text('Bengaluru Regional Auditions'));
    await tester.pumpAndSettle();
    expect(find.text('About this session'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('About this session'), findsNothing);

    await tester.tap(find.byTooltip('Videos').last);
    await tester.pumpAndSettle();
    expect(find.text('Explore Videos'), findsOneWidget);
    // Alerts bell / NotificationsScreen pushes cleanly over rootNavigator with Back support.
    router.push(RoutePaths.notifications);
    await tester.pumpAndSettle();
    expect(find.text('THE LATEST'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    expect(find.text('Explore Videos'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Ananya'), findsWidgets);

    // 2. Navigate to Profile tab & open Personal Details, Security, and Settings -> Diagnostics.
    await tester.tap(find.byTooltip('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Ananya Rao'), findsOneWidget);

    // 3. Open Personal Details full-screen page & pop back via AppBar.
    await tester.tap(find.text('Personal Details'));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);

    // 4. Open Security full-screen page & pop back.
    await tester.tap(find.text('Security'));
    await tester.pumpAndSettle();
    expect(find.text('Biometric App Lock'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // 5. Open KYC Status sheet -> View Submitted Documents sheet; verified KYC hides Update KYC.
    router.push(RoutePaths.kycStatus);
    await tester.pumpAndSettle();
    expect(find.text('Verification Complete'), findsOneWidget);
    expect(find.text('Update KYC Document'), findsNothing);
    expect(find.text('Back to Home'), findsOneWidget);

    await tester.tap(find.text('View Submitted Documents'));
    await tester.pumpAndSettle();
    expect(find.text('KYC Details'), findsOneWidget);
    expect(find.text('Update KYC Document'), findsNothing);

    // Direct navigation to IdentityProfileFormScreen when Verified shows locked view.
    router.push(RoutePaths.governmentIdProfile);
    await tester.pumpAndSettle();
    expect(find.text('KYC Verified'), findsOneWidget);
    expect(find.text('Submit New KYC Version'), findsNothing);

    // Pop back from locked IdentityProfileFormScreen -> KycViewScreen sheet -> KycStatusScreen sheet -> Profile.
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    expect(find.text('KYC Details'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Verification Complete'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
  });

  testWidgets(
      'Dismissing bottom sheets inside StatefulShellBranch switches tabs without popping GoRouter empty',
      (tester) async {
    final storage = SecureStorageService(_MemStorage());
    await storage.setOnboardingSeen();
    await storage.saveSession(
      token: 'valid-jwt',
      displayName: 'Ananya Rao',
      phoneNumber: '+919900112233',
      provider: 'FIREBASE',
    );
    final appRepo = _MockAppRepo();
    final container = createContainer(
      storage: storage,
      publicRepo: _MockPublicRepo(),
      appRepo: appRepo,
      accountRepo: _MockAccountRepo(),
      idRepo: _MockIdentityRepo(),
      gateway: _MockAuthGateway(),
      bio: _MockBio(),
      initialToken: 'valid-jwt',
    );
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).restoreSession();

    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        contestantCode: 'MK27-001',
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
        acceptedDeclarationCodes: {'DECL_TRUE'},
        assets: [],
      ),
    );
    when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
      (_) async => const ApplicationJourney(
        applicationId: 'app-1',
        contestantCode: 'MK27-001',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'IN_REVIEW',
        nextAction: 'WAIT_FOR_REVIEW',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(buildApp(container));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    router.go(RoutePaths.journey);
    await tester.pumpAndSettle();

    // Open Selection & Final Outcome sheet inside the StatefulShellBranch.
    await tester.ensureVisible(find.text('Selection Round'));
    await tester.tap(find.text('Selection Round'));
    await tester.pumpAndSettle();
    expect(find.text('Explore Event Schedule'), findsOneWidget);

    // Must close rootNavigator sheet cleanly and switch to Events without popping /journey stack.
    await tester.tap(find.text('Explore Event Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('Events & Auditions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Profile and Settings load cleanly after guest creates account without getting stuck in loading',
      (tester) async {
    final storage = SecureStorageService(_MemStorage());
    await storage.setOnboardingSeen();
    final gateway = _MockAuthGateway();
    final accountRepo = _MockAccountRepo();
    final container = createContainer(
      storage: storage,
      publicRepo: _MockPublicRepo(),
      appRepo: _MockAppRepo(),
      accountRepo: accountRepo,
      idRepo: _MockIdentityRepo(),
      gateway: gateway,
      bio: _MockBio(),
    );
    addTearDown(container.dispose);

    when(
      () => gateway.signInWithEmailPassword(
        email: 'ananya@example.com',
        password: 'password123',
        createAccount: true,
        displayName: 'Ananya Rao',
      ),
    ).thenAnswer(
      (_) async => const AuthResult(
        token: 'new-jwt-token',
        provider: 'FIREBASE',
        displayName: 'Ananya Rao',
        email: 'ananya@example.com',
      ),
    );

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(buildApp(container));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Visit Profile while unauthenticated (already mounted in IndexedStack).
    router.go(RoutePaths.profile);
    await tester.pumpAndSettle();
    expect(find.text('Sign In / Register'), findsOneWidget);

    // User creates a new account while app shell stays alive.
    await container.read(authProvider.notifier).signInWithEmail(
          email: 'ananya@example.com',
          password: 'password123',
          createAccount: true,
          displayName: 'Ananya Rao',
        );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Ananya Rao'), findsOneWidget);

    // Open App Settings & Personal Details cleanly without loading lockup.
    await tester.tap(find.byTooltip('App Settings'));
    await tester.pumpAndSettle();
    expect(find.text('App Language'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Personal Details'));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
  });
}
