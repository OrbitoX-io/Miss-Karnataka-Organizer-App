import { apiFetch } from './api/api-client';
import type {
  CreateEligibilityVersionDto,
  CreateEventDto,
  CreateFeeVersionDto,
  DistrictItem,
  EligibilityRulesRecord,
  EligibilityVersionItem,
  FeeVersionItem,
  PageantEdition,
  PublicationActionDto,
  UpdateEventDto
} from './api/types';

export const editionsService = {
  listEvents: () => apiFetch<PageantEdition[]>('/admin/events'),
  createEvent: (dto: CreateEventDto) =>
    apiFetch<PageantEdition>('/admin/events', { method: 'POST', body: dto }),
  updateEvent: (eventId: string, dto: UpdateEventDto) =>
    apiFetch<PageantEdition>(`/admin/events/${eventId}`, {
      method: 'PATCH',
      body: dto
    }),
  publishAction: (
    eventId: string,
    targetState: PublicationActionDto['targetState'],
    stepUpToken: string
  ) =>
    apiFetch<PageantEdition>(`/admin/events/${eventId}/publication-actions`, {
      method: 'POST',
      stepUpToken,
      body: { targetState }
    }),
  listEligibilityVersions: (eventId: string) =>
    apiFetch<{
      eventId: string;
      activeEligibilityVersionId: string | null;
      items: EligibilityVersionItem[];
    }>(`/admin/events/${eventId}/eligibility-versions`),
  createEligibilityVersion: (eventId: string, dto: CreateEligibilityVersionDto) =>
    apiFetch<EligibilityRulesRecord>(`/admin/events/${eventId}/eligibility-versions`, {
      method: 'POST',
      body: dto
    }),
  publishEligibilityVersion: (
    eventId: string,
    versionId: string,
    stepUpToken: string
  ) =>
    apiFetch<EligibilityRulesRecord>(
      `/admin/events/${eventId}/eligibility-versions/${versionId}/publish`,
      {
        method: 'POST',
        stepUpToken
      }
    ),
  getPublishedEligibilityRules: (eventId: string) =>
    apiFetch<EligibilityRulesRecord | null>(`/events/${eventId}/eligibility/rules`, {
      skipAuth: true
    }),
  listFeeVersions: (eventId: string) =>
    apiFetch<{
      eventId: string;
      activeFeeVersionId: string | null;
      items: FeeVersionItem[];
    }>(`/admin/events/${eventId}/fee-versions`),
  createFeeVersion: (
    eventId: string,
    dto: CreateFeeVersionDto,
    stepUpToken: string
  ) =>
    apiFetch<{
      id: string;
      eventId: string;
      versionNumber: number;
      baseAmountPaise: number;
      taxAmountPaise: number;
      totalAmountPaise: number;
      taxTreatment: string;
      legalIssuerName: string;
      gstNumber: string | null;
      publishedAt: string | null;
    }>(`/admin/events/${eventId}/fee-versions`, {
      method: 'POST',
      stepUpToken,
      body: dto
    }),
  listDistricts: () =>
    apiFetch<DistrictItem[]>('/reference/karnataka-districts', { skipAuth: true })
};
