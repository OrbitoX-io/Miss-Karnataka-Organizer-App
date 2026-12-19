import { apiFetch, apiFetchBlob, apiUploadBinary } from './api/api-client';
import type {
  CreateWinnerDto,
  UpdateWinnerDto,
  WinnerListResponse,
  WinnerRecord,
} from './api/types';

function makeIdempotencyKey(prefix: string): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `${prefix}_${crypto.randomUUID()}`;
  }
  return `${prefix}_${Date.now()}_${Math.random().toString(16).slice(2)}`;
}

export const titleholdersService = {
  listPublishedWinners: (eventId: string) =>
    apiFetch<WinnerRecord[]>(`/public/events/${eventId}/winners`, { skipAuth: true }),

  listWinners: (eventId: string, params: { published?: boolean } = {}) => {
    const qs = new URLSearchParams();
    if (typeof params.published === 'boolean') {
      qs.set('published', String(params.published));
    }
    const query = qs.toString();
    return apiFetch<WinnerListResponse>(
      `/admin/events/${eventId}/winners${query ? `?${query}` : ''}`,
    );
  },

  createWinner: (eventId: string, dto: CreateWinnerDto) =>
    apiFetch<WinnerRecord>(`/admin/events/${eventId}/winners`, {
      method: 'POST',
      body: dto,
    }),

  updateWinner: (eventId: string, winnerId: string, dto: UpdateWinnerDto) =>
    apiFetch<WinnerRecord>(`/admin/events/${eventId}/winners/${winnerId}`, {
      method: 'PATCH',
      body: dto,
    }),

  publishWinner: (eventId: string, winnerId: string, published: boolean) =>
    apiFetch<WinnerRecord>(`/admin/events/${eventId}/winners/${winnerId}/publication-actions`, {
      method: 'POST',
      body: { published },
    }),

  deleteWinner: (eventId: string, winnerId: string) =>
    apiFetch<{ deleted: boolean; id: string }>(`/admin/events/${eventId}/winners/${winnerId}`, {
      method: 'DELETE',
    }),

  reorderWinners: (eventId: string, orderedIds: string[]) =>
    apiFetch<WinnerListResponse>(`/admin/events/${eventId}/winners/reorder`, {
      method: 'POST',
      body: { orderedIds },
    }),

  createPhotoUploadSession: (
    eventId: string,
    dto: { declaredMimeType: 'image/jpeg' | 'image/png'; expectedBytes: number; winnerId?: string },
    idempotencyKey = makeIdempotencyKey('winner_photo'),
  ) =>
    apiFetch<{
      sessionId: string;
      state: string;
      publicKind: string;
      expectedBytes: number;
      expiresAt: string;
    }>(`/admin/events/${eventId}/winners/photo-upload-sessions`, {
      method: 'POST',
      idempotencyKey,
      body: dto,
    }),

  uploadPhotoContent: (eventId: string, sessionId: string, payload: Blob | File | ArrayBuffer) =>
    apiUploadBinary<{
      sessionId: string;
      state: string;
      receivedBytes: number;
      sha256: string;
    }>(`/admin/events/${eventId}/winners/photo-upload-sessions/${sessionId}/content`, payload),

  completePhotoUpload: (eventId: string, sessionId: string) =>
    apiFetch<{
      sessionId: string;
      publicAssetId: string;
      validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
      published: boolean;
    }>(`/admin/events/${eventId}/winners/photo-upload-sessions/${sessionId}/complete`, {
      method: 'POST',
    }),

  getWinnerMediaPreview: (eventId: string, publicAssetId: string) =>
    apiFetchBlob(`/admin/events/${eventId}/winners/media/${publicAssetId}/content`),
};
