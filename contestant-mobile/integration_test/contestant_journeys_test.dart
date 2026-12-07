import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:miss_karnataka_contestant/app/app.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/payments/data/models/payment_models.dart';
import 'package:miss_karnataka_contestant/features/payments/data/repositories/payments_repository.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/models/media_models.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';
import 'package:miss_karnataka_contestant/features/profile/data/models/account_models.dart';
import 'package:miss_karnataka_contestant/features/profile/data/repositories/account_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MemStorage implements SecureStoragePort {
  final Map<String, String> _m = {'mk_onboarding_seen': 'true'};
  @override
  Future<void> delete(String key) async => _m.remove(key);
  @override
  Future<void> deleteAll() async => _m.clear();
  @override
  Future<String?> read(String key) async => _m[key];
  @override
  Future<void> write(String key, String value) async => _m[key] = value;
}

class MockPublicRepo extends Mock implements PublicDiscoveryRepository {}

class MockAppRepo extends Mock implements ApplicationRepository {}

class MockMediaRepo extends Mock implements MediaRepository {}

class MockPaymentsRepo extends Mock implements PaymentsRepository {}

class MockAccountRepo extends Mock implements AccountRepository {}

class MockAuthGateway extends Mock implements AuthGateway {}

class MockBiometrics extends Mock implements BiometricService {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  MkTypography.useSystemFonts = true;

  testWidgets('Full contestant launch, auth, journey, events, and notifications smoke flow', (tester) async {
    final publicRepo = MockPublicRepo();
    final appRepo = MockAppRepo();
    final mediaRepo = MockMediaRepo();
    final payRepo = MockPaymentsRepo();
    final accountRepo = MockAccountRepo();
    final gateway = MockAuthGateway();
    final bio = MockBiometrics();
    final storage = SecureStorageService(_MemStorage());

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
      title: 'Bengaluru Auditions',
      scheduleType: 'AUDITION',
      startsAt: DateTime.utc(2027, 3, 15, 4),
      endsAt: DateTime.utc(2027, 3, 15, 12),
      venueDetails: 'Palace Grounds',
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
      requiredDeclarations: const ['ELIGIBILITY_TRUE'],
      requiredDocumentTypes: const ['AADHAAR'],
      rulesTextVersion: 'v2027.1',
    );
    const appModel = ApplicationModel(
      id: 'app-1',
      eventId: 'evt-1',
      applicationState: 'DRAFT',
      eligibilityState: 'PASSED',
      identityVerificationState: 'NOT_STARTED',
      reviewState: 'NOT_STARTED',
      fullName: 'Ananya Rao',
      assets: [],
      acceptedDeclarationCodes: {'ELIGIBILITY_TRUE'},
    );
    final journey = ApplicationJourney(
      applicationId: 'app-1',
      applicationState: 'DRAFT',
      eligibilityState: 'PASSED',
      identityVerificationState: 'NOT_STARTED',
      reviewState: 'NOT_STARTED',
      nextAction: 'COMPLETE_DRAFT_AND_UPLOADS',
      assets: const [],
      timeline: [
        TimelineMilestone(
          id: 'tl-1',
          dimension: 'APPLICATION',
          toState: 'DRAFT',
          publicMessage: 'Application draft started.',
          createdAt: DateTime.utc(2026, 12, 7),
        ),
      ],
      notifications: [
        JourneyNotificationItem(
          notificationId: 'notif-1',
          campaignId: 'notif-1',
          title: 'Welcome to Miss Karnataka 2027',
          body: 'Complete your portfolio before audition dates.',
          channel: 'FCM',
          sentAt: DateTime.utc(2026, 12, 7),
        ),
      ],
    );

    when(() => gateway.isFirebaseAvailable).thenReturn(false);
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => 'tok-restored');
    when(() => gateway.signOut()).thenAnswer((_) async {});
    when(() => bio.isSupported()).thenAnswer((_) async => false);
    when(() => publicRepo.publicMediaUrl(any()))
        .thenReturn('http://localhost:3000/api/v1/public/media/x/content');
    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => const AppBootstrapData(activeEdition: edition),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => [edition]);
    when(() => publicRepo.listDistricts()).thenAnswer((_) async => const []);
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
    when(() => publicRepo.listSchedules('evt-1'))
        .thenAnswer((_) async => [schedule]);
    when(() => appRepo.getEligibilityRules('evt-1'))
        .thenAnswer((_) async => rules);
    when(() => appRepo.getMyApplication('evt-1'))
        .thenAnswer((_) async => appModel);
    when(() => appRepo.getJourney('evt-1', 'app-1'))
        .thenAnswer((_) async => journey);
    when(() => accountRepo.getMe()).thenAnswer(
      (_) async => const ContestantAccount(
        id: 'u-1',
        externalAuthProvider: 'FIREBASE',
        displayName: 'Ananya Rao',
        phoneVerified: true,
        emailVerified: true,
        accountState: 'ACTIVE',
        consents: [],
      ),
    );
    when(() => accountRepo.listPrivacyRequests())
        .thenAnswer((_) async => const []);
    when(() => payRepo.getPaymentStatus(any())).thenAnswer(
      (_) async => const PaymentStatusModel(
        id: 'p-1',
        eventId: 'evt-1',
        applicationId: 'app-1',
        provider: 'RAZORPAY',
        providerOrderId: 'ord-1',
        amountPaise: 295000,
        currency: 'INR',
        state: 'CAPTURED',
      ),
    );
    when(() => mediaRepo.fetchPrivatePreviewBytes(any()))
        .thenAnswer((_) async => Uint8List(0));
    when(() => mediaRepo.listAssetVersions(any()))
        .thenAnswer((_) async => const <AssetVersionSummary>[]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          biometricServiceProvider.overrideWithValue(bio),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          applicationRepositoryProvider.overrideWithValue(appRepo),
          mediaRepositoryProvider.overrideWithValue(mediaRepo),
          paymentsRepositoryProvider.overrideWithValue(payRepo),
          accountRepositoryProvider.overrideWithValue(accountRepo),
        ],
        child: const MissKarnatakaContestantApp(),
      ),
    );

    // Wait past Splash -> Home (use bounded pumps because HomeScreen has repeating particle animations)
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Miss Karnataka 2027'), findsOneWidget);

    // Navigate to My Journey tab
    await tester.tap(find.text('My Journey'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ananya Rao'), findsOneWidget);

    // Navigate to Events tab
    await tester.tap(find.text('Events'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bengaluru Auditions'), findsOneWidget);

    // Navigate to Alerts tab
    await tester.tap(find.text('Alerts'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Welcome to Miss Karnataka 2027'), findsOneWidget);

    // Navigate to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Profile & Settings'), findsOneWidget);
  });
}
