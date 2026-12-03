import { apiFetch, apiFetchBlob } from './api/api-client';
import type { IdentityVerificationDto } from './api/types';

export const identityService = {
  issueIdentityDocumentAccessTicket: (
    eventId: string,
    applicationId: string,
    purpose: string,
    stepUpToken: string
  ) =>
    apiFetch<{ assetId: string; ticket: string; expiresInSeconds: number }>(
      `/admin/events/${eventId}/applications/${applicationId}/identity-document-access`,
      {
        method: 'POST',
        stepUpToken,
        body: { purpose }
      }
    ),
  fetchIdentityDocumentBlob: (assetId: string, ticket: string) =>
    apiFetchBlob(
      `/assets/${assetId}/content?ticket=${encodeURIComponent(ticket)}&variant=original`,
      { skipAuth: true }
    ),
  verifyIdentity: (
    eventId: string,
    applicationId: string,
    dto: IdentityVerificationDto,
    stepUpToken: string
  ) =>
    apiFetch<{ id: string; identityVerificationState: string; reviewState: string }>(
      `/admin/events/${eventId}/applications/${applicationId}/identity-verifications`,
      {
        method: 'POST',
        stepUpToken,
        body: dto
      }
    )
};
