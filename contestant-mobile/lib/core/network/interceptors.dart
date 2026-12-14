import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

typedef TokenProvider = Future<String?> Function({bool forceRefresh});
typedef AppCheckTokenProvider = Future<String?> Function();
typedef SessionExpiredHandler = Future<void> Function();

/// Attaches a unique correlation ID (`X-Request-Id`) to every API request.
class CorrelationIdInterceptor extends Interceptor {
  CorrelationIdInterceptor([Uuid? uuid]) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent('X-Request-Id', () => 'mob_${_uuid.v4()}');
    options.headers.putIfAbsent('Accept', () => 'application/json');
    handler.next(options);
  }
}

/// Attaches Firebase App Check attestation token when enabled and available.
class AppCheckInterceptor extends Interceptor {
  AppCheckInterceptor(this._provider, {this.onTokenResolved});

  final AppCheckTokenProvider _provider;
  final void Function(String token)? onTokenResolved;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAppCheck'] == true) {
      handler.next(options);
      return;
    }
    try {
      final token = await _provider();
      if (token != null && token.isNotEmpty) {
        options.headers['X-Firebase-AppCheck'] = token;
        onTokenResolved?.call(token);
      }
    } catch (_) {
      // Never crash public endpoints in dev/monitor mode if App Check fails locally;
      // server enforces APP_CHECK_MODE=enforce in staging/production.
    }
    handler.next(options);
  }
}

/// Attaches `Authorization: Bearer <token>` and handles 401 refresh-and-retry once.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenProvider tokenProvider,
    required SessionExpiredHandler onSessionExpired,
  })  : _dio = dio,
        _tokenProvider = tokenProvider,
        _onSessionExpired = onSessionExpired;

  final Dio _dio;
  final TokenProvider _tokenProvider;
  final SessionExpiredHandler _onSessionExpired;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['requiresAuth'] == false) {
      handler.next(options);
      return;
    }

    final token = await _tokenProvider(forceRefresh: false);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final alreadyRetried = err.requestOptions.extra['authRetried'] == true;
    final requiresAuth = err.requestOptions.extra['requiresAuth'] != false;

    if (status == 401 && requiresAuth && !alreadyRetried) {
      final refreshed = await _tokenProvider(forceRefresh: true);
      if (refreshed != null && refreshed.isNotEmpty) {
        final retryOptions = err.requestOptions;
        retryOptions.extra['authRetried'] = true;
        retryOptions.headers['Authorization'] = 'Bearer $refreshed';
        try {
          final response = await _dio.fetch<dynamic>(retryOptions);
          handler.resolve(response);
          return;
        } on DioException catch (retryErr) {
          if (retryErr.response?.statusCode == 401) {
            await _onSessionExpired();
          }
          handler.next(retryErr);
          return;
        }
      } else {
        await _onSessionExpired();
      }
    }

    handler.next(err);
  }
}

/// Retries idempotent GET requests up to 2 times on transient network or 503 errors.
class SafeRetryInterceptor extends Interceptor {
  SafeRetryInterceptor(this._dio, {this.maxRetries = 2});

  final Dio _dio;
  final int maxRetries;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final opts = err.requestOptions;
    final isGet = opts.method.toUpperCase() == 'GET';
    final attempt = (opts.extra['retryAttempt'] as int?) ?? 0;
    final status = err.response?.statusCode;
    final isTransient = err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError ||
        status == 503;

    if (isGet && isTransient && attempt < maxRetries) {
      opts.extra['retryAttempt'] = attempt + 1;
      await Future<void>.delayed(Duration(milliseconds: 280 * (attempt + 1)));
      try {
        final response = await _dio.fetch<dynamic>(opts);
        handler.resolve(response);
        return;
      } on DioException catch (retryErr) {
        handler.next(retryErr);
        return;
      }
    }

    handler.next(err);
  }
}
