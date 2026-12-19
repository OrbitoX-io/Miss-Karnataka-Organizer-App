import { apiFetch, apiFetchBlob, apiUploadBinary } from './api/api-client';
import type {
  CreateSponsorDto,
  CreateSponsorLogoUploadSessionDto,
  CreateSponsorTierDto,
  PartnerInquiryRecord,
  PublicMediaAssetRecord,
  SponsorLogoUploadSessionRecord,
  SponsorQueryParams,
  SponsorRecord,
  SponsorTierRecord,
  UpdateLeadDto,
  UpdateSponsorDto,
} from './api/types';

function makeIdempotencyKey(prefix: string): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `${prefix}_${crypto.randomUUID()}`;
  }
  return `${prefix}_${Date.now()}_${Math.random().toString(16).slice(2)}`;
}

export const sponsorsService = {
  listPublishedSponsors: (eventId: string) =>
    apiFetch<SponsorRecord[]>(`/public/events/${eventId}/sponsors`, { skipAuth: true }),
  listSponsorTiers: (eventId: string) =>
    apiFetch<{ items: SponsorTierRecord[] }>(`/admin/events/${eventId}/sponsor-tiers`),
  createSponsorTier: (eventId: string, dto: CreateSponsorTierDto) =>
    apiFetch<SponsorTierRecord>(`/admin/events/${eventId}/sponsor-tiers`, {
      method: 'POST',
      body: dto,
    }),
  updateSponsorTier: (
    eventId: string,
    tierId: string,
    dto: { name?: string; displayOrder?: number },
  ) =>
    apiFetch<SponsorTierRecord>(`/admin/events/${eventId}/sponsor-tiers/${tierId}`, {
      method: 'PATCH',
      body: dto,
    }),
  deleteSponsorTier: (eventId: string, tierId: string) =>
    apiFetch<{ deleted: boolean; id: string }>(
      `/admin/events/${eventId}/sponsor-tiers/${tierId}`,
      { method: 'DELETE' },
    ),
  listSponsors: (eventId: string, params: SponsorQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (params.published !== undefined) qs.set('published', String(params.published));
    if (params.tierId) qs.set('tierId', params.tierId);
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<{ items: SponsorRecord[]; nextCursor: string | null }>(
      `/admin/events/${eventId}/sponsors${query ? `?${query}` : ''}`,
    );
  },
  createSponsor: (eventId: string, dto: CreateSponsorDto) =>
    apiFetch<SponsorRecord>(`/admin/events/${eventId}/sponsors`, {
      method: 'POST',
      body: dto,
    }),
  updateSponsor: (
    eventId: string,
    sponsorId: string,
    dto: Omit<UpdateSponsorDto, 'startsAt' | 'endsAt'> & {
      startsAt?: string | null;
      endsAt?: string | null;
    },
  ) =>
    apiFetch<SponsorRecord>(`/admin/events/${eventId}/sponsors/${sponsorId}`, {
      method: 'PATCH',
      body: dto,
    }),
  deleteSponsor: (eventId: string, sponsorId: string) =>
    apiFetch<{ deleted: boolean; id: string }>(`/admin/events/${eventId}/sponsors/${sponsorId}`, {
      method: 'DELETE',
    }),
  reorderSponsors: (eventId: string, orderedIds: string[]) =>
    apiFetch<{ items: SponsorRecord[]; nextCursor: string | null }>(
      `/admin/events/${eventId}/sponsors/reorder`,
      {
        method: 'POST',
        body: { orderedIds },
      },
    ),
  createSponsorLogoUploadSession: (
    eventId: string,
    dto: CreateSponsorLogoUploadSessionDto,
    idempotencyKey = makeIdempotencyKey('sponsor_logo'),
  ) =>
    apiFetch<SponsorLogoUploadSessionRecord>(
      `/admin/events/${eventId}/sponsors/logo-upload-sessions`,
      {
        method: 'POST',
        idempotencyKey,
        body: dto,
      },
    ),
  uploadSponsorLogoContent: (
    eventId: string,
    sessionId: string,
    payload: Blob | File | ArrayBuffer,
  ) =>
    apiUploadBinary<{
      sessionId: string;
      state: string;
      receivedBytes: number;
      sha256: string;
    }>(`/admin/events/${eventId}/sponsors/logo-upload-sessions/${sessionId}/content`, payload),
  completeSponsorLogoUpload: (eventId: string, sessionId: string) =>
    apiFetch<{
      sessionId: string;
      publicAssetId: string;
      validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
      published: boolean;
    }>(`/admin/events/${eventId}/sponsors/logo-upload-sessions/${sessionId}/complete`, {
      method: 'POST',
    }),
  getUnpublishedSponsorPreview: (eventId: string, publicAssetId: string) =>
    apiFetchBlob(`/admin/events/${eventId}/public-media/${publicAssetId}/content`),
  publishSponsorMedia: (eventId: string, publicAssetId: string, published: boolean) =>
    apiFetch<PublicMediaAssetRecord>(
      `/admin/events/${eventId}/public-media/${publicAssetId}/publication-actions`,
      { method: 'POST', body: { published } },
    ),
  publishSponsor: (eventId: string, sponsorId: string, published: boolean) =>
    apiFetch<SponsorRecord>(`/admin/events/${eventId}/sponsors/${sponsorId}/publication-actions`, {
      method: 'POST',
      body: { published },
    }),
  listPartnerInquiries: (eventId: string) =>
    apiFetch<PartnerInquiryRecord[]>(`/admin/events/${eventId}/partner-inquiries`),
  updatePartnerInquiry: (eventId: string, inquiryId: string, dto: UpdateLeadDto) =>
    apiFetch<PartnerInquiryRecord>(`/admin/events/${eventId}/partner-inquiries/${inquiryId}`, {
      method: 'PATCH',
      body: dto,
    }),
  deletePartnerInquiry: (eventId: string, inquiryId: string) =>
    apiFetch<{ deleted: boolean; id: string }>(
      `/admin/events/${eventId}/partner-inquiries/${inquiryId}`,
      { method: 'DELETE' },
    ),
};
