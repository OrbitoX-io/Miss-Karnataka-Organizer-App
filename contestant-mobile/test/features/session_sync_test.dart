import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/app/app.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/state/async_state.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/screens/my_journey_screen.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/view_models/application_view_model.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/view_models/home_view_model.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/models/identity_profile_models.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/data/repositories/identity_profile_repository.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/view_models/identity_profile_view_model.dart';
import 'package:miss_karnataka_contestant/features/notifications/presentation/view_models/notifications_view_model.dart';
import 'package:miss_karnataka_contestant/features/payments/data/repositories/payments_repository.dart';
import 'package:miss_karnataka_contestant/features/payments/data/services/razorpay_checkout_service.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';
import 'package:miss_karnataka_contestant/features/profile/data/models/account_models.dart';
import 'package:miss_karnataka_contestant/features/profile/data/repositories/account_repository.dart';
import 'package:miss_karnataka_contestant/features/profile/presentation/view_models/profile_view_model.dart';
import 'package:miss_karnataka_contestant/features/videos/presentation/providers/videos_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MemStorage implements SecureStoragePort {
  final Map<String, String> _map = {};

  @override
  Future<void> delete(String key) async => _map.remove(key);

  @override
  Future<void> deleteAll() async => _map.clear();

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;
}

class _MockPublicRepo extends Mock implements PublicDiscoveryRepository {}

class _MockAppRepo extends Mock implements ApplicationRepository {}

class _MockAccountRepo extends Mock implements AccountRepository {}

class _MockIdentityRepo extends Mock implements IdentityProfileRepository {}

class _MockAuthGateway extends Mock implements AuthGateway {}

class _MockBiometrics extends Mock implements BiometricService {}

class _MockMediaRepo extends Mock implements MediaRepository {}

class _MockPaymentsRepo extends Mock implements PaymentsRepository {}

class _MockCheckoutPort extends Mock implements PaymentCheckoutPort {}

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

  const userAApp = ApplicationModel(
    id: 'app-a',
    eventId: 'evt-1',
    contestantCode: 'MK27-USERA',
    applicationState: 'DRAFT',
    eligibilityState: 'PASSED',
    identityVerificationState: 'NOT_UPLOADED',
    reviewState: 'NOT_STARTED',
    fullName: 'Ananya Rao',
    preferredDisplayName: 'Ananya Rao',
    acceptedDeclarationCodes: {'DECL_TRUE'},
    assets: [],
  );

  const userBApp = ApplicationModel(
    id: 'app-b',
    eventId: 'evt-1',
    contestantCode: 'MK27-USERB',
    applicationState: 'SUBMITTED',
    eligibilityState: 'PASSED',
    identityVerificationState: 'VERIFIED',
    reviewState: 'APPROVED',
    fullName: 'Kavya Sharma',
    preferredDisplayName: 'Kavya Sharma',
    acceptedDeclarationCodes: {'DECL_TRUE'},
    assets: [],
  );

  final userBJourney = ApplicationJourney(
    applicationId: 'app-b',
    contestantCode: 'MK27-USERB',
    applicationState: 'SUBMITTED',
    eligibilityState: 'PASSED',
    identityVerificationState: 'VERIFIED',
    reviewState: 'APPROVED',
    nextAction: 'WAIT_FOR_RESULT',
    assets: const [],
    timeline: const [],
    notifications: [
      JourneyNotificationItem(
        notificationId: 'jn-b',
        campaignId: 'camp-1',
        title: 'Application Verified',
        body: 'Welcome Kavya! Your verification is complete.',
        channel: 'IN_APP',
        sentAt: DateTime.utc(2026, 12, 16, 10, 0),
        eventId: 'evt-1',
      ),
    ],
  );

  const userBAccount = ContestantAccount(
    id: 'usr-b',
    externalAuthProvider: 'FIREBASE',
    displayName: 'Kavya Sharma',
    email: 'kavya@example.com',
    emailVerified: true,
    phoneNumber: '+919999988888',
    phoneVerified: true,
    accountState: 'ACTIVE',
    consents: [],
  );

  final userBIdentity = GovernmentIdProfile(
    exists: true,
    verificationState: 'VERIFIED',
    currentVersionId: 'id-b',
    documentType: 'AADHAAR',
    maskedIdNumber: 'XXXX-XXXX-9988',
    versions: const [],
    supportedDocumentTypes: IdentityDocumentTypeSpec.defaults,
  );

  late _MockPublicRepo publicRepo;
  late _MockAppRepo appRepo;
  late _MockAccountRepo accountRepo;
  late _MockIdentityRepo idRepo;
  late _MockAuthGateway gateway;
  late _MockBiometrics biometrics;
  late _MockMediaRepo mediaRepo;
  late _MockPaymentsRepo paymentsRepo;
  late _MockCheckoutPort checkoutPort;
  late SecureStorageService storage;

  setUp(() {
    publicRepo = _MockPublicRepo();
    appRepo = _MockAppRepo();
    accountRepo = _MockAccountRepo();
    idRepo = _MockIdentityRepo();
    gateway = _MockAuthGateway();
    biometrics = _MockBiometrics();
    mediaRepo = _MockMediaRepo();
    paymentsRepo = _MockPaymentsRepo();
    checkoutPort = _MockCheckoutPort();
    storage = SecureStorageService(_MemStorage());

    when(() => gateway.isFirebaseAvailable).thenReturn(false);
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.signOut()).thenAnswer((_) async {});
    when(() => biometrics.isSupported()).thenAnswer((_) async => false);

    when(() => publicRepo.publicMediaUrl(any()))
        .thenReturn('http://localhost:3000/api/v1/public/media/x/content');
    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => const AppBootstrapData(activeEdition: edition),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => const [edition]);
    when(() => publicRepo.listDistricts()).thenAnswer((_) async => const []);
    when(() => publicRepo.listFaqs()).thenAnswer((_) async => const []);
    when(() => publicRepo.getEventHome(edition.id)).thenAnswer(
      (_) async => const EventHomeData(
        event: edition,
        sponsors: [],
        upcomingSchedules: [],
        announcements: [],
      ),
    );
    when(() => publicRepo.listWinners(edition.id))
        .thenAnswer((_) async => const []);
    when(() => appRepo.getEligibilityRules(edition.id))
        .thenAnswer((_) async => rules);
  });

  testWidgets(
      'MissKarnatakaContestantApp clears user data on logout and auto-fetches on re-login without manual refresh',
      (tester) async {
    await storage.setOnboardingSeen();
    await storage.saveSession(
      token: 'token-a',
      provider: 'FIREBASE',
      displayName: 'Ananya Rao',
      email: 'ananya@example.com',
    );
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => 'token-a');

    var activeUser = 'A';
    when(() => appRepo.getMyApplication(edition.id)).thenAnswer((_) async {
      return activeUser == 'A' ? userAApp : userBApp;
    });
    when(() => appRepo.getJourney(edition.id, any())).thenAnswer((_) async {
      if (activeUser == 'B') return userBJourney;
      return const ApplicationJourney(
        applicationId: 'app-a',
        contestantCode: 'MK27-USERA',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_UPLOADED',
        reviewState: 'NOT_STARTED',
        nextAction: 'COMPLETE_KYC',
        assets: [],
        timeline: [],
        notifications: [],
      );
    });
    when(() => accountRepo.getMe()).thenAnswer((_) async {
      return ContestantAccount(
        id: activeUser == 'A' ? 'usr-a' : 'usr-b',
        externalAuthProvider: 'FIREBASE',
        displayName: activeUser == 'A' ? 'Ananya Rao' : 'Kavya Sharma',
        email: activeUser == 'A' ? 'ananya@example.com' : 'kavya@example.com',
        emailVerified: true,
        phoneVerified: false,
        accountState: 'ACTIVE',
        consents: const [],
      );
    });
    when(() => accountRepo.listPrivacyRequests())
        .thenAnswer((_) async => const []);
    when(() => accountRepo.listNotifications(limit: 50)).thenAnswer((_) async {
      if (activeUser == 'A') {
        return const ServerNotificationsPage(items: [], unreadCount: 0);
      }
      return ServerNotificationsPage(
        unreadCount: 1,
        items: [
          ServerUserNotification(
            id: 'sn-b',
            category: 'REVIEW',
            title: 'KYC Approved for Kavya',
            body: 'Your Aadhaar verification passed.',
            channel: 'FCM',
            createdAt: DateTime.utc(2026, 12, 16, 9, 0),
          ),
        ],
      );
    });
    when(() => idRepo.getIdentityProfile()).thenAnswer((_) async {
      return activeUser == 'A' ? GovernmentIdProfile.empty() : userBIdentity;
    });
    when(
      () => gateway.signInWithEmailPassword(
        email: 'kavya@example.com',
        password: 'password123',
        createAccount: false,
        displayName: null,
      ),
    ).thenAnswer((_) async {
      activeUser = 'B';
      return const AuthResult(
        token: 'token-b',
        provider: 'FIREBASE',
        displayName: 'Kavya Sharma',
        email: 'kavya@example.com',
      );
    });

    final testStorage = SecureStorageService(_MemStorage());
    await testStorage.setOnboardingSeen();
    await testStorage.saveSession(
      token: 'token-a',
      provider: 'FIREBASE',
      displayName: 'Ananya Rao',
      email: 'ananya@example.com',
    );
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(testStorage),
        authGatewayProvider.overrideWithValue(gateway),
        biometricServiceProvider.overrideWithValue(biometrics),
        publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
        applicationRepositoryProvider.overrideWithValue(appRepo),
        accountRepositoryProvider.overrideWithValue(accountRepo),
        identityProfileRepositoryProvider.overrideWithValue(idRepo),
        mediaRepositoryProvider.overrideWithValue(mediaRepo),
        paymentsRepositoryProvider.overrideWithValue(paymentsRepo),
        paymentCheckoutPortProvider.overrideWithValue(checkoutPort),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MissKarnatakaContestantApp(),
      ),
    );

    // Wait for Splash animation (900ms min + 360ms exit) & session restoration.
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.textContaining('Namaskara, Ananya'), findsWidgets);
    expect(
      container.read(applicationViewModelProvider).dataOrNull?.application?.id,
      'app-a',
    );
    expect(
      container.read(profileViewModelProvider).dataOrNull?.account.displayName,
      'Ananya Rao',
    );

    // Simulate User A logging out while HomeScreen remains mounted.
    await container.read(authProvider.notifier).logout();
    await tester.pump();
    await tester.pumpAndSettle();

    // All user-scoped providers should be cleared / guest-reset cleanly.
    expect(container.read(authProvider).isAuthenticated, isFalse);
    expect(
      container.read(applicationViewModelProvider).dataOrNull?.application,
      isNull,
    );
    expect(container.read(profileViewModelProvider), isA<InitialState>());
    expect(
      container.read(identityProfileViewModelProvider),
      isA<InitialState>(),
    );
    expect(container.read(notificationsViewModelProvider).items, isEmpty);
    expect(container.read(videosControllerProvider).bookmarkedIds, isEmpty);
    expect(find.textContaining('Sign In'), findsWidgets);

    // Now sign in as User B WITHOUT calling manual pull-to-refresh!
    await container.read(authProvider.notifier).signInWithEmail(
          email: 'kavya@example.com',
          password: 'password123',
        );
    await tester.pump();
    await tester.pumpAndSettle();

    // Home, Application, Profile, Identity, and Notifications must auto-fetch!
    expect(
      container.read(applicationViewModelProvider).dataOrNull?.application?.id,
      'app-b',
    );
    expect(
      container.read(profileViewModelProvider).dataOrNull?.account,
      userBAccount.id.isNotEmpty
          ? isA<ContestantAccount>()
              .having((a) => a.displayName, 'displayName', 'Kavya Sharma')
          : anything,
    );
    expect(
      container
          .read(identityProfileViewModelProvider)
          .dataOrNull
          ?.verificationState,
      'VERIFIED',
    );
    expect(
      container
          .read(notificationsViewModelProvider)
          .items
          .any((n) => n.id == 'sn-b' || n.id == 'jn-b'),
      isTrue,
    );
    expect(find.textContaining('Namaskara, Kavya'), findsWidgets);
  });

  testWidgets(
      'MyJourneyScreen reactively auto-loads user application upon login while mounted',
      (tester) async {
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => null);
    when(() => gateway.signInWithBearerToken('tok-b')).thenAnswer(
      (_) async => const AuthResult(
        token: 'tok-b',
        provider: 'FIREBASE_BEARER',
        displayName: 'Kavya Sharma',
      ),
    );
    when(() => appRepo.getMyApplication(edition.id))
        .thenAnswer((_) async => userBApp);
    when(() => appRepo.getJourney(edition.id, 'app-b'))
        .thenAnswer((_) async => userBJourney);
    when(() => idRepo.getIdentityProfile())
        .thenAnswer((_) async => userBIdentity);
    when(() => accountRepo.listNotifications(limit: 50)).thenAnswer(
      (_) async => const ServerNotificationsPage(items: [], unreadCount: 0),
    );

    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        authGatewayProvider.overrideWithValue(gateway),
        biometricServiceProvider.overrideWithValue(biometrics),
        publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
        applicationRepositoryProvider.overrideWithValue(appRepo),
        accountRepositoryProvider.overrideWithValue(accountRepo),
        identityProfileRepositoryProvider.overrideWithValue(idRepo),
      ],
    );
    addTearDown(container.dispose);

    // Preload public Home editions and logout-state.
    await container.read(homeViewModelProvider.notifier).load();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MyJourneyScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your journey starts here.'), findsOneWidget);

    // Sign in while MyJourneyScreen is mounted -> auto-fetches without manual refresh.
    await container.read(authProvider.notifier).signInWithBearerToken('tok-b');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Your journey starts here.'), findsNothing);
    expect(find.textContaining('MK27-USERB'), findsWidgets);
    verify(() => appRepo.getMyApplication(edition.id)).called(1);
    verify(() => idRepo.getIdentityProfile()).called(1);
  });

  test('ApplicationViewModel clear() cancels stale in-flight load results',
      () async {
    final completer = Completer<EligibilityRules>();
    when(() => appRepo.getEligibilityRules(edition.id))
        .thenAnswer((_) => completer.future);

    final vm = ApplicationViewModel(appRepo);
    final pendingLoad = vm.loadForEvent(edition.id, isAuthenticated: false);
    expect(vm.state, isA<LoadingState<ApplicationDashboardData>>());

    // Logout clears state before the network request finishes.
    vm.clear();
    expect(vm.state, isA<InitialState<ApplicationDashboardData>>());

    completer.complete(rules);
    await pendingLoad;

    // Stale completion must NOT overwrite cleared InitialState.
    expect(vm.state, isA<InitialState<ApplicationDashboardData>>());
  });
}
