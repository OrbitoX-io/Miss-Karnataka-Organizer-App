import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:miss_karnataka_contestant/app/router/route_paths.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/errors/api_error.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/screens/home_screen.dart';
import 'package:miss_karnataka_contestant/features/notifications/presentation/view_models/notifications_view_model.dart';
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

class _MockAuthGateway extends Mock implements AuthGateway {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  const edition1 = EditionSummary(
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

  const edition2 = EditionSummary(
    id: 'evt-2',
    title: 'Miss Karnataka Heritage 2027',
    editionLabel: 'Heritage Chapter',
    publicSlug: 'miss-karnataka-heritage',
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

  final schedule1 = ScheduleItem(
    id: 'sch-1',
    eventId: 'evt-1',
    title: 'Bengaluru Regional Auditions',
    scheduleType: 'AUDITION',
    startsAt: DateTime.utc(2027, 3, 15, 4, 0),
    endsAt: DateTime.utc(2027, 3, 15, 12, 0),
    venueDetails: 'Bengaluru Palace Grounds',
  );

  final announcement1 = PublicContentItem(
    id: 'ann-1',
    slug: 'audition-prep',
    contentType: 'ANNOUNCEMENT',
    title: 'Audition Dress Code Notice',
    bodyText: 'Carry two sets of formal and talent round attire.',
    updatedAt: DateTime.utc(2026, 12, 1),
  );

  const winner1 = WinnerItem(
    id: 'win-1',
    title: 'Miss Karnataka 2026',
    fullName: 'Meghana Kulkarni',
    placement: 1,
    bio: 'Representing Mysuru with Classical Dance Honours',
  );

  const sponsor1 = SponsorItem(
    id: 'sp-1',
    brandName: 'Silk House',
    tierName: 'Title Sponsor',
    description: 'Heritage Mysore silk couture partner',
  );

  final broadcast1 = LiveBroadcast(
    id: 'bc-1',
    eventId: 'evt-1',
    title: 'Grand Finale Stream',
    youtubeVideoId: 'dQw4w9WgXcQ',
    state: 'LIVE',
    plannedStartAt: DateTime.utc(2027, 5, 20, 13, 30),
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

  late _MockPublicRepo publicRepo;
  late _MockAppRepo appRepo;
  late _MockAccountRepo accountRepo;
  late _MockAuthGateway gateway;
  late SecureStorageService storage;

  setUp(() {
    publicRepo = _MockPublicRepo();
    appRepo = _MockAppRepo();
    accountRepo = _MockAccountRepo();
    gateway = _MockAuthGateway();
    storage = SecureStorageService(_MemStorage());

    when(() => gateway.isFirebaseAvailable).thenReturn(false);
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => null);
    when(() => publicRepo.publicMediaUrl(any()))
        .thenReturn('http://localhost:3000/api/v1/public/media/x/content');
    when(() => publicRepo.listDistricts()).thenAnswer((_) async => const []);
    when(() => publicRepo.listFaqs()).thenAnswer((_) async => const [
          PublicContentItem(
            id: 'faq-1',
            slug: 'height',
            contentType: 'FAQ',
            title: 'What is the minimum height?',
            bodyText: '160 cm barefoot for the 2027 Edition.',
          ),
        ]);
  });

  Widget buildRoutedHome({
    required List<Override> overrides,
    List<String>? navigatedPaths,
  }) {
    final router = GoRouter(
      initialLocation: RoutePaths.home,
      routes: [
        GoRoute(
          path: RoutePaths.home,
          builder: (_, __) => const HomeScreen(),
        ),
        for (final path in [
          RoutePaths.auth,
          RoutePaths.journey,
          RoutePaths.eligibility,
          RoutePaths.registration,
          RoutePaths.portfolio,
          RoutePaths.documents,
          RoutePaths.payment,
          RoutePaths.events,
          RoutePaths.seasonHub,
          RoutePaths.notifications,
          RoutePaths.profile,
          RoutePaths.live,
        ])
          GoRoute(
            path: path,
            builder: (_, __) {
              navigatedPaths?.add(path);
              return Scaffold(body: Text('ROUTE:$path'));
            },
          ),
        GoRoute(
          path: '/events/:scheduleId',
          builder: (_, state) {
            final full = '/events/${state.pathParameters['scheduleId']}';
            navigatedPaths?.add(full);
            return Scaffold(body: Text('ROUTE:$full'));
          },
        ),
      ],
    );

    return ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    );
  }

  void stubEditionData({
    List<EditionSummary> editions = const [edition1],
    LiveBroadcast? broadcast,
    List<ScheduleItem>? schedules,
    List<PublicContentItem>? announcements,
    List<WinnerItem>? winners,
    List<SponsorItem>? sponsors,
  }) {
    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => AppBootstrapData(activeEdition: editions.first),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => editions);
    when(() => publicRepo.getEventHome(edition1.id)).thenAnswer(
      (_) async => EventHomeData(
        event: edition1,
        sponsors: sponsors ?? [sponsor1],
        upcomingSchedules: schedules ?? [schedule1],
        announcements: announcements ?? [announcement1],
        broadcast: broadcast,
      ),
    );
    when(() => publicRepo.listWinners(edition1.id))
        .thenAnswer((_) async => winners ?? [winner1]);
    when(() => appRepo.getEligibilityRules(edition1.id))
        .thenAnswer((_) async => rules);
  }

  testWidgets(
      'HomeScreen renders guest welcome, demo hero, status bento, The Season carousel, and routes cleanly',
      (tester) async {
    stubEditionData(broadcast: broadcast1);
    final routes = <String>[];

    await tester.pumpWidget(
      buildRoutedHome(
        navigatedPaths: routes,
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome to Miss Karnataka'), findsOneWidget);
    expect(find.text('Miss Karnataka 2027'), findsOneWidget);
    expect(find.text('FREE ENTRY'), findsNothing);
    expect(find.textContaining('₹2950'), findsOneWidget);
    expect(find.text('Begin your contestant entry'), findsOneWidget);
    expect(find.text('Sign In / Register'), findsOneWidget);
    expect(find.text('The Season'), findsOneWidget);
    expect(find.text('Sponsors & Partners'), findsOneWidget);
    expect(find.text('View All'), findsOneWidget);
    expect(find.text('All Partners'), findsOneWidget);
    expect(find.text('Bengaluru Regional Auditions'), findsOneWidget);
    expect(find.text('Portfolio'), findsNothing);
    expect(find.text('Silk House'), findsOneWidget);
    expect(find.text('POWERED BY HTCL TECHNOLOGIES'), findsOneWidget);
    expect(find.text('FAQs'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Silk House'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Silk House'));
    await tester.pumpAndSettle();
    expect(find.text('Heritage Mysore silk couture partner'), findsOneWidget);
    Navigator.of(tester.element(find.text('Heritage Mysore silk couture partner')))
        .pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Sign In / Register'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sign In / Register'));
    await tester.pumpAndSettle();
    expect(routes, contains(RoutePaths.auth));
  });

  testWidgets(
      'HomeScreen renders authenticated personalized greeting, real checklist progress, and Draft CTA routing',
      (tester) async {
    stubEditionData();
    await storage.saveSession(
      token: 'valid-jwt',
      displayName: 'Kavya Shetty',
      phoneNumber: '+919900112233',
      provider: 'FIREBASE',
    );
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => 'valid-jwt');
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        fullName: 'Kavya Shetty',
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
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        nextAction: 'COMPLETE_DRAFT_AND_UPLOADS',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    final routes = <String>[];
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        authGatewayProvider.overrideWithValue(gateway),
        publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
        applicationRepositoryProvider.overrideWithValue(appRepo),
        accountRepositoryProvider.overrideWithValue(accountRepo),
      ],
    );
    addTearDown(container.dispose);

    // Pre-authenticate like SplashScreen does.
    final authContainerFuture =
        container.read(authProvider.notifier).restoreSession();
    await authContainerFuture;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: GoRouter(
            initialLocation: RoutePaths.home,
            routes: [
              GoRoute(
                  path: RoutePaths.home,
                  builder: (_, __) => const HomeScreen()),
              for (final p in [
                RoutePaths.portfolio,
                RoutePaths.journey,
                RoutePaths.documents,
                RoutePaths.registration,
              ])
                GoRoute(
                  path: p,
                  builder: (_, __) {
                    routes.add(p);
                    return Scaffold(body: Text(p));
                  },
                ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Namaskara, Kavya'), findsOneWidget);
    expect(find.text('2/5 completed'), findsOneWidget);
    expect(find.text('Continue Application'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Continue Application'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Continue Application'));
    await tester.pumpAndSettle();
    expect(routes, contains(RoutePaths.portfolio));
  });

  testWidgets(
      'HomeScreen handles Payment Required, Manual Review, Submitted, and Withdrawn states honestly',
      (tester) async {
    Future<void> pumpWithApp(ApplicationModel app) async {
      stubEditionData(editions: const [edition1]);
      await storage.saveSession(
        token: 'valid-jwt',
        displayName: 'Ananya Rao',
        provider: 'FIREBASE',
      );
      when(() => gateway.getCurrentToken(forceRefresh: false))
          .thenAnswer((_) async => 'valid-jwt');
      when(() => appRepo.getMyApplication('evt-1'))
          .thenAnswer((_) async => app);
      when(() => appRepo.getJourney('evt-1', 'app-1')).thenAnswer(
        (_) async => ApplicationJourney(
          applicationId: 'app-1',
          applicationState: app.applicationState,
          eligibilityState: app.eligibilityState,
          identityVerificationState: app.identityVerificationState,
          reviewState: app.reviewState,
          nextAction: 'TRACK',
          assets: const [],
          timeline: const [],
          notifications: const [],
        ),
      );

      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
      );
      await container.read(authProvider.notifier).restoreSession();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          key: UniqueKey(),
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // 1. Payment Required (Paid)
    await pumpWithApp(
      const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'PAYMENT_REQUIRED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'NOT_STARTED',
        acceptedDeclarationCodes: {},
        assets: [],
      ),
    );
    expect(find.text('Pay Registration Fee'), findsOneWidget);

    // 2. Manual Eligibility Review
    await pumpWithApp(
      const ApplicationModel(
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
    expect(find.text('View Review Status'), findsOneWidget);

    // 3. Submitted
    await pumpWithApp(
      const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'UNDER_REVIEW',
        contestantCode: 'MK27-042',
        acceptedDeclarationCodes: {},
        assets: [],
      ),
    );
    expect(find.text('SUBMITTED'), findsOneWidget);
    expect(find.text('VERIFIED'), findsNothing);
    expect(find.textContaining('MK27-042'), findsOneWidget);
    expect(find.textContaining('/5 completed'), findsOneWidget);
    expect(find.text('Organizer review in progress'), findsOneWidget);
    expect(find.text('Track Journey'), findsOneWidget);

    // 4. Withdrawn (must not show Continue Application)
    await pumpWithApp(
      const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'WITHDRAWN',
        eligibilityState: 'PASSED',
        identityVerificationState: 'VERIFIED',
        reviewState: 'NOT_STARTED',
        acceptedDeclarationCodes: {},
        assets: [],
      ),
    );
    expect(find.text('Application withdrawn'), findsOneWidget);
    expect(find.text('View Timeline'), findsOneWidget);
    expect(find.text('Continue Application'), findsNothing);
  });

  testWidgets('HomeScreen switches editions cleanly without duplicate errors',
      (tester) async {
    stubEditionData(editions: const [edition1, edition2]);
    when(() => publicRepo.getEventHome(edition2.id)).thenAnswer(
      (_) async => const EventHomeData(
        event: edition2,
        sponsors: [],
        upcomingSchedules: [],
        announcements: [],
      ),
    );
    when(() => publicRepo.listWinners(edition2.id))
        .thenAnswer((_) async => const []);
    when(() => appRepo.getEligibilityRules(edition2.id))
        .thenAnswer((_) async => rules);

    await tester.pumpWidget(
      buildRoutedHome(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Miss Karnataka 2027'), findsOneWidget);
    expect(find.text('Switch'), findsOneWidget);

    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your edition'), findsOneWidget);

    await tester.tap(find.text('Miss Karnataka Heritage 2027'));
    await tester.pumpAndSettle();

    expect(find.text('Miss Karnataka Heritage 2027'), findsOneWidget);
    expect(find.textContaining('FREE ENTRY'), findsOneWidget);
    expect(find.text('The schedule is being prepared'), findsOneWidget);
    verify(() => publicRepo.getEventHome('evt-2')).called(1);
  });

  testWidgets(
      'HomeScreen renders maintenance, empty editions, error retry, and View All Season Hub route',
      (tester) async {
    final routes = <String>[];
    // 1. Maintenance mode
    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => const AppBootstrapData(
        maintenanceMode: true,
        maintenanceMessage: 'Scheduled server maintenance until 6 PM IST.',
      ),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => const []);

    await tester.pumpWidget(
      buildRoutedHome(
        navigatedPaths: routes,
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Scheduled Maintenance'), findsOneWidget);
    expect(find.text('Scheduled server maintenance until 6 PM IST.'),
        findsOneWidget);

    // 2. Recoverable error retry -> opens Season Hub via View All
    when(() => publicRepo.getBootstrap()).thenThrow(const ApiError(
        code: ApiErrorCode.networkUnavailable, message: 'Network offline'));
    await tester.pumpWidget(
      buildRoutedHome(
        navigatedPaths: routes,
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could Not Load Editions'), findsOneWidget);

    stubEditionData(editions: const [edition1]);
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('Miss Karnataka 2027'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('View All'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();
    expect(routes, contains(RoutePaths.seasonHub));
  });

  testWidgets(
      'HomeScreen captures clean responsive viewport goldens (320px, 412px, 480px) with zero overflow',
      (tester) async {
    stubEditionData(
      editions: const [edition1, edition2],
      broadcast: broadcast1,
    );
    await storage.saveSession(
      token: 'tok',
      displayName: 'Ananya Rao',
      provider: 'FIREBASE',
    );
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => 'tok');
    when(() => appRepo.getMyApplication('evt-1')).thenAnswer(
      (_) async => const ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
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
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        nextAction: 'COMPLETE_DRAFT_AND_UPLOADS',
        assets: [],
        timeline: [],
        notifications: [],
      ),
    );

    final viewports = <(String, Size)>[
      ('small', const Size(320, 720)),
      ('standard', const Size(412, 892)),
      ('large', const Size(480, 960)),
    ];

    for (final (label, size) in viewports) {
      await tester.binding.setSurfaceSize(size);
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
      );
      await container.read(authProvider.notifier).restoreSession();
      container.read(notificationsViewModelProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          key: UniqueKey(),
          container: container,
          child: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        for (final imageWidget in tester.widgetList<Image>(find.byType(Image))) {
          if (imageWidget.image is AssetImage) {
            await precacheImage(
              imageWidget.image,
              tester.element(find.byType(HomeScreen)),
            );
          }
        }
      });
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'No overflow on $label');
      await expectLater(
        find.byType(HomeScreen),
        matchesGoldenFile('goldens/home_$label.png'),
      );
      container.dispose();
    }
    await tester.binding.setSurfaceSize(null);
  });
}
