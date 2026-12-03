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
  approveRefund: (eventId: string, refundId: string, stepUpToken: string) =>
    apiFetch<PaymentRefundRecord>(
      `/admin/events/${eventId}/refunds/${refundId}/approval`,
      { method: 'POST', stepUpToken }
    ),
  downloadReceipt: (paymentId: string) =>
    apiFetchBlob(`/payments/${paymentId}/receipt`)
};
