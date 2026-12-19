import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/api_error.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/state/async_state.dart';
import '../../data/models/payment_models.dart';
import '../../data/repositories/payments_repository.dart';
import '../../data/services/razorpay_checkout_service.dart';

@immutable
class PaymentFlowData {
  const PaymentFlowData({
    this.order,
    this.status,
    this.receiptBytes,
  });

  final PaymentOrderCreation? order;
  final PaymentStatusModel? status;
  final Uint8List? receiptBytes;

  int? get authoritativeAmountPaise =>
      status?.amountPaise ?? order?.amountPaise;

  String get currency => status?.currency ?? order?.currency ?? 'INR';

  bool get isCaptured => status?.isCaptured == true;

  PaymentFlowData copyWith({
    PaymentOrderCreation? order,
    PaymentStatusModel? status,
    Uint8List? receiptBytes,
  }) {
    return PaymentFlowData(
      order: order ?? this.order,
      status: status ?? this.status,
      receiptBytes: receiptBytes ?? this.receiptBytes,
    );
  }
}

class PaymentsViewModel extends StateNotifier<ViewState<PaymentFlowData>> {
  PaymentsViewModel({
    required PaymentsRepository repository,
    required PaymentCheckoutPort checkoutPort,
  })  : _repo = repository,
        _checkoutPort = checkoutPort,
        super(const InitialState());

  final PaymentsRepository _repo;
  final PaymentCheckoutPort _checkoutPort;

  Future<PaymentOrderCreation?> prepareOrder({
    required String eventId,
    required String applicationId,
  }) async {
    final prev = state.dataOrNull ?? const PaymentFlowData();
    state = SubmittingState(
      data: prev,
      message: 'Fetching authoritative INR fee & order from server...',
    );

    try {
      final order = await _repo.createOrReuseOrder(
        eventId: eventId,
        applicationId: applicationId,
      );
      final status = await _repo.getPaymentStatus(order.paymentId);
      final updated = prev.copyWith(order: order, status: status);
      state = LoadedState(updated);
      return order;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
      return null;
    }
  }

  Future<bool> launchAndVerifyCheckout({
    required String eventId,
    required String applicationId,
    required String editionTitle,
    String? prefillContact,
    String? prefillEmail,
  }) async {
    var current = state.dataOrNull ?? const PaymentFlowData();
    var order = current.order;
    if (order == null) {
      order = await prepareOrder(
        eventId: eventId,
        applicationId: applicationId,
      );
      if (order == null) return false;
      current = state.dataOrNull ?? PaymentFlowData(order: order);
    }

    state = SubmittingState(
      data: current,
      message: 'Opening Razorpay checkout...',
    );

    try {
      final callback = await _checkoutPort.openCheckout(
        keyId: order.checkoutKeyId,
        orderId: order.providerOrderId,
        amountPaise: order.amountPaise,
        currency: order.currency,
        name: 'Miss Karnataka',
        description: '$editionTitle Registration Fee',
        prefillContact: prefillContact,
        prefillEmail: prefillEmail,
      );

      state = SubmittingState(
        data: current,
        message: 'Verifying payment signature with Miss Karnataka API...',
      );

      final verified = await _repo.confirmCheckout(
        paymentId: order.paymentId,
        providerOrderId: callback.orderId,
        providerPaymentId: callback.paymentId,
        signature: callback.signature,
      );

      state = SuccessState(
        current.copyWith(status: verified),
        message: verified.isCaptured
            ? 'Registration payment verified and captured.'
            : 'Payment state: ${verified.state}',
      );
      return verified.isCaptured;
    } on CheckoutFailure catch (e) {
      state = RecoverableErrorState(
        ApiError(
          code: ApiErrorCode.paymentPending,
          message: e.message,
        ),
        previousData: current,
      );
      return false;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: current,
      );
      return false;
    }
  }

  Future<void> refreshStatus(String paymentId) async {
    final prev = state.dataOrNull ?? const PaymentFlowData();
    state =
        SubmittingState(data: prev, message: 'Refreshing payment status...');
    try {
      final status = await _repo.getPaymentStatus(paymentId);
      state = LoadedState(prev.copyWith(status: status));
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
    }
  }

  void clear() {
    state = const InitialState();
  }

  Future<Uint8List?> fetchReceipt(String paymentId) async {
    final prev = state.dataOrNull ?? const PaymentFlowData();
    try {
      final bytes = await _repo.downloadReceiptPdf(paymentId);
      state = LoadedState(prev.copyWith(receiptBytes: bytes));
      return bytes;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
      return null;
    }
  }
}

final paymentsViewModelProvider =
    StateNotifierProvider<PaymentsViewModel, ViewState<PaymentFlowData>>((ref) {
  return PaymentsViewModel(
    repository: ref.watch(paymentsRepositoryProvider),
    checkoutPort: ref.watch(paymentCheckoutPortProvider),
  );
});
