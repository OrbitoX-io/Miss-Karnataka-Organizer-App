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
  UpdateEventDto,
  UpdateFeeVersionDto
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
    targetState: PublicationActionDto['targetState']
  ) =>
    apiFetch<PageantEdition>(`/admin/events/${eventId}/publication-actions`, {
      method: 'POST',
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
  publishEligibilityVersion: (eventId: string, versionId: string) =>
    apiFetch<EligibilityRulesRecord>(
      `/admin/events/${eventId}/eligibility-versions/${versionId}/publish`,
      {
        method: 'POST'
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
  createFeeVersion: (eventId: string, dto: CreateFeeVersionDto) =>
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
      body: dto
    }),
  updateFeeVersion: (
    eventId: string,
    versionId: string,
    dto: UpdateFeeVersionDto
  ) =>
    apiFetch<FeeVersionItem>(`/admin/events/${eventId}/fee-versions/${versionId}`, {
      method: 'PATCH',
      body: dto
    }),
  activateFeeVersion: (eventId: string, versionId: string) =>
    apiFetch<{
      eventId: string;
      activeFeeVersionId: string;
      activatedVersion: FeeVersionItem;
    }>(`/admin/events/${eventId}/fee-versions/${versionId}/activation`, {
      method: 'POST',
      body: {}
    }),
  listDistricts: () =>
    apiFetch<DistrictItem[]>('/reference/karnataka-districts', { skipAuth: true })
};
