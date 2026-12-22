import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_session.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/phone_number_utils.dart';
import 'package:miss_karnataka_contestant/core/authentication/registration_models.dart';
import 'package:miss_karnataka_contestant/core/authentication/registration_repository.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/screens/create_password_screen.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/screens/email_registration_screen.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/screens/registration_verify_screen.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/screens/social_phone_onboarding_screen.dart';
import 'package:miss_karnataka_contestant/features/authentication/presentation/view_models/registration_view_model.dart';
import 'package:miss_karnataka_contestant/features/identity_profile/presentation/widgets/kyc_verification_gate.dart';
import 'package:mocktail/mocktail.dart';

class _MockRegRepo extends Mock implements RegistrationRepository {}

class _MockAuthGateway extends Mock implements AuthGateway {}

class _MockSecureStorage extends Mock implements SecureStorageService {}

class _MockBiometrics extends Mock implements BiometricService {}

class _FakePhoneCred extends Fake implements fb.PhoneAuthCredential {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakePhoneCred());
  });

  group('PhoneNumberUtils', () {
    test('normalizes India and international phone numbers to E.164', () {
      expect(
        PhoneNumberUtils.normalizeToE164(rawInput: '98765 43210'),
        '+919876543210',
      );
      expect(
        PhoneNumberUtils.normalizeToE164(rawInput: '09876543210'),
        '+919876543210',
      );
      expect(
        PhoneNumberUtils.normalizeToE164(rawInput: '+44 7700 900077'),
        '+447700900077',
      );
      expect(
        PhoneNumberUtils.validate(rawInput: '9876543210'),
        isNull,
      );
      expect(
        PhoneNumberUtils.validate(rawInput: '12345'),
        isNotNull,
      );
    });

    test('masks email and phone safely', () {
      expect(PhoneNumberUtils.maskEmail('ananya@example.com'), 'an•••a@example.com');
      expect(PhoneNumberUtils.maskPhone('+919876543210'), contains('3210'));
      expect(PhoneNumberUtils.maskPhone('+919876543210'), contains('•'));
    });
  });

  group('PasswordPolicyResult', () {
    test('enforces min 8 chars without requiring uppercase/symbols', () {
      expect(PasswordPolicyResult.evaluate('short').meetsPolicy, isFalse);
      expect(PasswordPolicyResult.evaluate('lowercase').meetsPolicy, isTrue);
      expect(
        PasswordPolicyResult.evaluate('StrongPass99!').strengthScore,
        4,
      );
    });
  });

  group('AuthStatusSnapshot', () {
    test('parses social incomplete vs email deferred status', () {
      final incompleteSocial = AuthStatusSnapshot.fromJson({
        'id': 'u1',
        'email': 'priv@privaterelay.appleid.com',
        'emailVerified': true,
        'phoneVerified': false,
        'providers': ['apple.com'],
        'requiresPhoneVerification': true,
        'onboardingComplete': false,
      });
      expect(incompleteSocial.hasAppleProvider, isTrue);
      expect(incompleteSocial.requiresPhoneVerification, isTrue);
      expect(incompleteSocial.onboardingComplete, isFalse);

      final deferredEmail = AuthStatusSnapshot.fromJson({
        'id': 'u2',
        'displayName': 'Ananya',
        'email': 'ananya@example.com',
        'emailVerified': true,
        'phoneNumber': '+919876543210',
        'phoneVerified': false,
        'providers': ['password'],
        'requiresPhoneVerification': false,
        'onboardingComplete': true,
      });
      expect(deferredEmail.hasPasswordProvider, isTrue);
      expect(deferredEmail.requiresPhoneVerification, isFalse);
      expect(deferredEmail.onboardingComplete, isTrue);
    });
  });

  group('RegistrationViewModel (Path A)', () {
    late _MockRegRepo repo;
    late _MockAuthGateway gateway;
    late _MockSecureStorage storage;
    late _MockBiometrics biometrics;
    late AuthNotifier authNotifier;
    late RegistrationViewModel vm;

    setUp(() {
      repo = _MockRegRepo();
      gateway = _MockAuthGateway();
      storage = _MockSecureStorage();
      biometrics = _MockBiometrics();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      authNotifier = AuthNotifier(
        gateway: gateway,
        storage: storage,
        biometrics: biometrics,
      );
      vm = RegistrationViewModel(
        repository: repo,
        authGateway: gateway,
        authNotifier: authNotifier,
      );
    });

    test('deferred phone flow completes without calling linkPhoneCredential',
        () async {
      when(() => repo.requestEmailOtp(
            email: 'ananya@example.com',
            purpose: 'REGISTRATION',
          )).thenAnswer(
        (_) async => const EmailOtpChallenge(
          challengeId: 'ch-1',
          email: 'ananya@example.com',
          purpose: 'REGISTRATION',
          expiresInSeconds: 600,
          resendAfterSeconds: 60,
        ),
      );
      when(() => repo.verifyEmailOtp(
            email: 'ananya@example.com',
            challengeId: 'ch-1',
            code: '123456',
            purpose: 'REGISTRATION',
          )).thenAnswer(
        (_) async => const EmailOtpVerificationResult(
          verified: true,
          email: 'ananya@example.com',
          purpose: 'REGISTRATION',
          emailVerificationProof: 'proof-token-123456789012345678901234',
          expiresInSeconds: 900,
        ),
      );
      when(() => repo.completeEmailRegistration(
            fullName: 'Ananya Rao',
            email: 'ananya@example.com',
            emailVerificationProof: 'proof-token-123456789012345678901234',
            phoneNumber: '+919876543210',
            phoneDeferred: true,
            password: 'mysecretpassword',
            acceptTerms: true,
          )).thenAnswer(
        (_) async => const CompletedRegistrationResult(
          customToken: 'fb-custom-token',
          user: CompletedRegistrationUser(
            id: 'u1',
            displayName: 'Ananya Rao',
            email: 'ananya@example.com',
            emailVerified: true,
            phoneNumber: '+919876543210',
            phoneVerified: false,
            accountState: 'ACTIVE',
          ),
        ),
      );
      when(() => gateway.signInWithCustomToken('fb-custom-token')).thenAnswer(
        (_) async => const AuthResult(
          token: 'fb-id-token',
          provider: 'FIREBASE',
          email: 'ananya@example.com',
          emailVerified: true,
        ),
      );
      when(() => repo.getAuthStatus()).thenAnswer(
        (_) async => const AuthStatusSnapshot(
          id: 'u1',
          displayName: 'Ananya Rao',
          email: 'ananya@example.com',
          emailVerified: true,
          phoneNumber: '+919876543210',
          phoneVerified: false,
          accountState: 'ACTIVE',
          providers: ['password'],
          requiresPhoneVerification: false,
          onboardingComplete: true,
        ),
      );

      expect(
        await vm.submitDetailsAndRequestEmailOtp(
          fullName: 'Ananya Rao',
          email: 'ananya@example.com',
          rawPhone: '9876543210',
          country: CountryDialCode.india,
          acceptTerms: true,
        ),
        isTrue,
      );
      expect(await vm.verifyEmailOtp('123456'), isTrue);
      vm.deferPhoneVerification();
      expect(vm.state.canProceedToPassword, isTrue);
      expect(vm.state.phoneDeferred, isTrue);

      final ok = await vm.completeRegistration(password: 'mysecretpassword');
      expect(ok, isTrue);
      verifyNever(() => gateway.linkPhoneCredential(any()));
      expect(authNotifier.state.isAuthenticated, isTrue);
      expect(authNotifier.state.phoneVerified, isFalse);
      expect(vm.state.emailVerificationProof, isNull);
    });

    test('verified phone during Path A links retained PhoneAuthCredential',
        () async {
      final cred = _FakePhoneCred();
      when(() => repo.requestEmailOtp(
            email: 'kavya@example.com',
            purpose: 'REGISTRATION',
          )).thenAnswer(
        (_) async => const EmailOtpChallenge(
          challengeId: 'ch-2',
          email: 'kavya@example.com',
          purpose: 'REGISTRATION',
          expiresInSeconds: 600,
          resendAfterSeconds: 60,
        ),
      );
      when(() => repo.verifyEmailOtp(
            email: 'kavya@example.com',
            challengeId: 'ch-2',
            code: '654321',
            purpose: 'REGISTRATION',
          )).thenAnswer(
        (_) async => const EmailOtpVerificationResult(
          verified: true,
          email: 'kavya@example.com',
          purpose: 'REGISTRATION',
          emailVerificationProof: 'proof-token-abcdef123456789012345678',
          expiresInSeconds: 900,
        ),
      );
      when(() => gateway.requestPhoneOtpForLinking(
            phoneNumber: '+919876543211',
            forceResendingToken: null,
          )).thenAnswer(
        (_) async => const PhoneOtpChallenge(
          verificationId: 'ver-1',
          phoneNumber: '+919876543211',
        ),
      );
      when(() => gateway.buildPhoneCredential(
            verificationId: 'ver-1',
            smsCode: '111222',
          )).thenReturn(cred);
      when(() => repo.completeEmailRegistration(
            fullName: 'Kavya Nair',
            email: 'kavya@example.com',
            emailVerificationProof: 'proof-token-abcdef123456789012345678',
            phoneNumber: '+919876543211',
            phoneDeferred: false,
            password: 'password123',
            acceptTerms: true,
          )).thenAnswer(
        (_) async => const CompletedRegistrationResult(
          customToken: 'fb-custom-2',
          user: CompletedRegistrationUser(
            id: 'u2',
            displayName: 'Kavya Nair',
            email: 'kavya@example.com',
            emailVerified: true,
            phoneNumber: '+919876543211',
            phoneVerified: false,
            accountState: 'ACTIVE',
          ),
        ),
      );
      when(() => gateway.signInWithCustomToken('fb-custom-2')).thenAnswer(
        (_) async => const AuthResult(
          token: 'fb-id-2',
          provider: 'FIREBASE',
          email: 'kavya@example.com',
          emailVerified: true,
        ),
      );
      when(() => gateway.linkPhoneCredential(cred)).thenAnswer(
        (_) async => const AuthResult(
          token: 'fb-id-2-linked',
          provider: 'FIREBASE',
          email: 'kavya@example.com',
          phoneNumber: '+919876543211',
          emailVerified: true,
        ),
      );
      when(() => repo.syncVerifiedPhone()).thenAnswer(
        (_) async => const AuthStatusSnapshot(
          id: 'u2',
          displayName: 'Kavya Nair',
          email: 'kavya@example.com',
          emailVerified: true,
          phoneNumber: '+919876543211',
          phoneVerified: true,
          accountState: 'ACTIVE',
          providers: ['password', 'phone'],
          requiresPhoneVerification: false,
          onboardingComplete: true,
        ),
      );
      when(() => repo.getAuthStatus()).thenAnswer(
        (_) async => const AuthStatusSnapshot(
          id: 'u2',
          displayName: 'Kavya Nair',
          email: 'kavya@example.com',
          emailVerified: true,
          phoneNumber: '+919876543211',
          phoneVerified: true,
          accountState: 'ACTIVE',
          providers: ['password', 'phone'],
          requiresPhoneVerification: false,
          onboardingComplete: true,
        ),
      );

      await vm.submitDetailsAndRequestEmailOtp(
        fullName: 'Kavya Nair',
        email: 'kavya@example.com',
        rawPhone: '9876543211',
        country: CountryDialCode.india,
        acceptTerms: true,
      );
      await vm.verifyEmailOtp('654321');
      await vm.requestPhoneOtpNow();
      vm.confirmPhoneOtpCodeForLinking('111222');
      expect(vm.state.phoneVerifiedInSession, isTrue);

      final ok = await vm.completeRegistration(password: 'password123');
      expect(ok, isTrue);
      verify(() => gateway.linkPhoneCredential(cred)).called(1);
      verify(() => repo.syncVerifiedPhone()).called(1);
      expect(authNotifier.state.phoneVerified, isTrue);
      expect(vm.state.phoneCredentialInMemory, isNull);
    });
  });

  group('Auth flow widgets', () {
    testWidgets('Screen A1 renders contact fields and validates before OTP',
        (tester) async {
      final gateway = _MockAuthGateway();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authGatewayProvider.overrideWithValue(gateway)],
          child: const MaterialApp(home: EmailRegistrationScreen()),
        ),
      );
      expect(find.text('Tell us about you'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('+91'), findsOneWidget);
      expect(find.text('OR SIGN UP WITH'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('Screen A2/A3 shows Required email and Optional phone cards',
        (tester) async {
      final gateway = _MockAuthGateway();
      final repo = _MockRegRepo();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      when(() => repo.requestEmailOtp(
            email: any(named: 'email'),
            purpose: any(named: 'purpose'),
          )).thenAnswer(
        (_) async => const EmailOtpChallenge(
          challengeId: 'ch-x',
          email: 'test@example.com',
          purpose: 'REGISTRATION',
          expiresInSeconds: 600,
          resendAfterSeconds: 60,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          authGatewayProvider.overrideWithValue(gateway),
          registrationRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await container
          .read(registrationViewModelProvider.notifier)
          .submitDetailsAndRequestEmailOtp(
            fullName: 'Ananya',
            email: 'test@example.com',
            rawPhone: '9876543210',
            country: CountryDialCode.india,
            acceptTerms: true,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: RegistrationVerifyScreen()),
        ),
      );

      expect(find.text('REQUIRED'), findsOneWidget);
      expect(find.text('OPTIONAL'), findsOneWidget);
      expect(find.text('Verify phone now'), findsOneWidget);
      expect(find.text("I'll do this later"), findsOneWidget);
    });

    testWidgets('Screen A4 renders password strength meter and checklist',
        (tester) async {
      final gateway = _MockAuthGateway();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authGatewayProvider.overrideWithValue(gateway)],
          child: const MaterialApp(home: CreatePasswordScreen()),
        ),
      );
      expect(find.text('At least 8 characters (required)'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
    });

    testWidgets(
        'Path B social onboarding asks for missing name and NEVER asks password',
        (tester) async {
      final gateway = _MockAuthGateway();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      final storage = _MockSecureStorage();
      final biometrics = _MockBiometrics();
      final notifier = AuthNotifier(
        gateway: gateway,
        storage: storage,
        biometrics: biometrics,
      )..state = const AuthSession(
          status: AuthStatus.authenticated,
          bearerToken: 'tok',
          email: 'relay@privaterelay.appleid.com',
          emailVerified: true,
          phoneVerified: false,
          providers: ['apple.com'],
          onboardingComplete: false,
          requiresPhoneVerification: true,
        );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authGatewayProvider.overrideWithValue(gateway),
            authProvider.overrideWith((_) => notifier),
          ],
          child: const MaterialApp(home: SocialPhoneOnboardingScreen()),
        ),
      );

      expect(find.text('Secure your account'), findsOneWidget);
      expect(find.text('Verify Now'), findsOneWidget);
      expect(find.text("I'll Do This Later"), findsOneWidget);
      // Missing Apple name prompts for Full Name
      expect(find.text('Full Name'), findsOneWidget);
      // Must NOT ask for password
      expect(find.textContaining('Password'), findsNothing);
    });

    testWidgets('KycVerificationGate enforces email && phone verification',
        (tester) async {
      final gateway = _MockAuthGateway();
      final repo = _MockRegRepo();
      final storage = _MockSecureStorage();
      final biometrics = _MockBiometrics();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());

      AuthNotifier makeAuth() => AuthNotifier(
            gateway: gateway,
            storage: storage,
            biometrics: biometrics,
          )..state = const AuthSession(
              status: AuthStatus.authenticated,
              bearerToken: 'tok',
              email: 'ananya@example.com',
              emailVerified: true,
              phoneVerified: false,
            );

      // Scenario B: email verified, phone unverified -> blocked
      when(() => repo.getAuthStatus()).thenAnswer(
        (_) async => const AuthStatusSnapshot(
          id: 'u1',
          email: 'ananya@example.com',
          emailVerified: true,
          phoneVerified: false,
          accountState: 'ACTIVE',
          providers: ['password'],
          requiresPhoneVerification: false,
          onboardingComplete: true,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authGatewayProvider.overrideWithValue(gateway),
            registrationRepositoryProvider.overrideWithValue(repo),
            authProvider.overrideWith((_) => makeAuth()),
          ],
          child: const MaterialApp(
            home: KycVerificationGate(child: Text('KYC_CHILD_OK')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Verify your mobile number'), findsOneWidget);
      expect(find.text('Verify Phone Number'), findsOneWidget);
      expect(find.text('KYC_CHILD_OK'), findsNothing);

      // Scenario C: phone verified, email unverified -> blocked
      when(() => repo.getAuthStatus()).thenAnswer(
        (_) async => const AuthStatusSnapshot(
          id: 'u1',
          email: 'ananya@example.com',
          emailVerified: false,
          phoneNumber: '+919876543210',
          phoneVerified: true,
          accountState: 'ACTIVE',
          providers: ['apple.com', 'phone'],
          requiresPhoneVerification: false,
          onboardingComplete: true,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            authGatewayProvider.overrideWithValue(gateway),
            registrationRepositoryProvider.overrideWithValue(repo),
            authProvider.overrideWith((_) => makeAuth()),
          ],
          child: const MaterialApp(
            home: KycVerificationGate(child: Text('KYC_CHILD_OK')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Verify your email address'), findsOneWidget);
      expect(find.text('Verify Email Address'), findsOneWidget);
      expect(find.text('KYC_CHILD_OK'), findsNothing);

      // Scenario A: both verified -> renders child
      when(() => repo.getAuthStatus()).thenAnswer(
        (_) async => const AuthStatusSnapshot(
          id: 'u1',
          email: 'ananya@example.com',
          emailVerified: true,
          phoneNumber: '+919876543210',
          phoneVerified: true,
          accountState: 'ACTIVE',
          providers: ['google.com', 'phone'],
          requiresPhoneVerification: false,
          onboardingComplete: true,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            authGatewayProvider.overrideWithValue(gateway),
            registrationRepositoryProvider.overrideWithValue(repo),
            authProvider.overrideWith((_) => makeAuth()),
          ],
          child: const MaterialApp(
            home: KycVerificationGate(child: Text('KYC_CHILD_OK')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('KYC_CHILD_OK'), findsOneWidget);
    });
  });
}
