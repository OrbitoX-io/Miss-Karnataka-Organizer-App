import 'package:flutter/foundation.dart';

/// Canonical API error codes aligned with `@mk/shared-types` `ErrorCode`.
enum ApiErrorCode {
  unauthenticated('UNAUTHENTICATED'),
  permissionDenied('PERMISSION_DENIED'),
  notFound('NOT_FOUND'),
  invalidArgument('INVALID_ARGUMENT'),
  validationFailed('VALIDATION_FAILED'),
  failedPrecondition('FAILED_PRECONDITION'),
  alreadyExists('ALREADY_EXISTS'),
  stateConflict('STATE_CONFLICT'),
  resourceExhausted('RESOURCE_EXHAUSTED'),
  paymentPending('PAYMENT_PENDING'),
  paymentNotVerified('PAYMENT_NOT_VERIFIED'),
  paymentAmountMismatch('PAYMENT_AMOUNT_MISMATCH'),
  uploadSessionExpired('UPLOAD_SESSION_EXPIRED'),
  uploadInvalid('UPLOAD_INVALID'),
  appCheckFailed('APP_CHECK_FAILED'),
  idempotencyConflict('IDEMPOTENCY_CONFLICT'),
  internal('INTERNAL'),
  serviceUnavailable('SERVICE_UNAVAILABLE'),
  networkUnavailable('NETWORK_UNAVAILABLE'),
  timeout('TIMEOUT'),
  cancelled('CANCELLED'),
  unknown('UNKNOWN');

  const ApiErrorCode(this.wireValue);
  final String wireValue;

  static ApiErrorCode fromWire(String? raw) {
    if (raw == null) return ApiErrorCode.unknown;
    for (final code in ApiErrorCode.values) {
      if (code.wireValue == raw) return code;
    }
    return ApiErrorCode.unknown;
  }
}

/// Typed application exception mapped from API ErrorEnvelope or transport failures.
@immutable
class ApiError implements Exception {
  const ApiError({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
    this.fieldErrors = const {},
    this.isRecoverable = true,
    this.isOffline = false,
  });

  final ApiErrorCode code;
  final String message;
  final int? statusCode;
  final String? requestId;
  final Map<String, List<String>> fieldErrors;
  final bool isRecoverable;
  final bool isOffline;

  bool get isAuthError =>
      code == ApiErrorCode.unauthenticated ||
      code == ApiErrorCode.appCheckFailed;

  bool get isNotFound => code == ApiErrorCode.notFound;

  bool get isRateLimited => code == ApiErrorCode.resourceExhausted;

  String? firstFieldError(String field) {
    final list = fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  @override
  String toString() =>
      'ApiError(code=${code.wireValue}, status=$statusCode, requestId=$requestId, message=$message)';
}
