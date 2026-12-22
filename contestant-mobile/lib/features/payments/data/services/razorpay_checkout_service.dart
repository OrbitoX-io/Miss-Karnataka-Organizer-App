import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:razorpay_flutter/razorpay_flutter.dart'; // Disabled: payments not required

class CheckoutCallbackPayload {
  const CheckoutCallbackPayload({
    required this.orderId,
    required this.paymentId,
    required this.signature,
  });

  final String orderId;
  final String paymentId;
  final String signature;
}

class CheckoutFailure implements Exception {
  const CheckoutFailure(this.message, {this.code});
  final String message;
  final int? code;

  @override
  String toString() => message;
}

abstract class PaymentCheckoutPort {
  Future<CheckoutCallbackPayload> openCheckout({
    required String keyId,
    required String orderId,
    required int amountPaise,
    required String currency,
    required String name,
    required String description,
    String? prefillContact,
    String? prefillEmail,
  });
}

class RazorpayCheckoutAdapter implements PaymentCheckoutPort {
  @override
  Future<CheckoutCallbackPayload> openCheckout({
    required String keyId,
    required String orderId,
    required int amountPaise,
    required String currency,
    required String name,
    required String description,
    String? prefillContact,
    String? prefillEmail,
  }) {
    // Razorpay checkout disabled — payments are not required.
    return Future.error(
      const CheckoutFailure(
        'Online payments are currently disabled.',
      ),
    );
    /*
    if (keyId.trim().isEmpty) {
      return Future.error(
        const CheckoutFailure(
          'Razorpay checkout key is not configured on the backend environment.',
        ),
      );
    }

    final razorpay = Razorpay();
    final completer = Completer<CheckoutCallbackPayload>();

    void cleanup() => razorpay.clear();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse res) {
      cleanup();
      if (!completer.isCompleted) {
        completer.complete(
          CheckoutCallbackPayload(
            orderId: res.orderId ?? orderId,
            paymentId: res.paymentId ?? '',
            signature: res.signature ?? '',
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse res) {
      cleanup();
      if (!completer.isCompleted) {
        completer.completeError(
          CheckoutFailure(
            res.message ?? 'Payment cancelled or failed.',
            code: res.code,
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});

    razorpay.open({
      'key': keyId,
      'amount': amountPaise,
      'currency': currency,
      'order_id': orderId,
      'name': name,
      'description': description,
      'prefill': {
        if (prefillContact != null) 'contact': prefillContact,
        if (prefillEmail != null) 'email': prefillEmail,
      },
      'theme': {'color': '#28192F'},
    });

    return completer.future;
    */
  }
}

final paymentCheckoutPortProvider = Provider<PaymentCheckoutPort>((ref) {
  return RazorpayCheckoutAdapter();
});
