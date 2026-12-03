import { apiFetch } from './api/api-client';
import type {
  CreateScheduleDto,
  EventScheduleRecord,
  UpsertContentDto
} from './api/types';

export const eventsService = {
  listPublishedSchedules: (eventId: string) =>
    apiFetch<EventScheduleRecord[]>(`/public/events/${eventId}/schedules`, {
      skipAuth: true
    }),
  createSchedule: (eventId: string, dto: CreateScheduleDto) =>
    apiFetch<EventScheduleRecord>(`/admin/events/${eventId}/schedules`, {
      method: 'POST',
      body: dto
    }),
  upsertContent: (eventId: string, dto: UpsertContentDto) =>
    apiFetch<{
      id: string;
      eventId: string;
      slug: string;
      contentType: string;
      title: string;
      bodyJson: Record<string, unknown>;
      published: boolean;
    }>(`/admin/events/${eventId}/content`, { method: 'POST', body: dto }),
  getPublishedContentBySlug: (eventId: string, slug: string) =>
    apiFetch<{
      id: string;
      slug: string;
      title: string;
      contentType: string;
      bodyJson: Record<string, unknown>;
      published: boolean;
    }>(`/public/events/${eventId}/content/${encodeURIComponent(slug)}`, {
      skipAuth: true
    })
};
