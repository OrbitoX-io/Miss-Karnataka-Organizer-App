import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../config/app_environment.dart';
import '../errors/api_error.dart';
import '../errors/app_issues_provider.dart';
import '../errors/error_mapper.dart';
import 'api_envelope.dart';
import 'device_telemetry.dart';
import 'interceptors.dart';

/// Centralized Dio-backed API client respecting OpenAPI envelopes, App Check,
/// correlation IDs, Idempotency-Key, upload progress, and error mapping.
class ApiClient {
  ApiClient({
    required Dio dio,
    required this.baseUrl,
    this.onErrorRecorded,
  }) : _dio = dio;

  final Dio _dio;
  final String baseUrl;
  final void Function(ApiError error, String path)? onErrorRecorded;
  static const _uuid = Uuid();

  ApiError _mapAndRecord(DioException e, {String? path}) {
    final mapped = ErrorMapper.fromDioException(e);
    if (mapped.code != ApiErrorCode.cancelled) {
      final uri = e.requestOptions.uri;
      final source = uri.hasScheme ? uri.toString() : (path ?? e.requestOptions.path);
      onErrorRecorded?.call(mapped, source);
    }
    return mapped;
  }

  String generateIdempotencyKey() => _uuid.v4();

  String buildPublicMediaUrl(String publicAssetId) =>
      '$baseUrl/public/media/$publicAssetId/content';

  /// Probes the unprefixed liveness endpoint (`GET /health/live`).
  Future<bool> checkHealthLive({CancelToken? cancelToken}) async {
    try {
      final origin = AppEnvironment.originFromBaseUrl(baseUrl);
      final response = await _dio.getUri<dynamic>(
        Uri.parse('$origin/health/live'),
        cancelToken: cancelToken,
        options: Options(extra: {'requiresAuth': false}),
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final payload = raw['data'] is Map<String, dynamic>
            ? raw['data'] as Map<String, dynamic>
            : raw;
        return payload['status']?.toString().toLowerCase() == 'ok';
      }
      return false;
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: '/health/live');
    }
  }

  Future<T> get<T>(
    String path, {
    required T Function(dynamic json) parser,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      );
      return ApiEnvelope.parse<T>(response.data, parser).data;
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: path);
    }
  }

  Future<T> post<T>(
    String path, {
    required T Function(dynamic json) parser,
    Object? data,
    bool requiresAuth = true,
    bool idempotent = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  }) async {
    try {
      final headers = <String, dynamic>{};
      if (idempotent) {
        headers['Idempotency-Key'] = idempotencyKey ?? generateIdempotencyKey();
      }
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: Options(
          headers: headers,
          extra: {'requiresAuth': requiresAuth},
        ),
      );
      return ApiEnvelope.parse<T>(response.data, parser).data;
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: path);
    }
  }

  Future<T> patch<T>(
    String path, {
    required T Function(dynamic json) parser,
    Object? data,
    bool requiresAuth = true,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      );
      return ApiEnvelope.parse<T>(response.data, parser).data;
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: path);
    }
  }

  Future<void> delete(
    String path, {
    bool requiresAuth = true,
    CancelToken? cancelToken,
  }) async {
    try {
      await _dio.delete<dynamic>(
        path,
        cancelToken: cancelToken,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      );
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: path);
    }
  }

  /// Streams raw JPEG/PNG/PDF bytes to `PUT /media-upload-sessions/:sessionId/content`.
  Future<T> putBinary<T>(
    String path, {
    required Uint8List bytes,
    required T Function(dynamic json) parser,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        path,
        data: Stream.fromIterable([bytes]),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          headers: {
            Headers.contentTypeHeader: 'application/octet-stream',
            Headers.contentLengthHeader: bytes.length,
          },
          extra: {'requiresAuth': true},
        ),
      );
      return ApiEnvelope.parse<T>(response.data, parser).data;
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: path);
    }
  }

  /// Downloads private decrypted asset or PDF receipt bytes strictly in-memory.
  Future<Uint8List> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Cache-Control': 'no-store'},
          extra: {'requiresAuth': requiresAuth},
        ),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    } on DioException catch (e) {
      throw _mapAndRecord(e, path: path);
    }
  }
}

final tokenProviderCallbackProvider = Provider<TokenProvider>((ref) {
  return ({bool forceRefresh = false}) async => null;
});

final appCheckTokenProviderCallbackProvider =
    Provider<AppCheckTokenProvider>((ref) {
  return () async => null;
});

final sessionExpiredCallbackProvider = Provider<SessionExpiredHandler>((ref) {
  return () async {};
});

final deviceTelemetryServiceProvider = Provider<DeviceTelemetryService>((ref) {
  return DeviceTelemetryService();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final env = ref.watch(appEnvironmentProvider);
  final telemetryService = ref.watch(deviceTelemetryServiceProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: env.connectTimeout,
      receiveTimeout: env.receiveTimeout,
      sendTimeout: env.sendTimeout,
      validateStatus: (status) =>
          status != null && status >= 200 && status < 300,
    ),
  );

  dio.interceptors.addAll([
    CorrelationIdInterceptor(),
    DeviceTelemetryInterceptor(telemetryService),
    AppCheckInterceptor(ref.watch(appCheckTokenProviderCallbackProvider)),
    AuthInterceptor(
      dio: dio,
      tokenProvider: ref.watch(tokenProviderCallbackProvider),
      onSessionExpired: ref.watch(sessionExpiredCallbackProvider),
    ),
    SafeRetryInterceptor(dio),
  ]);

  return ApiClient(
    dio: dio,
    baseUrl: env.apiBaseUrl,
    onErrorRecorded: (error, path) {
      ref.read(appIssuesProvider.notifier).recordApiError(
            error,
            title: error.code == ApiErrorCode.appCheckFailed
                ? 'App Check Blocked Request'
                : 'API Request Failed',
            source: path,
          );
    },
  );
});
