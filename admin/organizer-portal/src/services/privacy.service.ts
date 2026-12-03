import { apiFetch } from './api/api-client';
import type { PrivacyActionDto, PrivacyRequestRecord } from './api/types';

export const privacyService = {
  listPrivacyRequests: () =>
    apiFetch<PrivacyRequestRecord[]>('/admin/privacy-requests'),
  handlePrivacyAction: (
    requestId: string,
    dto: PrivacyActionDto,
    stepUpToken: string
  ) =>
    apiFetch<PrivacyRequestRecord>(`/admin/privacy-requests/${requestId}/actions`, {
      method: 'POST',
      stepUpToken,
      body: dto
    })
};
