import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/config/app_environment.dart';
import 'package:miss_karnataka_contestant/core/network/api_client.dart';
import 'package:miss_karnataka_contestant/core/network/interceptors.dart';
import 'package:miss_karnataka_contestant/features/application/data/models/application_models.dart';
import 'package:miss_karnataka_contestant/features/application/data/repositories/application_repository.dart';
import 'package:miss_karnataka_contestant/features/payments/data/repositories/payments_repository.dart';
import 'package:miss_karnataka_contestant/features/portfolio/data/repositories/media_repository.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions options,
    List<int>? bodyBytes,
  ) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chunks = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
    }
    return handler(options, chunks.isEmpty ? null : chunks);
  }
}

ResponseBody _jsonResponse(int status, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  test(
      'ApiClient attaches Bearer, Correlation ID, and refreshes on 401 once',
      () async {
    var tokenVersion = 1;
    var expiredCalls = 0;
    final observedHeaders = <Map<String, dynamic>>[];

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api/v1'));
    dio.httpClientAdapter = _StubAdapter((opts, _) async {
      observedHeaders.add(Map<String, dynamic>.from(opts.headers));
      if (opts.headers['Authorization'] == 'Bearer tok-1') {
        return _jsonResponse(401, {
          'error': {
            'code': 'UNAUTHENTICATED',
            'message': 'Expired',
            'requestId': 'r-401',
          },
        });
      }
      return _jsonResponse(200, {
        'data': {
          'id': 'app-1',
          'eventId': 'evt-1',
          'applicationState': 'DRAFT',
          'eligibilityState': 'PASSED',
          'identityVerificationState': 'NOT_STARTED',
          'reviewState': 'NOT_STARTED',
          'assets': [],
          'declarations': [],
        },
        'meta': {'requestId': 'r-ok', 'servedAt': '2026-12-07T09:00:00Z'},
      });
    });

    dio.interceptors.addAll([
      CorrelationIdInterceptor(),
      AuthInterceptor(
        dio: dio,
        tokenProvider: ({bool forceRefresh = false}) async {
          if (forceRefresh) tokenVersion = 2;
          return 'tok-$tokenVersion';
        },
        onSessionExpired: () async {
          expiredCalls += 1;
        },
      ),
    ]);

    final client = ApiClient(dio: dio, baseUrl: 'http://localhost:3000/api/v1');
    final repo = ApiApplicationRepository(client);

    final app = await repo.getMyApplication('evt-1');
    expect(app.id, 'app-1');
    expect(expiredCalls, 0);
    expect(observedHeaders.length, 2);
    expect(observedHeaders[0]['X-Request-Id'], startsWith('mob_'));
    expect(observedHeaders[1]['Authorization'], 'Bearer tok-2');
  });

  test('MediaRepository sends Idempotency-Key and raw octet-stream bytes',
      () async {
    final capturedRequests = <RequestOptions>[];
    final uploadedBytes = <int>[];

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api/v1'));
    dio.httpClientAdapter = _StubAdapter((opts, bytes) async {
      capturedRequests.add(opts);
      if (opts.path.endsWith('/content') && bytes != null) {
        uploadedBytes.addAll(bytes);
      }

      if (opts.path.endsWith('/media-upload-sessions')) {
        return _jsonResponse(201, {
          'data': {
            'sessionId': 'sess-1',
            'slot': 'CLOSE_UP',
            'state': 'AUTHORIZED',
            'expectedBytes': 4,
            'expiresAt': '2026-12-07T10:00:00Z',
          },
          'meta': {'requestId': 'r1', 'servedAt': '2026-12-07T09:00:00Z'},
        });
      }
      if (opts.path.endsWith('/content')) {
        return _jsonResponse(200, {
          'data': {
            'sessionId': 'sess-1',
            'state': 'RECEIVED',
            'receivedBytes': 4,
            'sha256': 'abcd',
          },
          'meta': {'requestId': 'r2', 'servedAt': '2026-12-07T09:00:00Z'},
        });
      }
      return _jsonResponse(200, {
        'data': {
          'assetId': 'asset-1',
          'versionId': 'ver-1',
          'versionNumber': 1,
          'state': 'PENDING_VALIDATION',
        },
        'meta': {'requestId': 'r3', 'servedAt': '2026-12-07T09:00:00Z'},
      });
    });

    final client = ApiClient(dio: dio, baseUrl: 'http://localhost:3000/api/v1');
    final mediaRepo = ApiMediaRepository(client);

    final session = await mediaRepo.createUploadSession(
      eventId: 'evt-1',
      applicationId: 'app-1',
      slot: AssetSlotType.closeUp,
      expectedBytes: 4,
      declaredMimeType: 'image/jpeg',
    );
    expect(session.sessionId, 'sess-1');
    expect(capturedRequests.first.headers['Idempotency-Key'], isNotEmpty);

    final receipt = await mediaRepo.uploadBinaryContent(
      sessionId: session.sessionId,
      bytes: Uint8List.fromList([1, 2, 3, 4]),
    );
    expect(receipt.receivedBytes, 4);
    expect(uploadedBytes, [1, 2, 3, 4]);
    expect(
      capturedRequests[1].headers[Headers.contentTypeHeader],
      'application/octet-stream',
    );

    final complete = await mediaRepo.completeUploadSession(session.sessionId);
    expect(complete.state, 'PENDING_VALIDATION');
  });

  test(
      'PaymentsRepository creates order with Idempotency-Key and downloads PDF receipt',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api/v1'));
    dio.httpClientAdapter = _StubAdapter((opts, _) async {
      if (opts.path.endsWith('/payment-orders')) {
        expect(opts.headers['Idempotency-Key'], isNotEmpty);
        return _jsonResponse(201, {
          'data': {
            'paymentId': 'pay-1',
            'provider': 'RAZORPAY',
            'providerOrderId': 'order_rzp_1',
            'amountPaise': 295000,
            'currency': 'INR',
            'state': 'ORDER_CREATED',
            'checkoutKeyId': 'rzp_test_123',
            'reused': false,
          },
          'meta': {'requestId': 'r1', 'servedAt': '2026-12-07T09:00:00Z'},
        });
      }
      if (opts.path.endsWith('/receipt')) {
        return ResponseBody.fromBytes(
          [0x25, 0x50, 0x44, 0x46],
          200,
          headers: {
            Headers.contentTypeHeader: ['application/pdf'],
          },
        );
      }
      return _jsonResponse(200, {
        'data': {
          'id': 'pay-1',
          'eventId': 'evt-1',
          'applicationId': 'app-1',
          'provider': 'RAZORPAY',
          'providerOrderId': 'order_rzp_1',
          'amountPaise': 295000,
          'currency': 'INR',
          'state': 'CAPTURED',
        },
        'meta': {'requestId': 'r2', 'servedAt': '2026-12-07T09:00:00Z'},
      });
    });

    final client = ApiClient(dio: dio, baseUrl: 'http://localhost:3000/api/v1');
    final payRepo = ApiPaymentsRepository(client);

    final order = await payRepo.createOrReuseOrder(
      eventId: 'evt-1',
      applicationId: 'app-1',
    );
    expect(order.amountPaise, 295000);
    expect(order.amountInr, 2950.0);

    final pdf = await payRepo.downloadReceiptPdf(order.paymentId);
    expect(pdf, [0x25, 0x50, 0x44, 0x46]);
  });

  test('AppEnvironment production/dev presets and URL normalization', () {
    final prodEnv = AppEnvironment.fromDartDefines(AppEnvName.production);
    expect(prodEnv.name, AppEnvName.production);
    expect(prodEnv.apiBaseUrl, 'https://api.femina.maxoratech.in/api/v1');
    expect(prodEnv.apiOrigin, 'https://api.femina.maxoratech.in');
    expect(prodEnv.healthLiveUrl, 'https://api.femina.maxoratech.in/health/live');
    expect(prodEnv.enableFirebase, isTrue);

    expect(
      AppEnvironment.normalizeApiBaseUrl(
        'https://api.femina.maxoratech.in/health/live',
      ),
      'https://api.femina.maxoratech.in/api/v1',
    );
    expect(
      AppEnvironment.normalizeApiBaseUrl('https://api.femina.maxoratech.in/'),
      'https://api.femina.maxoratech.in/api/v1',
    );

    final devEnv = AppEnvironment.fromDartDefines(AppEnvName.development);
    expect(devEnv.isDevelopment, isTrue);
    expect(devEnv.enableFirebase, isTrue);
    expect(devEnv.apiBaseUrl, endsWith(':3000/api/v1'));
  });

  test('ApiClient.checkHealthLive calls unprefixed /health/live cleanly', () async {
    Uri? capturedUri;
    Map<String, dynamic>? capturedExtra;
    final dio = Dio(BaseOptions(baseUrl: AppEnvironment.liveApiBaseUrl));
    dio.httpClientAdapter = _StubAdapter((opts, _) async {
      capturedUri = opts.uri;
      capturedExtra = opts.extra;
      return _jsonResponse(200, {
        'status': 'ok',
        'service': 'miss-karnataka-api',
        'timestamp': '2026-12-14T08:13:45.133Z',
      });
    });

    final client = ApiClient(
      dio: dio,
      baseUrl: AppEnvironment.liveApiBaseUrl,
    );
    final healthy = await client.checkHealthLive();

    expect(healthy, isTrue);
    expect(capturedUri?.toString(), 'https://api.femina.maxoratech.in/health/live');
    expect(capturedExtra?['requiresAuth'], isFalse);
  });
}
