import { apiFetch, apiFetchBlob } from './api/api-client';
import type {
  InitiateRefundDto,
  PaymentOrderRecord,
  PaymentRefundRecord,
  PaymentState
} from './api/types';

export const paymentsService = {
  listPayments: (eventId: string, state?: PaymentState) => {
    const qs = state ? `?state=${encodeURIComponent(state)}` : '';
    return apiFetch<PaymentOrderRecord[]>(`/admin/events/${eventId}/payments${qs}`);
  },
  getPayment: (paymentId: string) =>
    apiFetch<PaymentOrderRecord>(`/payments/${paymentId}`),
  reconcilePayment: (eventId: string, paymentId: string) =>
    apiFetch<{ paymentId: string; providerStatus?: string; state: string }>(
      `/admin/events/${eventId}/payments/${paymentId}/reconciliation`,
      { method: 'POST' }
    ),
  initiateRefund: (eventId: string, paymentId: string, dto: InitiateRefundDto) =>
    apiFetch<PaymentRefundRecord>(
      `/admin/events/${eventId}/payments/${paymentId}/refunds`,
      { method: 'POST', body: dto }
    ),
  approveRefund: (eventId: string, refundId: string) =>
    apiFetch<PaymentRefundRecord>(
      `/admin/events/${eventId}/refunds/${refundId}/approval`,
      { method: 'POST' }
    ),
  rejectRefund: (
    eventId: string,
    refundId: string,
    reason: string,
    idempotencyKey = typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function'
      ? `refund_rej_${crypto.randomUUID()}`
      : `refund_rej_${Date.now()}_${Math.random().toString(16).slice(2)}`
  ) =>
    apiFetch<PaymentRefundRecord>(
      `/admin/events/${eventId}/refunds/${refundId}/rejection`,
      {
        method: 'POST',
        idempotencyKey,
        body: { reason }
      }
    ),
  downloadReceipt: (paymentId: string) =>
    apiFetchBlob(`/payments/${paymentId}/receipt`)
};
