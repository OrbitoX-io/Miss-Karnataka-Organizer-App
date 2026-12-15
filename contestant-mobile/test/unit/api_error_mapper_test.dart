import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/errors/api_error.dart';
import 'package:miss_karnataka_contestant/core/errors/error_mapper.dart';
import 'package:miss_karnataka_contestant/core/network/api_envelope.dart';

void main() {
  group('ApiEnvelope', () {
    test('parses canonical { data, meta } envelope', () {
      final env = ApiEnvelope.parse<String>(
        {
          'data': 'ok',
          'meta': {
            'requestId': 'req_123',
            'servedAt': '2026-12-07T09:00:00.000Z',
          },
        },
        (json) => json as String,
      );

      expect(env.data, 'ok');
      expect(env.meta.requestId, 'req_123');
      expect(env.meta.servedAt, isNotNull);
    });
  });

  group('ErrorMapper', () {
    test(
        'maps backend ErrorEnvelope with code, message, fieldErrors, and requestId',
        () {
      final err = ErrorMapper.fromResponse(400, {
        'error': {
          'code': 'VALIDATION_FAILED',
          'message': 'Draft validation failed.',
          'fieldErrors': {
            'fullName': ['fullName must be at least 2 characters'],
          },
          'requestId': 'req_abc',
        },
      });

      expect(err.code, ApiErrorCode.validationFailed);
      expect(err.message, 'Draft validation failed.');
      expect(err.requestId, 'req_abc');
      expect(err.firstFieldError('fullName'), contains('2 characters'));
    });

    test('maps timeout and socket exceptions as offline recoverable errors',
        () {
      final timeoutErr = ErrorMapper.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/events'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(timeoutErr.code, ApiErrorCode.timeout);
      expect(timeoutErr.isOffline, isTrue);

      final socketErr = ErrorMapper.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/events'),
          type: DioExceptionType.connectionError,
          error: const SocketException('No route to host'),
        ),
      );
      expect(socketErr.code, ApiErrorCode.networkUnavailable);
      expect(socketErr.isOffline, isTrue);

      final tlsErr = ErrorMapper.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/health/live'),
          type: DioExceptionType.unknown,
          error: const HandshakeException('Connection terminated during handshake'),
        ),
      );
      expect(tlsErr.code, ApiErrorCode.networkUnavailable);
      expect(tlsErr.message, contains('TLS'));
      expect(tlsErr.message, contains('HandshakeException'));

      final unknownErr = ErrorMapper.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/health/live'),
          type: DioExceptionType.unknown,
          error: const HttpException('Unexpected EOF'),
        ),
      );
      expect(unknownErr.code, ApiErrorCode.networkUnavailable);
      expect(unknownErr.message, contains('Unexpected EOF'));
    });

    test('maps AppCheck, UploadSessionExpired, and PaymentAmountMismatch codes',
        () {
      expect(
        ErrorMapper.fromResponse(401, {
          'error': {
            'code': 'APP_CHECK_FAILED',
            'message': 'Invalid token',
            'requestId': 'r1'
          },
        }).code,
        ApiErrorCode.appCheckFailed,
      );
      expect(
        ErrorMapper.fromResponse(409, {
          'error': {
            'code': 'UPLOAD_SESSION_EXPIRED',
            'message': 'Expired',
            'requestId': 'r2'
          },
        }).code,
        ApiErrorCode.uploadSessionExpired,
      );
      expect(
        ErrorMapper.fromResponse(422, {
          'error': {
            'code': 'PAYMENT_AMOUNT_MISMATCH',
            'message': 'Mismatch',
            'requestId': 'r3'
          },
        }).code,
        ApiErrorCode.paymentAmountMismatch,
      );
    });
  });
}
