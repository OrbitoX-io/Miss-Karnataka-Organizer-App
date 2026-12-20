import { ApiClientError, apiFetch, apiFetchBlob, apiUploadBinary } from './api/api-client';
import type {
  CreateEligibilityVersionDto,
  CreateEditionMediaUploadSessionDto,
  CreateEventDto,
  CreateFeeVersionDto,
  DistrictItem,
  EditionMediaSlot,
  EligibilityRulesRecord,
  EligibilityVersionItem,
  FeeVersionItem,
  PageantEdition,
  PublicationActionDto,
  UpdateEventDto,
  UpdateFeeVersionDto,
} from './api/types';

export const MAX_EDITION_MEDIA_BYTES = 10 * 1024 * 1024;

export type EditionMediaUploadStage = 'uploading' | 'validating';

function makeIdempotencyKey(): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `edition_media_${crypto.randomUUID()}`;
  }
  return `edition_media_${Date.now()}_${Math.random().toString(16).slice(2)}`;
}

export const editionsService = {
  listEvents: () => apiFetch<PageantEdition[]>('/admin/events'),
  createEvent: (dto: CreateEventDto) =>
    apiFetch<PageantEdition>('/admin/events', { method: 'POST', body: dto }),
  updateEvent: (eventId: string, dto: UpdateEventDto) =>
    apiFetch<PageantEdition>(`/admin/events/${eventId}`, {
      method: 'PATCH',
      body: dto,
    }),
  createEditionMediaUploadSession: (
    eventId: string,
    dto: CreateEditionMediaUploadSessionDto,
    idempotencyKey = makeIdempotencyKey(),
  ) =>
    apiFetch<{
      sessionId: string;
      state: string;
      publicKind: string;
      expectedBytes: number;
      expiresAt: string;
    }>(`/admin/events/${eventId}/edition-media-upload-sessions`, {
      method: 'POST',
      idempotencyKey,
      body: dto,
    }),
  uploadEditionMediaContent: (eventId: string, sessionId: string, file: File) =>
    apiUploadBinary<{
      sessionId: string;
      state: string;
      receivedBytes: number;
      sha256: string;
    }>(`/admin/events/${eventId}/edition-media-upload-sessions/${sessionId}/content`, file),
  completeEditionMediaUploadSession: (eventId: string, sessionId: string) =>
    apiFetch<{
      sessionId: string;
      publicAssetId: string;
      validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
      published: boolean;
    }>(`/admin/events/${eventId}/edition-media-upload-sessions/${sessionId}/complete`, {
      method: 'POST',
    }),
  getEditionMediaPreview: (eventId: string, publicAssetId: string) =>
    apiFetchBlob(`/admin/events/${eventId}/edition-media/${publicAssetId}/content`),
  uploadEditionMedia: async (
    eventId: string,
    mediaSlot: EditionMediaSlot,
    file: File,
    onStage?: (stage: EditionMediaUploadStage) => void,
  ) => {
    const declaredMimeType = file.type === 'image/jpg' ? 'image/jpeg' : file.type;
    if (declaredMimeType !== 'image/jpeg' && declaredMimeType !== 'image/png') {
      throw new Error('Choose a JPEG or PNG image.');
    }
    if (file.size < 1 || file.size > MAX_EDITION_MEDIA_BYTES) {
      throw new Error('Image must be 10 MB or smaller.');
    }

    onStage?.('uploading');
    const session = await editionsService.createEditionMediaUploadSession(eventId, {
      mediaSlot,
      declaredMimeType,
      expectedBytes: file.size,
    });
    await editionsService.uploadEditionMediaContent(eventId, session.sessionId, file);
    onStage?.('validating');
    const completed = await editionsService.completeEditionMediaUploadSession(
      eventId,
      session.sessionId,
    );
    if (completed.validationState === 'FAILED') {
      throw new Error('Image failed security validation. Choose a different JPEG or PNG.');
    }
    if (completed.validationState === 'PASSED') {
      return completed.publicAssetId;
    }

    for (let attempt = 0; attempt < 30; attempt += 1) {
      await new Promise((resolve) => setTimeout(resolve, attempt === 0 ? 500 : 1500));
      try {
        await editionsService.getEditionMediaPreview(eventId, completed.publicAssetId);
        return completed.publicAssetId;
      } catch (error) {
        if (error instanceof ApiClientError && error.code === 'MEDIA_NOT_VALIDATED') {
          if (/failed|rejected|invalid/i.test(error.message)) {
            throw new Error(error.message);
          }
          continue;
        }
        throw error;
      }
    }
    throw new Error('Image security validation is still in progress. Retry saving shortly.');
  },
  publishAction: (eventId: string, targetState: PublicationActionDto['targetState']) =>
    apiFetch<PageantEdition>(`/admin/events/${eventId}/publication-actions`, {
      method: 'POST',
      body: { targetState },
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
      body: dto,
    }),
  publishEligibilityVersion: (eventId: string, versionId: string) =>
    apiFetch<EligibilityRulesRecord>(
      `/admin/events/${eventId}/eligibility-versions/${versionId}/publish`,
      {
        method: 'POST',
      },
    ),
  getPublishedEligibilityRules: (eventId: string) =>
    apiFetch<EligibilityRulesRecord | null>(`/events/${eventId}/eligibility/rules`, {
      skipAuth: true,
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
      body: dto,
    }),
  updateFeeVersion: (eventId: string, versionId: string, dto: UpdateFeeVersionDto) =>
    apiFetch<FeeVersionItem>(`/admin/events/${eventId}/fee-versions/${versionId}`, {
      method: 'PATCH',
      body: dto,
    }),
  activateFeeVersion: (eventId: string, versionId: string) =>
    apiFetch<{
      eventId: string;
      activeFeeVersionId: string;
      activatedVersion: FeeVersionItem;
    }>(`/admin/events/${eventId}/fee-versions/${versionId}/activation`, {
      method: 'POST',
      body: {},
    }),
  listDistricts: () =>
    apiFetch<DistrictItem[]>('/reference/karnataka-districts', { skipAuth: true }),
};
