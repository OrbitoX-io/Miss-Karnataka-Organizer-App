import { apiFetch, apiFetchBlob } from './api/api-client';
import type { IdentityVerificationDto } from './api/types';

export const identityService = {
  issueIdentityDocumentAccessTicket: (
    eventId: string,
    applicationId: string,
    purpose: string
  ) =>
    apiFetch<{ assetId: string; ticket: string; expiresInSeconds: number }>(
      `/admin/events/${eventId}/applications/${applicationId}/identity-document-access`,
      {
        method: 'POST',
        body: { purpose }
      }
    ),
  fetchIdentityDocumentBlob: (assetId: string, ticket: string) =>
    apiFetchBlob(
      `/assets/${assetId}/content?ticket=${encodeURIComponent(ticket)}&variant=original`,
      { skipAuth: true }
    ),
  startIdentityReview: (
    eventId: string,
    applicationId: string,
    expectedVersionId?: string
  ) =>
    apiFetch<{ id: string; identityVerificationState: string }>(
      `/admin/events/${eventId}/applications/${applicationId}/identity-verifications/start`,
      {
        method: 'POST',
        body: expectedVersionId ? { expectedVersionId } : {}
      }
    ),
  verifyIdentity: (
    eventId: string,
    applicationId: string,
    dto: IdentityVerificationDto
  ) =>
    apiFetch<{ id: string; identityVerificationState: string; reviewState: string }>(
      `/admin/events/${eventId}/applications/${applicationId}/identity-verifications`,
      {
        method: 'POST',
        body: dto
      }
    )
};
