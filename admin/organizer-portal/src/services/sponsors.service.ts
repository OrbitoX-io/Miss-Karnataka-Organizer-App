import { apiFetch } from './api/api-client';
import type {
  CreateSponsorDto,
  CreateSponsorTierDto,
  PartnerInquiryRecord,
  SponsorRecord,
  UpdateLeadDto
} from './api/types';

export const sponsorsService = {
  listPublishedSponsors: (eventId: string) =>
    apiFetch<SponsorRecord[]>(`/public/events/${eventId}/sponsors`, { skipAuth: true }),
  createSponsorTier: (eventId: string, dto: CreateSponsorTierDto) =>
    apiFetch<{ id: string; eventId: string; name: string; displayOrder: number }>(
      `/admin/events/${eventId}/sponsor-tiers`,
      { method: 'POST', body: dto }
    ),
  createSponsor: (eventId: string, dto: CreateSponsorDto) =>
    apiFetch<SponsorRecord>(`/admin/events/${eventId}/sponsors`, {
      method: 'POST',
      body: dto
    }),
  publishSponsor: (eventId: string, sponsorId: string, published: boolean) =>
    apiFetch<SponsorRecord>(
      `/admin/events/${eventId}/sponsors/${sponsorId}/publication-actions`,
      { method: 'POST', body: { published } }
    ),
  listPartnerInquiries: (eventId: string) =>
    apiFetch<PartnerInquiryRecord[]>(`/admin/events/${eventId}/partner-inquiries`),
  updatePartnerInquiry: (
    eventId: string,
    inquiryId: string,
    dto: UpdateLeadDto
  ) =>
    apiFetch<PartnerInquiryRecord>(
      `/admin/events/${eventId}/partner-inquiries/${inquiryId}`,
      { method: 'PATCH', body: dto }
    )
};
