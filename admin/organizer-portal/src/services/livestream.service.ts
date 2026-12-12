import { apiFetch } from './api/api-client';
import type { BroadcastRecord, UpsertBroadcastDto } from './api/types';

export const livestreamService = {
  getBroadcast: (eventId: string) =>
    apiFetch<BroadcastRecord | null>(`/public/events/${eventId}/broadcast`, {
      skipAuth: true,
    }),
  upsertBroadcast: (eventId: string, dto: UpsertBroadcastDto) =>
    apiFetch<BroadcastRecord>(`/admin/events/${eventId}/broadcast`, {
      method: 'PUT',
      body: dto,
    }),
};
