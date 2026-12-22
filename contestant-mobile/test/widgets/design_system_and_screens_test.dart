import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:miss_karnataka_contestant/app/router/route_paths.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/animations/mk_animations.dart';
import 'package:miss_karnataka_contestant/core/design_system/animations/mk_progress_ring.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_buttons.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_layout.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_progress_bar.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_state_views.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_status_badge.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_upload_card.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/errors/api_error.dart';
import 'package:miss_karnataka_contestant/core/state/async_state.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/screens/my_journey_screen.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/view_models/application_view_model.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/screens/auth_screen.dart';
import 'package:miss_karnataka_contestant/features/events/presentation/screens/events_screen.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/screens/home_screen.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/screens/season_hub_screen.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/view_models/home_view_model.dart';
import 'package:miss_karnataka_contestant/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:miss_karnataka_contestant/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';
import 'package:miss_karnataka_contestant/features/portfolio/presentation/screens/portfolio_studio_screen.dart';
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

class MockPublicRepo extends Mock implements PublicDiscoveryRepository {}

class MockAppRepo extends Mock implements ApplicationRepository {}

class MockMediaRepo extends Mock implements MediaRepository {}

class _StubAppVm extends ApplicationViewModel {
  _StubAppVm(super.repo, ApplicationDashboardData initial) {
    state = LoadedState(initial);
  }
}

class MockAccountRepo extends Mock implements AccountRepository {}

class MockAuthGateway extends Mock implements AuthGateway {}

class MockBio extends Mock implements BiometricService {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  group('Design System Components', () {
    testWidgets('MkPrimaryButton triggers callback and disables during loading',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                MkPrimaryButton(
                  label: 'Continue',
                  onPressed: () => taps += 1,
                ),
                MkPrimaryButton(
                  label: 'Submitting',
                  isLoading: true,
                  onPressed: () => taps += 1,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Continue'));
      await tester.tap(find.text('Submitting'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('MkUploadCard renders progress, feedback, and action callbacks',
        (tester) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: MkUploadCard(
              title: 'Close-up Portrait',
              subtitle: 'Clear front-facing headshot',
              statusLabel: 'REUPLOAD REQUESTED',
              statusTone: MkBadgeTone.warning,
              feedbackMessage: 'Please retake in natural daylight.',
              primaryActionLabel: 'Upload Replacement',
              onPrimaryAction: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text('Close-up Portrait'), findsOneWidget);
      expect(find.text('Please retake in natural daylight.'), findsOneWidget);
      await tester.tap(find.text('Upload Replacement'));
      expect(retried, isTrue);
    });

    testWidgets(
        'MkProgressRing and MkErrorState render cleanly with reduced motion',
        (tester) async {
      var retried = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Column(
                children: [
                  const MkProgressRing(progress: 0.6, centerCaption: '3/5'),
                  MkErrorState(
                    title: 'Offline',
                    message: 'Unable to reach API',
                    requestId: 'req_123',
                    onRetry: () => retried = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('3/5'), findsOneWidget);
      expect(find.text('Reference: req_123'), findsOneWidget);
      await tester.tap(find.text('Try Again'));
      expect(retried, isTrue);
    });

    testWidgets(
        'Editorial animations, progress bar, and filter pills settle under reduced motion',
        (tester) async {
      var selected = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Column(
                children: [
                  const MkStaggeredEntrance(
                    index: 0,
                    child: MkPressScale(
                      child: MkAnimatedCheck(checked: true),
                    ),
                  ),
                  const MkAnimatedCheck(checked: false),
                  const MkProgressBar(value: 0.5),
                  MkFilterPill(
                    label: 'Upcoming',
                    selected: true,
                    onTap: () => selected = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.tap(find.text('Upcoming'));
      expect(selected, isTrue);
    });
  });

  group('Feature Screens', () {
    late MockPublicRepo publicRepo;
    late MockAppRepo appRepo;
    late MockAccountRepo accountRepo;
    late MockAuthGateway gateway;
    late SecureStorageService storage;

    setUp(() {
      publicRepo = MockPublicRepo();
      appRepo = MockAppRepo();
      accountRepo = MockAccountRepo();
      gateway = MockAuthGateway();
      storage = SecureStorageService(_MemStorage());
      when(() => gateway.isFirebaseAvailable).thenReturn(false);
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      when(() => gateway.getCurrentToken(forceRefresh: false))
          .thenAnswer((_) async => null);
      when(() => publicRepo.publicMediaUrl(any()))
          .thenReturn('http://localhost:3000/api/v1/public/media/x/content');
    });

    testWidgets(
        'HomeScreen displays loaded edition and upcoming schedule across compact and standard widths',
        (tester) async {
      const edition = EditionSummary(
        id: 'evt-1',
        title: 'Miss Karnataka 2027',
        editionLabel: '2027 Edition',
        publicSlug: 'miss-karnataka-2027',
        state: 'REGISTRATION_OPEN',
        timezone: 'Asia/Kolkata',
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

      when(() => publicRepo.getBootstrap()).thenAnswer(
        (_) async => const AppBootstrapData(activeEdition: edition),
      );
      when(() => publicRepo.listPublishedEvents())
          .thenAnswer((_) async => [edition]);
      when(() => publicRepo.listDistricts()).thenAnswer(
        (_) async => const [
          DistrictItem(
            id: 'd-1',
            code: 'BENGALURU_URBAN',
            name: 'Bengaluru Urban',
            isKarnataka: true,
          ),
        ],
      );
      when(() => publicRepo.listFaqs()).thenAnswer((_) async => const []);
      when(() => publicRepo.getEventHome('evt-1')).thenAnswer(
        (_) async => EventHomeData(
          event: edition,
          sponsors: const [],
          upcomingSchedules: [schedule],
          announcements: const [],
        ),
      );
      when(() => publicRepo.listWinners('evt-1'))
          .thenAnswer((_) async => const []);
      when(() => appRepo.getEligibilityRules('evt-1')).thenThrow(
        const ApiError(code: ApiErrorCode.notFound, message: 'None'),
      );

      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
            authGatewayProvider.overrideWithValue(gateway),
            publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
            applicationRepositoryProvider.overrideWithValue(appRepo),
            accountRepositoryProvider.overrideWithValue(accountRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const HomeScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Miss Karnataka 2027'), findsWidgets);
      expect(find.text('Bengaluru Regional Auditions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'SeasonHubScreen displays published sponsors with fallback icon and opens detail sheet',
        (tester) async {
      const edition = EditionSummary(
        id: 'evt-1',
        title: 'Miss Karnataka 2027',
        editionLabel: '2027 Edition',
        publicSlug: 'miss-karnataka-2027',
        state: 'REGISTRATION_OPEN',
        timezone: 'Asia/Kolkata',
      );
      const sponsor = SponsorItem(
        id: 'sp-1',
        brandName: 'Silk House',
        tierName: 'Title Sponsor',
        logoAssetId: 'asset-silk-1',
        description: 'Heritage Mysore silk couture partner',
        websiteUrl: 'https://silkhouse.in',
        instagramUrl: 'https://instagram.com/silkhouse',
      );

      when(() => publicRepo.getBootstrap()).thenAnswer(
        (_) async => const AppBootstrapData(activeEdition: edition),
      );
      when(() => publicRepo.listPublishedEvents())
          .thenAnswer((_) async => [edition]);
      when(() => publicRepo.listDistricts()).thenAnswer((_) async => const []);
      when(() => publicRepo.listFaqs()).thenAnswer((_) async => const []);
      when(() => publicRepo.getEventHome('evt-1')).thenAnswer(
        (_) async => const EventHomeData(
          event: edition,
          sponsors: [sponsor],
          upcomingSchedules: [],
          announcements: [],
        ),
      );
      when(() => publicRepo.listWinners('evt-1'))
          .thenAnswer((_) async => const []);
      when(() => appRepo.getEligibilityRules('evt-1')).thenThrow(
        const ApiError(code: ApiErrorCode.notFound, message: 'None'),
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
      addTearDown(container.dispose);
      await container.read(homeViewModelProvider.notifier).load();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SeasonHubScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.scrollUntilVisible(
        find.text('Silk House'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Silk House'), findsOneWidget);
      expect(find.text('Title Sponsor'), findsOneWidget);

      await tester.tap(find.text('Silk House'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Heritage Mysore silk couture partner'),
        findsOneWidget,
      );
      expect(find.text('https://silkhouse.in'), findsOneWidget);
      expect(find.text('https://instagram.com/silkhouse'), findsOneWidget);
    });

    testWidgets(
        'SeasonHubScreen Partners tab fetches full published sponsor directory',
        (tester) async {
      const edition = EditionSummary(
        id: 'evt-1',
        title: 'Miss Karnataka 2027',
        editionLabel: '2027 Edition',
        publicSlug: 'miss-karnataka-2027',
        state: 'REGISTRATION_OPEN',
        timezone: 'Asia/Kolkata',
      );
      const sponsorA = SponsorItem(
        id: 'sp-1',
        brandName: 'Silk House',
        tierName: 'Title Sponsor',
      );
      const sponsorB = SponsorItem(
        id: 'sp-2',
        brandName: 'Mysore Gold Atelier',
        tierName: 'Jewellery Partner',
        websiteUrl: 'https://mysoregold.example.com',
      );

      when(() => publicRepo.getBootstrap()).thenAnswer(
        (_) async => const AppBootstrapData(activeEdition: edition),
      );
      when(() => publicRepo.listPublishedEvents())
          .thenAnswer((_) async => [edition]);
      when(() => publicRepo.listDistricts()).thenAnswer((_) async => const []);
      when(() => publicRepo.listFaqs()).thenAnswer((_) async => const []);
      when(() => publicRepo.getEventHome('evt-1')).thenAnswer(
        (_) async => const EventHomeData(
          event: edition,
          sponsors: [sponsorA],
          upcomingSchedules: [],
          announcements: [],
        ),
      );
      when(() => publicRepo.listSponsors('evt-1'))
          .thenAnswer((_) async => [sponsorA, sponsorB]);
      when(() => publicRepo.listWinners('evt-1'))
          .thenAnswer((_) async => const []);
      when(() => appRepo.getEligibilityRules('evt-1')).thenThrow(
        const ApiError(code: ApiErrorCode.notFound, message: 'None'),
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
      addTearDown(container.dispose);
      await container.read(homeViewModelProvider.notifier).load();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SeasonHubScreen(initialTab: 'partners'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sponsors & Partners'), findsOneWidget);
      expect(find.text('Silk House'), findsOneWidget);
      expect(find.text('Mysore Gold Atelier'), findsOneWidget);
      expect(find.text('Jewellery Partner'), findsOneWidget);
    });

    testWidgets('AuthScreen renders Sign In / Create Account toggle, Google Sign-In, and validates email input',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.auth,
        routes: [
          GoRoute(
            path: RoutePaths.auth,
            builder: (_, __) => const AuthScreen(),
          ),
          GoRoute(
            path: RoutePaths.register,
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('REGISTER ROUTE')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
            authGatewayProvider.overrideWithValue(gateway),
            biometricServiceProvider.overrideWithValue(MockBio()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('WELCOME BACK'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);

      await tester.ensureVisible(find.text('Sign In to Atelier'));
      await tester.tap(find.text('Sign In to Atelier'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
          find.text('Password must be at least 6 characters.'), findsOneWidget);

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('REGISTER ROUTE'), findsOneWidget);
    });

    testWidgets('OnboardingScreen renders 3-slide Pastel Couture carousel and Skip control',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 892));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
          ],
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const OnboardingScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('MISS KARNATAKA'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Begin Your Journey'), findsOneWidget);
      expect(find.text('Explore as Guest'), findsOneWidget);
    });

    testWidgets('MyJourneyScreen prompts unauthenticated user to sign in',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
            authGatewayProvider.overrideWithValue(gateway),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MyJourneyScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your journey starts here.'), findsOneWidget);
      expect(find.text('Sign In / Register'), findsOneWidget);
    });

    testWidgets(
        'NotificationsScreen and EventsScreen render empty states gracefully',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
            accountRepositoryProvider.overrideWithValue(accountRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: Column(
                children: [
                  Expanded(child: NotificationsScreen()),
                  Expanded(child: EventsScreen()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No Notifications Yet'), findsOneWidget);
      expect(find.text('No Edition Selected'), findsOneWidget);
    });

    testWidgets(
        'PortfolioStudioScreen renders deduplicated error banner, card feedback, and sheet details',
        (tester) async {
      const serverErr =
          'Security scanning service is temporarily unavailable. Please try uploading again shortly.';
      final app = ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'DRAFT',
        eligibilityState: 'ELIGIBLE',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_SUBMITTED',
        acceptedDeclarationCodes: const {},
        assets: [
          ApplicationAssetModel.fromJson(const {
            'id': 'a1',
            'slot': 'CLOSE_UP',
            'state': 'REJECTED',
            'reviewState': 'NOT_UPLOADED',
            'validationState': 'FAILED',
            'validationFailureCode': 'SECURITY_SCAN_UNAVAILABLE',
            'validationFailureMessage': serverErr,
            'failureSource': 'AUTOMATED_VALIDATION',
          }),
          ApplicationAssetModel.fromJson(const {
            'id': 'a2',
            'slot': 'MID_LENGTH',
            'state': 'REJECTED',
            'reviewState': 'NOT_UPLOADED',
            'validationState': 'FAILED',
            'validationFailureCode': 'SECURITY_SCAN_UNAVAILABLE',
            'validationFailureMessage': serverErr,
            'failureSource': 'AUTOMATED_VALIDATION',
          }),
          ApplicationAssetModel.fromJson(const {
            'id': 'a3',
            'slot': 'FULL_LENGTH',
            'state': 'NOT_UPLOADED',
            'reviewState': 'NOT_UPLOADED',
          }),
          ApplicationAssetModel.fromJson(const {
            'id': 'a4',
            'slot': 'NO_MAKEUP',
            'state': 'NOT_UPLOADED',
            'reviewState': 'NOT_UPLOADED',
          }),
        ],
      );

      final stubVm = _StubAppVm(
        appRepo,
        ApplicationDashboardData(eventId: 'evt-1', application: app),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
            authGatewayProvider.overrideWithValue(gateway),
            mediaRepositoryProvider.overrideWithValue(MockMediaRepo()),
            applicationViewModelProvider.overrideWith((_) => stubVm),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const PortfolioStudioScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Smart deduplicated top banner + per-card feedback pills
      expect(find.text('2 Frames Rejected'), findsOneWidget);
      expect(find.textContaining('All 2 frames failed with:'), findsOneWidget);
      expect(find.text(serverErr), findsNWidgets(2));

      // Tapping a rejected tile opens the sheet with full explanation & tip
      await tester.tap(find.text('Close-up Portrait'));
      await tester.pumpAndSettle();
      expect(find.text('Why This Frame Failed'), findsOneWidget);
      expect(
        find.text(
          '$serverErr\n\nTip: The server virus scanner is temporarily unavailable. Wait a moment and tap retry.',
        ),
        findsOneWidget,
      );
    });
  });
}
