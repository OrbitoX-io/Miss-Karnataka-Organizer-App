import 'dart:io';
import 'package:dio/dio.dart';
import 'api_error.dart';

/// Maps Dio exceptions and backend ErrorEnvelope payloads into typed [ApiError]s.
class ErrorMapper {
  const ErrorMapper._();

  static ApiError fromObject(Object error) {
    if (error is ApiError) return error;
    if (error is DioException) return fromDioException(error);
    return const ApiError(
      code: ApiErrorCode.unknown,
      message: 'Something unexpected happened. Please try again.',
    );
  }

  static ApiError fromDioException(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return const ApiError(
        code: ApiErrorCode.cancelled,
        message: 'Request was cancelled.',
      );
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ApiError(
        code: ApiErrorCode.timeout,
        message: 'Connection timed out. Please check your internet and retry.',
        isOffline: true,
      );
    }

    if (error.type == DioExceptionType.badCertificate ||
        error.error is HandshakeException ||
        error.error is TlsException) {
      return ApiError(
        code: ApiErrorCode.networkUnavailable,
        message:
            'Secure TLS connection failed while reaching the server (${error.error ?? error.type.name}).',
        isOffline: true,
      );
    }

    if (error.type == DioExceptionType.connectionError ||
        error.error is SocketException) {
      return const ApiError(
        code: ApiErrorCode.networkUnavailable,
        message:
            'Unable to reach Miss Karnataka servers. Please check your connection.',
        isOffline: true,
      );
    }

    final response = error.response;
    if (response != null) {
      return fromResponse(response.statusCode, response.data);
    }

    final detail = error.error ??
        (error.message?.trim().isNotEmpty == true ? error.message : null);
    return ApiError(
      code: ApiErrorCode.networkUnavailable,
      message: detail != null
          ? 'Network error occurred while communicating with the server ($detail).'
          : 'Network error occurred while communicating with the server.',
      isOffline: true,
    );
  }

  static ApiError fromResponse(int? statusCode, dynamic data) {
    if (data is Map<String, dynamic> && data['error'] is Map<String, dynamic>) {
      final err = data['error'] as Map<String, dynamic>;
      final rawCode = err['code']?.toString();
      final code = ApiErrorCode.fromWire(rawCode);
      final rawMessage = err['message']?.toString().trim();
      final requestId = err['requestId']?.toString();

      final parsedFieldErrors = <String, List<String>>{};
      if (err['fieldErrors'] is Map) {
        final rawFields = err['fieldErrors'] as Map;
        for (final entry in rawFields.entries) {
          final key = entry.key.toString();
          if (entry.value is List) {
            parsedFieldErrors[key] =
                (entry.value as List).map((e) => e.toString()).toList();
          }
        }
      }

      return ApiError(
        code: code,
        message: (rawMessage != null && rawMessage.isNotEmpty)
            ? rawMessage
            : _defaultMessageForStatus(statusCode, code),
        statusCode: statusCode,
        requestId: requestId,
        fieldErrors: parsedFieldErrors,
        isRecoverable: code != ApiErrorCode.permissionDenied &&
            code != ApiErrorCode.internal,
      );
    }

    final fallbackCode = switch (statusCode) {
      401 => ApiErrorCode.unauthenticated,
      403 => ApiErrorCode.permissionDenied,
      404 => ApiErrorCode.notFound,
      409 => ApiErrorCode.stateConflict,
      413 => ApiErrorCode.uploadInvalid,
      422 => ApiErrorCode.failedPrecondition,
      429 => ApiErrorCode.resourceExhausted,
      503 => ApiErrorCode.serviceUnavailable,
      _ => ApiErrorCode.unknown,
    };

    return ApiError(
      code: fallbackCode,
      message: _defaultMessageForStatus(statusCode, fallbackCode),
      statusCode: statusCode,
      isRecoverable: statusCode != 403,
    );
  }

  static String _defaultMessageForStatus(int? status, ApiErrorCode code) {
    return switch (code) {
      ApiErrorCode.unauthenticated =>
        'Your session has expired. Please sign in again.',
      ApiErrorCode.permissionDenied =>
        'You do not have permission to perform this action.',
      ApiErrorCode.appCheckFailed =>
        'App attestation verification failed. Please update or restart the app.',
      ApiErrorCode.resourceExhausted =>
        'Too many requests. Please wait a moment before trying again.',
      ApiErrorCode.uploadSessionExpired =>
        'Your upload session expired. Please start a fresh upload.',
      ApiErrorCode.paymentPending =>
        'Payment confirmation is pending from Razorpay. Please check status shortly.',
      ApiErrorCode.serviceUnavailable =>
        'Service is temporarily unavailable. Please try again soon.',
      _ => status != null && status >= 500
          ? 'Server error ($status). Please try again shortly.'
          : 'Request could not be completed.',
    };
  }
}
