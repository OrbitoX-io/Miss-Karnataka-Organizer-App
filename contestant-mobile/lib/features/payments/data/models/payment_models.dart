import 'package:flutter/foundation.dart';

@immutable
class PaymentOrderCreation {
  const PaymentOrderCreation({
    required this.paymentId,
    required this.provider,
    required this.providerOrderId,
    required this.amountPaise,
    required this.currency,
    required this.state,
    required this.checkoutKeyId,
    this.reused = false,
  });

  final String paymentId;
  final String provider;
  final String providerOrderId;
  final int amountPaise;
  final String currency;
  final String state;
  final String checkoutKeyId;
  final bool reused;

  double get amountInr => amountPaise / 100.0;

  factory PaymentOrderCreation.fromJson(Map<String, dynamic> json) {
    return PaymentOrderCreation(
      paymentId: json['paymentId']?.toString() ?? '',
      provider: json['provider']?.toString() ?? 'RAZORPAY',
      providerOrderId: json['providerOrderId']?.toString() ?? '',
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      currency: json['currency']?.toString() ?? 'INR',
      state: json['state']?.toString() ?? 'ORDER_CREATED',
      checkoutKeyId: json['checkoutKeyId']?.toString() ?? '',
      reused: json['reused'] == true,
    );
  }
}

@immutable
class ReceiptInfo {
  const ReceiptInfo({
    required this.id,
    required this.receiptNumber,
    this.issuedAt,
  });

  final String id;
  final String receiptNumber;
  final DateTime? issuedAt;

  factory ReceiptInfo.fromJson(Map<String, dynamic> json) {
    return ReceiptInfo(
      id: json['id']?.toString() ?? '',
      receiptNumber: json['receiptNumber']?.toString() ?? '',
      issuedAt: json['issuedAt'] != null
          ? DateTime.tryParse(json['issuedAt'].toString())
          : null,
    );
  }
}

@immutable
class PaymentStatusModel {
  const PaymentStatusModel({
    required this.id,
    required this.eventId,
    required this.applicationId,
    required this.provider,
    required this.providerOrderId,
    this.providerPaymentId,
    required this.amountPaise,
    required this.currency,
    required this.state,
    this.capturedAt,
    this.receipt,
  });

  final String id;
  final String eventId;
  final String applicationId;
  final String provider;
  final String providerOrderId;
  final String? providerPaymentId;
  final int amountPaise;
  final String currency;
  final String
      state; // ORDER_CREATED | PENDING | AUTHORIZED | CAPTURED | FAILED | ...
  final DateTime? capturedAt;
  final ReceiptInfo? receipt;

  bool get isCaptured => state == 'CAPTURED';
  bool get isFailed => state == 'FAILED' || state == 'EXCEPTION';
  double get amountInr => amountPaise / 100.0;

  factory PaymentStatusModel.fromJson(Map<String, dynamic> json) {
    return PaymentStatusModel(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      applicationId: json['applicationId']?.toString() ?? '',
      provider: json['provider']?.toString() ?? 'RAZORPAY',
      providerOrderId: json['providerOrderId']?.toString() ?? '',
      providerPaymentId: json['providerPaymentId']?.toString(),
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      currency: json['currency']?.toString() ?? 'INR',
      state: json['state']?.toString() ?? 'ORDER_CREATED',
      capturedAt: json['capturedAt'] != null
          ? DateTime.tryParse(json['capturedAt'].toString())
          : null,
      receipt: json['receipt'] is Map<String, dynamic>
          ? ReceiptInfo.fromJson(json['receipt'] as Map<String, dynamic>)
          : null,
    );
  }
}
