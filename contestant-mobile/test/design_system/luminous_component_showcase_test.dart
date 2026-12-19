import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:miss_karnataka_contestant/app/router/route_paths.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/preview/mk_luminous_showcase.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/onboarding/presentation/screens/splash_screen.dart';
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

class _MockAuthGateway extends Mock implements AuthGateway {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  testWidgets(
      'MkLuminousComponentShowcase renders glass, gradient & motion controls cleanly',
      (tester) async {
    for (final size in const [Size(320, 720), Size(412, 892)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: true),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            home: const MkLuminousComponentShowcase(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('DESIGN LANGUAGE'), findsOneWidget);
      expect(find.text('Pastel Couture'), findsOneWidget);
      expect(find.text('01 · Color System'), findsOneWidget);
      expect(find.text('Violet-Champagne Progress'), findsOneWidget);

      await tester.ensureVisible(find.text('Animate Progress & Check'));
      await tester.tap(find.text('Animate Progress & Check'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      if (size.width == 412) {
        await expectLater(
          find.byType(MkLuminousComponentShowcase),
          matchesGoldenFile('goldens/luminous_component_showcase.png'),
        );

        await tester.ensureVisible(find.text('Glass Sheet'));
        await tester.tap(find.text('Glass Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Frosted Bottom Sheet'), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Confirm Dialog'));
        await tester.tap(find.text('Confirm Dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Confirm Action?'), findsOneWidget);
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
      }
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('SplashScreen renders Luminous Royal launch and navigates safely',
      (tester) async {
    final mem = _MemStorage();
    final storage = SecureStorageService(mem);
    await storage.setOnboardingSeen();

    final publicRepo = _MockPublicRepo();
    final gateway = _MockAuthGateway();

    const edition = EditionSummary(
      id: 'evt-1',
      title: 'Miss Karnataka 2027',
      editionLabel: '2027 Edition',
      publicSlug: 'miss-karnataka-2027',
      state: 'REGISTRATION_OPEN',
      timezone: 'Asia/Kolkata',
    );
    when(() => publicRepo.getBootstrap()).thenAnswer(
      (_) async => const AppBootstrapData(activeEdition: edition),
    );
    when(() => publicRepo.listPublishedEvents())
        .thenAnswer((_) async => const [edition]);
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
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() =>
            gateway.getCurrentToken(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => null);

    await tester.binding.setSurfaceSize(const Size(412, 892));
    final router = GoRouter(
      initialLocation: RoutePaths.splash,
      routes: [
        GoRoute(
          path: RoutePaths.splash,
          builder: (_, __) => const SplashScreen(),
        ),
        GoRoute(
          path: RoutePaths.home,
          builder: (_, __) => const Scaffold(body: Text('HOME_LANDED')),
        ),
        GoRoute(
          path: RoutePaths.onboarding,
          builder: (_, __) => const Scaffold(body: Text('ONBOARDING_LANDED')),
        ),
        GoRoute(
          path: RoutePaths.biometricLock,
          builder: (_, __) => const Scaffold(body: Text('BIOMETRIC_LANDED')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authGatewayProvider.overrideWithValue(gateway),
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
        ],
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(412, 892),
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

    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('MISS KARNATAKA'), findsOneWidget);
    expect(find.text('The Contestant Atelier'), findsOneWidget);
    expect(find.text('POWERED BY ORBITOX · BENGALURU'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(SplashScreen),
      matchesGoldenFile('goldens/luminous_splash.png'),
    );

    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(find.text('HOME_LANDED'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });
}
