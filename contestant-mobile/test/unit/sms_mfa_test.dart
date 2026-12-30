import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_session.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/screens/auth_screen.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/view_models/home_view_model.dart';
import 'package:mocktail/mocktail.dart';

class _FakeMfaSession implements MfaChallengeSession {
  @override
  List<MfaFactorHint> get hints => const [
        MfaFactorHint(
          uid: 'factor-1',
          displayName: 'Primary Mobile',
          phoneNumber: '+91••••••3210',
        ),
      ];
}

class _MockAuthGateway extends Mock implements AuthGateway {}

class _MockStorage extends Mock implements SecureStorageService {}

class _MockBiometrics extends Mock implements BiometricService {}

class _MockPublicRepo extends Mock implements PublicDiscoveryRepository {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  late _MockAuthGateway gateway;
  late _MockStorage storage;
  late _MockBiometrics biometrics;

  setUp(() {
    gateway = _MockAuthGateway();
    storage = _MockStorage();
    biometrics = _MockBiometrics();
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.isFirebaseAvailable).thenReturn(true);
  });

  test('AuthNotifier completes MFA sign-in and updates session', () async {
    final session = _FakeMfaSession();
    when(
      () => gateway.sendMfaSignInOtp(
        session: session,
        factorIndex: 0,
        forceResendingToken: null,
      ),
    ).thenAnswer(
      (_) async => const PhoneOtpChallenge(
        verificationId: 'vid-123',
        phoneNumber: '+919876543210',
      ),
    );
    when(
      () => gateway.completeMfaSignIn(
        session: session,
        verificationId: 'vid-123',
        smsCode: '654321',
        autoVerifiedCredential: null,
      ),
    ).thenAnswer(
      (_) async => const AuthResult(
        token: 'jwt-mfa',
        provider: 'FIREBASE',
        displayName: 'Ananya',
        email: 'ananya@example.com',
      ),
    );

    final notifier = AuthNotifier(
      gateway: gateway,
      storage: storage,
      biometrics: biometrics,
    );

    final otpChallenge = await notifier.sendMfaSignInOtp(session: session);
    expect(otpChallenge.verificationId, 'vid-123');

    await notifier.completeMfaSignIn(
      session: session,
      verificationId: 'vid-123',
      smsCode: '654321',
    );

    expect(notifier.state.status, AuthStatus.authenticated);
    expect(notifier.state.bearerToken, 'jwt-mfa');
    expect(notifier.state.email, 'ananya@example.com');
  });

  testWidgets('AuthScreen opens SMS MFA verification sheet on MfaRequiredException',
      (tester) async {
    final session = _FakeMfaSession();
    when(
      () => gateway.signInWithEmailPassword(
        email: 'ananya@example.com',
        password: 'Password123!',
        createAccount: false,
        displayName: null,
      ),
    ).thenThrow(MfaRequiredException(session));

    when(
      () => gateway.sendMfaSignInOtp(
        session: session,
        factorIndex: 0,
        forceResendingToken: null,
      ),
    ).thenAnswer(
      (_) async => const PhoneOtpChallenge(
        verificationId: 'vid-sheet',
        phoneNumber: '+91••••••3210',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authGatewayProvider.overrideWithValue(gateway),
          secureStorageProvider.overrideWithValue(storage),
          biometricServiceProvider.overrideWithValue(biometrics),
          homeViewModelProvider.overrideWith(
            (ref) => HomeViewModel(
              repository: _MockPublicRepo(),
              storage: storage,
            ),
          ),
        ],
        child: const MaterialApp(
          home: AuthScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'ananya@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Password123!',
    );

    final signInButton = find.text('Sign In to Atelier');
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Verify SMS Code'), findsOneWidget);
    expect(find.textContaining('+91••••••3210'), findsOneWidget);
    expect(find.text('Verify & Sign In'), findsOneWidget);
  });
}
