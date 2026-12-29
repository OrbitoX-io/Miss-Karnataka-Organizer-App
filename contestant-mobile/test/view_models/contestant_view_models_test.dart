import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_provider.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_session.dart';
import 'package:miss_karnataka_contestant/core/authentication/biometric_service.dart';
import 'package:miss_karnataka_contestant/core/errors/api_error.dart';
import 'package:miss_karnataka_contestant/core/notifications/fcm_push_service.dart';
import 'package:miss_karnataka_contestant/core/state/async_state.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/application/presentation/view_models/application_view_model.dart';
import 'package:miss_karnataka_contestant/features/notifications/presentation/view_models/notifications_view_model.dart';
import 'package:miss_karnataka_contestant/features/payments/data/models/payment_models.dart';
import 'package:miss_karnataka_contestant/features/payments/data/repositories/payments_repository.dart';
import 'package:miss_karnataka_contestant/features/payments/data/services/razorpay_checkout_service.dart';
import 'package:miss_karnataka_contestant/features/payments/presentation/view_models/payments_view_model.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/models/media_models.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';
import 'package:miss_karnataka_contestant/features/portfolio/presentation/view_models/media_upload_view_model.dart';
import 'package:miss_karnataka_contestant/features/profile/data/models/account_models.dart';
import 'package:miss_karnataka_contestant/features/profile/data/repositories/account_repository.dart';
import 'package:miss_karnataka_contestant/features/profile/presentation/view_models/profile_view_model.dart';
import 'package:mocktail/mocktail.dart';

class _InMemoryStoragePort implements SecureStoragePort {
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

class MockAuthGateway extends Mock implements AuthGateway {}

class MockBiometrics extends Mock implements BiometricService {}

class MockAppRepo extends Mock implements ApplicationRepository {}

class MockMediaRepo extends Mock implements MediaRepository {}

class MockPaymentsRepo extends Mock implements PaymentsRepository {}

class MockCheckoutPort extends Mock implements PaymentCheckoutPort {}

class MockAccountRepo extends Mock implements AccountRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(AssetSlotType.closeUp);
    registerFallbackValue(
      const EligibilityEvaluationInput(
        dateOfBirth: '2003-01-01',
        heightCm: 165,
        nationalityCategory: 'INDIAN_CITIZEN',
        maritalStatus: 'UNMARRIED',
        karnatakaConnection: 'BIRTH',
        declarations: ['ELIGIBILITY_TRUE'],
      ),
    );
  });

  group('AuthNotifier', () {
    test('restores session, handles biometric lock, logout, and expiry',
        () async {
      final storage = SecureStorageService(_InMemoryStoragePort());
      await storage.saveSession(
        token: 'jwt-123',
        provider: 'FIREBASE',
        displayName: 'Ananya',
      );
      await storage.setBiometricEnabled(true);

      final gateway = MockAuthGateway();
      final bio = MockBiometrics();
      when(() => gateway.idTokenChanges())
          .thenAnswer((_) => const Stream<String?>.empty());
      when(() => gateway.getCurrentToken(forceRefresh: false))
          .thenAnswer((_) async => 'jwt-123');
      when(() => gateway.sendPasswordResetEmail(any()))
          .thenAnswer((_) async {});
      when(() => gateway.signOut()).thenAnswer((_) async {});
      when(() => bio.isSupported()).thenAnswer((_) async => true);
      when(() => bio.authenticate()).thenAnswer((_) async => true);

      final notifier = AuthNotifier(
        gateway: gateway,
        storage: storage,
        biometrics: bio,
      );

      await notifier.restoreSession();
      expect(notifier.state.status, AuthStatus.lockedBiometric);

      final unlocked = await notifier.unlockWithBiometrics();
      expect(unlocked, isTrue);
      expect(notifier.state.status, AuthStatus.authenticated);

      await notifier.handleSessionExpired();
      expect(notifier.state.status, AuthStatus.expired);

      await notifier.logout();
      expect(notifier.state.status, AuthStatus.unauthenticated);
    });
  });

  group('ApplicationViewModel', () {
    test(
        'loads missing application cleanly, evaluates eligibility, creates draft, and submits',
        () async {
      final repo = MockAppRepo();
      final rules = EligibilityRules(
        id: 'r1',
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
        rulesTextVersion: 'v1',
      );

      when(() => repo.getEligibilityRules('evt-1'))
          .thenAnswer((_) async => rules);
      when(() => repo.getMyApplication('evt-1')).thenThrow(
        const ApiError(code: ApiErrorCode.notFound, message: 'No active app'),
      );

      final vm = ApplicationViewModel(repo);
      await vm.loadForEvent('evt-1', isAuthenticated: true);
      expect(vm.state, isA<LoadedState<ApplicationDashboardData>>());
      expect(vm.state.dataOrNull?.application, isNull);

      const eval = EligibilityEvaluationResult(
        ruleVersionId: 'r1',
        versionNumber: 1,
        outcome: 'PASSED',
        ageAtCutoff: 23,
        reasonCodes: [],
      );
      const draft = ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        assets: [],
        acceptedDeclarationCodes: {'ELIGIBILITY_TRUE'},
      );
      const journey = ApplicationJourney(
        applicationId: 'app-1',
        applicationState: 'DRAFT',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        nextAction: 'COMPLETE_DRAFT_AND_UPLOADS',
        assets: [],
        timeline: [],
        notifications: [],
      );

      when(() => repo.evaluateEligibility('evt-1', any()))
          .thenAnswer((_) async => eval);
      when(() => repo.createOrResumeApplication('evt-1',
              eligibility: any(named: 'eligibility')))
          .thenAnswer((_) async => draft);
      when(() => repo.getJourney('evt-1', 'app-1'))
          .thenAnswer((_) async => journey);

      final result = await vm.evaluateAndStartApplication(
        eventId: 'evt-1',
        input: const EligibilityEvaluationInput(
          dateOfBirth: '2003-05-14',
          heightCm: 168,
          nationalityCategory: 'INDIAN_CITIZEN',
          maritalStatus: 'UNMARRIED',
          karnatakaConnection: 'BIRTH',
          declarations: ['ELIGIBILITY_TRUE'],
        ),
      );
      expect(result?.canStartApplication, isTrue);
      expect(vm.state.dataOrNull?.application?.id, 'app-1');

      const submittedFree = ApplicationModel(
        id: 'app-1',
        eventId: 'evt-1',
        contestantCode: 'MK27-FREE01',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'NOT_STARTED',
        reviewState: 'NOT_STARTED',
        assets: [],
        acceptedDeclarationCodes: {'ELIGIBILITY_TRUE'},
      );
      when(() => repo.submitForPayment('evt-1', 'app-1'))
          .thenAnswer((_) async => submittedFree);
      when(() => repo.getJourney('evt-1', 'app-1')).thenAnswer(
        (_) async => const ApplicationJourney(
          applicationId: 'app-1',
          contestantCode: 'MK27-FREE01',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          identityVerificationState: 'NOT_STARTED',
          reviewState: 'NOT_STARTED',
          nextAction: 'WAIT_FOR_ORGANIZER_UPDATE',
          assets: [],
          timeline: [],
          notifications: [],
        ),
      );

      final submittedOk = await vm.submitForPayment(
        eventId: 'evt-1',
        applicationId: 'app-1',
      );
      expect(submittedOk, isTrue);
      expect(vm.state.dataOrNull?.application?.isSubmitted, isTrue);
      expect(vm.state.dataOrNull?.application?.contestantCode, 'MK27-FREE01');
    });
  });

  group('MediaUploadViewModel', () {
    test('executes 3-step upload and polling to AVAILABLE_FOR_REVIEW',
        () async {
      final repo = MockMediaRepo();
      when(
        () => repo.createUploadSession(
          eventId: 'evt-1',
          applicationId: 'app-1',
          slot: AssetSlotType.closeUp,
          expectedBytes: 4,
          declaredMimeType: 'image/jpeg',
        ),
      ).thenAnswer(
        (_) async => MediaUploadSession(
          sessionId: 'sess-1',
          slot: AssetSlotType.closeUp,
          state: 'AUTHORIZED',
          expectedBytes: 4,
          expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        ),
      );
      when(
        () => repo.uploadBinaryContent(
          sessionId: 'sess-1',
          bytes: any(named: 'bytes'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => const MediaUploadContentReceipt(
          sessionId: 'sess-1',
          state: 'RECEIVED',
          receivedBytes: 4,
          sha256: 'abc',
        ),
      );
      when(() => repo.completeUploadSession('sess-1')).thenAnswer(
        (_) async => const MediaCompleteResult(
          assetId: 'asset-1',
          versionId: 'v1',
          versionNumber: 1,
          state: 'PENDING_VALIDATION',
        ),
      );
      when(() => repo.getAssetMetadata('asset-1')).thenAnswer(
        (_) async => const AssetMetadataDetail(
          id: 'asset-1',
          applicationId: 'app-1',
          eventId: 'evt-1',
          slot: AssetSlotType.closeUp,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
      );
      when(() => repo.fetchPrivatePreviewBytes('asset-1'))
          .thenAnswer((_) async => Uint8List.fromList([9, 8, 7]));

      final vm = MediaUploadViewModel(repo);
      final ok = await vm.uploadSlotBytes(
        eventId: 'evt-1',
        applicationId: 'app-1',
        slot: AssetSlotType.closeUp,
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        mimeType: 'image/jpeg',
      );
      expect(ok, isTrue);
      expect(
        vm.stateFor(AssetSlotType.closeUp).phase,
        SlotUploadPhase.completed,
      );
    });

    test(
        'returns false and surfaces validationFailureMessage when server rejects',
        () async {
      final repo = MockMediaRepo();
      when(
        () => repo.createUploadSession(
          eventId: 'evt-1',
          applicationId: 'app-1',
          slot: AssetSlotType.closeUp,
          expectedBytes: 4,
          declaredMimeType: 'image/jpeg',
        ),
      ).thenAnswer(
        (_) async => MediaUploadSession(
          sessionId: 'sess-rej',
          slot: AssetSlotType.closeUp,
          state: 'AUTHORIZED',
          expectedBytes: 4,
          expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        ),
      );
      when(
        () => repo.uploadBinaryContent(
          sessionId: 'sess-rej',
          bytes: any(named: 'bytes'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => const MediaUploadContentReceipt(
          sessionId: 'sess-rej',
          state: 'RECEIVED',
          receivedBytes: 4,
          sha256: 'abc',
        ),
      );
      when(() => repo.completeUploadSession('sess-rej')).thenAnswer(
        (_) async => const MediaCompleteResult(
          assetId: 'asset-rej',
          versionId: 'v1',
          versionNumber: 1,
          state: 'PENDING_VALIDATION',
        ),
      );
      when(() => repo.getAssetMetadata('asset-rej')).thenAnswer(
        (_) async => AssetMetadataDetail.fromJson(const {
          'id': 'asset-rej',
          'applicationId': 'app-1',
          'eventId': 'evt-1',
          'slot': 'CLOSE_UP',
          'state': 'REJECTED',
          'reviewState': 'NOT_UPLOADED',
          'reviewFeedback': null,
          'validationState': 'FAILED',
          'validationFailureCode': 'SECURITY_SCAN_UNAVAILABLE',
          'validationFailureMessage':
              'Security scanning service is temporarily unavailable. Please try uploading again shortly.',
          'failureSource': 'AUTOMATED_VALIDATION',
        }),
      );

      final vm = MediaUploadViewModel(repo);
      var settledCalled = false;
      final ok = await vm.uploadSlotBytes(
        eventId: 'evt-1',
        applicationId: 'app-1',
        slot: AssetSlotType.closeUp,
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        mimeType: 'image/jpeg',
        pollDelays: const [Duration(milliseconds: 1)],
        onValidationSettled: () => settledCalled = true,
      );

      expect(ok, isFalse);
      expect(settledCalled, isTrue);
      final state = vm.stateFor(AssetSlotType.closeUp);
      expect(state.phase, SlotUploadPhase.failed);
      expect(state.failureCode, 'SECURITY_SCAN_UNAVAILABLE');
      expect(
        state.errorMessage,
        'Security scanning service is temporarily unavailable. Please try uploading again shortly.',
      );
      expect(state.previewBytes, isNotNull);
    });

    test('transitions unsettled polling to idle instead of completed',
        () async {
      final repo = MockMediaRepo();
      when(
        () => repo.createUploadSession(
          eventId: 'evt-1',
          applicationId: 'app-1',
          slot: AssetSlotType.closeUp,
          expectedBytes: 4,
          declaredMimeType: 'image/jpeg',
        ),
      ).thenAnswer(
        (_) async => MediaUploadSession(
          sessionId: 'sess-pending',
          slot: AssetSlotType.closeUp,
          state: 'AUTHORIZED',
          expectedBytes: 4,
          expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        ),
      );
      when(
        () => repo.uploadBinaryContent(
          sessionId: 'sess-pending',
          bytes: any(named: 'bytes'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => const MediaUploadContentReceipt(
          sessionId: 'sess-pending',
          state: 'RECEIVED',
          receivedBytes: 4,
          sha256: 'abc',
        ),
      );
      when(() => repo.completeUploadSession('sess-pending')).thenAnswer(
        (_) async => const MediaCompleteResult(
          assetId: 'asset-pending',
          versionId: 'v1',
          versionNumber: 1,
          state: 'PENDING_VALIDATION',
        ),
      );
      when(() => repo.getAssetMetadata('asset-pending')).thenAnswer(
        (_) async => const AssetMetadataDetail(
          id: 'asset-pending',
          applicationId: 'app-1',
          eventId: 'evt-1',
          slot: AssetSlotType.closeUp,
          state: 'PENDING_VALIDATION',
          reviewState: 'NOT_UPLOADED',
        ),
      );

      final vm = MediaUploadViewModel(repo);
      var settledCalled = false;
      final ok = await vm.uploadSlotBytes(
        eventId: 'evt-1',
        applicationId: 'app-1',
        slot: AssetSlotType.closeUp,
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        mimeType: 'image/jpeg',
        pollDelays: const [Duration(milliseconds: 1)],
        onValidationSettled: () => settledCalled = true,
      );

      expect(ok, isTrue);
      expect(settledCalled, isTrue);
      final state = vm.stateFor(AssetSlotType.closeUp);
      expect(state.phase, SlotUploadPhase.idle);
      expect(state.previewBytes, isNotNull);
    });

    test('cancelling mid-upload resets slot to idle without marking completed or calling settled',
        () async {
      final repo = MockMediaRepo();
      when(
        () => repo.createUploadSession(
          eventId: 'evt-1',
          applicationId: 'app-1',
          slot: AssetSlotType.closeUp,
          expectedBytes: 4,
          declaredMimeType: 'image/jpeg',
        ),
      ).thenAnswer(
        (_) async => MediaUploadSession(
          sessionId: 'sess-cancel',
          slot: AssetSlotType.closeUp,
          state: 'AUTHORIZED',
          expectedBytes: 4,
          expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        ),
      );
      when(
        () => repo.uploadBinaryContent(
          sessionId: 'sess-cancel',
          bytes: any(named: 'bytes'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => const MediaUploadContentReceipt(
          sessionId: 'sess-cancel',
          state: 'RECEIVED',
          receivedBytes: 4,
          sha256: 'abc',
        ),
      );
      when(() => repo.completeUploadSession('sess-cancel')).thenAnswer(
        (_) async => const MediaCompleteResult(
          assetId: 'asset-cancel',
          versionId: 'v1',
          versionNumber: 1,
          state: 'PENDING_VALIDATION',
        ),
      );
      when(() => repo.getAssetMetadata('asset-cancel')).thenAnswer(
        (_) async => const AssetMetadataDetail(
          id: 'asset-cancel',
          applicationId: 'app-1',
          eventId: 'evt-1',
          slot: AssetSlotType.closeUp,
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'PENDING_REVIEW',
        ),
      );

      final vm = MediaUploadViewModel(repo);
      var settledCalled = false;
      final uploadFuture = vm.uploadSlotBytes(
        eventId: 'evt-1',
        applicationId: 'app-1',
        slot: AssetSlotType.closeUp,
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        mimeType: 'image/jpeg',
        pollDelays: const [Duration(milliseconds: 80)],
        onValidationSettled: () => settledCalled = true,
      );

      await Future<void>.delayed(const Duration(milliseconds: 20));
      vm.cancelUpload(AssetSlotType.closeUp);
      final ok = await uploadFuture;

      expect(ok, isFalse);
      expect(settledCalled, isFalse);
      verifyNever(() => repo.getAssetMetadata('asset-cancel'));
      final state = vm.stateFor(AssetSlotType.closeUp);
      expect(state.phase, SlotUploadPhase.idle);
      expect(state.previewBytes, isNull);
    });
  });

  group('PaymentsViewModel', () {
    test(
        'prepares order, runs Razorpay checkout, and confirms capture on server',
        () async {
      final repo = MockPaymentsRepo();
      final checkout = MockCheckoutPort();

      const created = PaymentOrderCreation(
        paymentId: 'pay-1',
        provider: 'RAZORPAY',
        providerOrderId: 'order_123',
        amountPaise: 295000,
        currency: 'INR',
        state: 'ORDER_CREATED',
        checkoutKeyId: 'rzp_test_abc',
      );
      const pending = PaymentStatusModel(
        id: 'pay-1',
        eventId: 'evt-1',
        applicationId: 'app-1',
        provider: 'RAZORPAY',
        providerOrderId: 'order_123',
        amountPaise: 295000,
        currency: 'INR',
        state: 'ORDER_CREATED',
      );
      const captured = PaymentStatusModel(
        id: 'pay-1',
        eventId: 'evt-1',
        applicationId: 'app-1',
        provider: 'RAZORPAY',
        providerOrderId: 'order_123',
        providerPaymentId: 'pay_rzp_999',
        amountPaise: 295000,
        currency: 'INR',
        state: 'CAPTURED',
        receipt: ReceiptInfo(id: 'rcpt-1', receiptNumber: 'MK-2027-0001'),
      );

      when(() =>
              repo.createOrReuseOrder(eventId: 'evt-1', applicationId: 'app-1'))
          .thenAnswer((_) async => created);
      when(() => repo.getPaymentStatus('pay-1'))
          .thenAnswer((_) async => pending);
      when(
        () => checkout.openCheckout(
          keyId: 'rzp_test_abc',
          orderId: 'order_123',
          amountPaise: 295000,
          currency: 'INR',
          name: 'Miss Karnataka',
          description: any(named: 'description'),
          prefillContact: any(named: 'prefillContact'),
          prefillEmail: any(named: 'prefillEmail'),
        ),
      ).thenAnswer(
        (_) async => const CheckoutCallbackPayload(
          orderId: 'order_123',
          paymentId: 'pay_rzp_999',
          signature: 'sig_xyz',
        ),
      );
      when(
        () => repo.confirmCheckout(
          paymentId: 'pay-1',
          providerOrderId: 'order_123',
          providerPaymentId: 'pay_rzp_999',
          signature: 'sig_xyz',
        ),
      ).thenAnswer((_) async => captured);

      final vm = PaymentsViewModel(repository: repo, checkoutPort: checkout);
      final ok = await vm.launchAndVerifyCheckout(
        eventId: 'evt-1',
        applicationId: 'app-1',
        editionTitle: 'Miss Karnataka 2027',
      );

      expect(ok, isTrue);
      expect(vm.state.dataOrNull?.isCaptured, isTrue);
      expect(
          vm.state.dataOrNull?.status?.receipt?.receiptNumber, 'MK-2027-0001');
    });
  });

  group('NotificationsViewModel', () {
    test('deduplicates notifications and persists read/unread state', () async {
      final storage = SecureStorageService(_InMemoryStoragePort());
      final accountRepo = MockAccountRepo();
      final vm = NotificationsViewModel(
        accountRepository: accountRepo,
        storage: storage,
      );

      final journey = ApplicationJourney(
        applicationId: 'app-1',
        applicationState: 'SUBMITTED',
        eligibilityState: 'PASSED',
        identityVerificationState: 'PENDING_REVIEW',
        reviewState: 'IN_REVIEW',
        nextAction: 'WAIT_FOR_ORGANIZER_UPDATE',
        assets: const [],
        timeline: const [],
        notifications: [
          JourneyNotificationItem(
            notificationId: 'camp-1',
            campaignId: 'camp-1',
            title: 'Payment Confirmed',
            body: 'Download your receipt.',
            channel: 'FCM',
            sentAt: DateTime.utc(2026, 12, 7),
          ),
        ],
      );

      await vm.syncFromJourney(journey);
      expect(vm.state.unreadCount, 1);

      await vm.markAsRead('camp-1');
      expect(vm.state.unreadCount, 0);

      vm.setFilter(NotificationFilter.unread);
      expect(vm.state.visibleItems, isEmpty);
    });

    test('syncFromServer merges server notifications and calls markNotificationRead for UUIDs', () async {
      final storage = SecureStorageService(_InMemoryStoragePort());
      final accountRepo = MockAccountRepo();
      const uuidId = '11111111-1111-4111-8111-111111111111';
      when(() => accountRepo.listNotifications(limit: 50)).thenAnswer(
        (_) async => ServerNotificationsPage(
          unreadCount: 1,
          items: [
            ServerUserNotification(
              id: uuidId,
              category: 'GREETING',
              title: 'Welcome to Miss Karnataka!',
              body: 'Your account is ready.',
              deepLinkPath: '/home',
              channel: 'FCM',
              createdAt: DateTime.utc(2026, 12, 17),
            ),
          ],
        ),
      );
      when(() => accountRepo.markNotificationRead(uuidId)).thenAnswer((_) async {});

      final vm = NotificationsViewModel(
        accountRepository: accountRepo,
        storage: storage,
      );

      await vm.syncFromServer();
      expect(vm.state.items.length, 1);
      expect(vm.state.items.first.deepLinkPath, '/home');
      expect(vm.state.unreadCount, 1);

      await vm.markAsRead(uuidId);
      expect(vm.state.unreadCount, 0);
      verify(() => accountRepo.markNotificationRead(uuidId)).called(1);
    });

    test('FcmPushService.resolveDeepLink honors explicit deepLinkPath and category fallbacks', () {
      expect(
        FcmPushService.resolveDeepLink(
          data: {'deepLinkPath': '/journey/portfolio', 'category': 'REVIEW'},
        ),
        '/journey/portfolio',
      );
      expect(
        FcmPushService.resolveDeepLink(data: {'category': 'PAYMENT'}),
        '/journey/payment',
      );
      expect(
        FcmPushService.resolveDeepLink(data: {'category': 'KYC'}),
        '/profile/kyc-status',
      );
      expect(
        FcmPushService.resolveDeepLink(
          title: 'Welcome to Miss Karnataka!',
          body: 'Get started',
        ),
        '/home',
      );
    });

    test('deduplicates foreground push and journey items against canonical server notifications', () async {
      final storage = SecureStorageService(_InMemoryStoragePort());
      final accountRepo = MockAccountRepo();
      const serverUuid = '22222222-2222-4222-8222-222222222222';
      const kycServerUuid = '33333333-3333-4333-8333-333333333333';
      const campaignUuid = '44444444-4444-4444-8444-444444444444';

      when(() => accountRepo.listNotifications(limit: 50)).thenAnswer(
        (_) async => ServerNotificationsPage(
          unreadCount: 2,
          items: [
            ServerUserNotification(
              id: serverUuid,
              campaignId: campaignUuid,
              category: 'ANNOUNCEMENT',
              title: 'Audition Schedule Live',
              body: 'Check your city slot.',
              channel: 'FCM',
              createdAt: DateTime.utc(2026, 12, 18, 10, 0),
            ),
            ServerUserNotification(
              id: kycServerUuid,
              category: 'KYC',
              title: 'KYC Verified!',
              body: 'Your government photo ID has been verified.',
              deepLinkPath: '/profile/kyc-status',
              channel: 'FCM',
              createdAt: DateTime.utc(2026, 12, 18, 9, 0),
            ),
          ],
        ),
      );

      final vm = NotificationsViewModel(
        accountRepository: accountRepo,
        storage: storage,
      );

      // Foreground campaign push arrives using campaignUuid + category before server sync
      await vm.ingestPushMessage(
        notificationId: campaignUuid,
        campaignId: campaignUuid,
        category: 'PAYMENT',
        title: 'Audition Schedule Live',
        body: 'Check your city slot.',
      );
      expect(vm.state.items.first.deepLinkPath, '/journey/payment');

      await vm.syncFromServer();
      await vm.syncFromJourney(
        ApplicationJourney(
          applicationId: 'app-1',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          identityVerificationState: 'VERIFIED',
          reviewState: 'IN_REVIEW',
          nextAction: 'WAIT_FOR_ORGANIZER_UPDATE',
          assets: const [],
          timeline: const [],
          notifications: [
            JourneyNotificationItem(
              notificationId: campaignUuid,
              campaignId: campaignUuid,
              title: 'Audition Schedule Live',
              body: 'Check your city slot.',
              channel: 'FCM',
              sentAt: DateTime.utc(2026, 12, 18, 10, 0),
            ),
            JourneyNotificationItem(
              notificationId: 'kyc-event-1',
              campaignId: 'kyc-event-1',
              title: 'KYC Verified!',
              body: 'Your government photo ID has been verified.',
              channel: 'IN_APP',
              sentAt: DateTime.utc(2026, 12, 18, 9, 0),
            ),
          ],
        ),
      );

      expect(vm.state.items.length, 2);
      expect(vm.state.items.map((e) => e.id), containsAll([serverUuid, kycServerUuid]));
    });
  });

  group('ProfileViewModel optimistic switch', () {
    test('updateConsent flips switch state immediately and rolls back on failure',
        () async {
      final storage = SecureStorageService(_InMemoryStoragePort());
      final accountRepo = MockAccountRepo();
      final biometrics = MockBiometrics();

      const account = ContestantAccount(
        id: 'usr-1',
        externalAuthProvider: 'FIREBASE',
        displayName: 'Ananya',
        phoneVerified: true,
        emailVerified: false,
        accountState: 'ACTIVE',
        consents: [],
      );

      when(() => accountRepo.getMe()).thenAnswer((_) async => account);
      when(() => accountRepo.listPrivacyRequests())
          .thenAnswer((_) async => const []);
      when(() => biometrics.isSupported()).thenAnswer((_) async => false);

      final vm = ProfileViewModel(
        repository: accountRepo,
        storage: storage,
        biometrics: biometrics,
      );
      await vm.load();

      final pending = Completer<ContestantAccount>();
      when(
        () => accountRepo.updateMe(
          consentType: 'MARKETING_OPT_IN',
          policyVersion: 'v2027.1',
          consentGranted: true,
        ),
      ).thenAnswer((_) => pending.future);

      final future = vm.updateConsent(
        consentType: 'MARKETING_OPT_IN',
        granted: true,
      );

      // Immediately updated synchronously before network responds (zero lag).
      expect(
        vm.state.dataOrNull?.account.latestConsentGranted('MARKETING_OPT_IN'),
        isTrue,
      );
      expect(vm.state, isA<LoadedState<ProfileDashboardData>>());

      pending.completeError(Exception('Network error'));
      final ok = await future;
      expect(ok, isFalse);
      expect(
        vm.state.dataOrNull?.account.latestConsentGranted('MARKETING_OPT_IN'),
        isFalse,
      );
    });
  });
}
