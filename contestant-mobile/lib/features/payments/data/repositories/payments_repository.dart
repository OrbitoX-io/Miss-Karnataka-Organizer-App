import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../models/payment_models.dart';

abstract class PaymentsRepository {
  Future<PaymentOrderCreation> createOrReuseOrder({
    required String eventId,
    required String applicationId,
  });

  Future<PaymentStatusModel> getPaymentStatus(String paymentId);

  Future<PaymentStatusModel> confirmCheckout({
    required String paymentId,
    required String providerOrderId,
    required String providerPaymentId,
    required String signature,
  });

  Future<Uint8List> downloadReceiptPdf(String paymentId);
}

class ApiPaymentsRepository implements PaymentsRepository {
  ApiPaymentsRepository(this._client);

  final ApiClient _client;

  @override
  Future<PaymentOrderCreation> createOrReuseOrder({
    required String eventId,
    required String applicationId,
  }) {
    return _client.post(
      '/events/$eventId/applications/$applicationId/payment-orders',
      idempotent: true,
      parser: (json) =>
          PaymentOrderCreation.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<PaymentStatusModel> getPaymentStatus(String paymentId) {
    return _client.get(
      '/payments/$paymentId',
      parser: (json) =>
          PaymentStatusModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<PaymentStatusModel> confirmCheckout({
    required String paymentId,
    required String providerOrderId,
    required String providerPaymentId,
    required String signature,
  }) {
    return _client.post(
      '/payments/$paymentId/checkout-confirmations',
      data: {
        'providerOrderId': providerOrderId,
        'providerPaymentId': providerPaymentId,
        'signature': signature,
      },
      parser: (json) =>
          PaymentStatusModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<Uint8List> downloadReceiptPdf(String paymentId) {
    return _client.getBytes('/payments/$paymentId/receipt');
  }
}

final paymentsRepositoryProvider = Provider<PaymentsRepository>((ref) {
  return ApiPaymentsRepository(ref.watch(apiClientProvider));
});
