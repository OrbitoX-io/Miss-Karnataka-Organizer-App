import { apiFetch } from './api/api-client';
import type {
  CreateScheduleDto,
  EventScheduleRecord,
  ScheduleQueryParams,
  UpdateScheduleDto,
  UpsertContentDto
} from './api/types';

export const eventsService = {
  listPublishedSchedules: (eventId: string) =>
    apiFetch<EventScheduleRecord[]>(`/public/events/${eventId}/schedules`, {
      skipAuth: true
    }),
  listSchedules: (eventId: string, params: ScheduleQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (params.published !== undefined) qs.set('published', String(params.published));
    if (params.scheduleType) qs.set('scheduleType', params.scheduleType);
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<{
      timezone: string;
      items: EventScheduleRecord[];
      nextCursor: string | null;
    }>(`/admin/events/${eventId}/schedules${query ? `?${query}` : ''}`);
  },
  createSchedule: (eventId: string, dto: CreateScheduleDto) =>
    apiFetch<EventScheduleRecord>(`/admin/events/${eventId}/schedules`, {
      method: 'POST',
      body: dto
    }),
  updateSchedule: (eventId: string, scheduleId: string, dto: UpdateScheduleDto) =>
    apiFetch<EventScheduleRecord>(
      `/admin/events/${eventId}/schedules/${scheduleId}`,
      {
        method: 'PATCH',
        body: dto
      }
    ),
  listContent: (
    eventId: string,
    query: {
      contentType?: string;
      published?: boolean;
      search?: string;
      cursor?: string;
      limit?: number;
    } = {}
  ) => {
    const params = new URLSearchParams();
    if (query.contentType) params.set('contentType', query.contentType);
    if (typeof query.published === 'boolean') params.set('published', String(query.published));
    if (query.search) params.set('search', query.search);
    if (query.cursor) params.set('cursor', query.cursor);
    if (query.limit) params.set('limit', String(query.limit));
    const qs = params.toString() ? `?${params.toString()}` : '';
    return apiFetch<{
      items: Array<{
        id: string;
        eventId: string;
        slug: string;
        contentType: string;
        title: string;
        bodyJson: Record<string, unknown>;
        published: boolean;
        publishedAt: string | null;
        createdAt: string;
        updatedAt: string;
      }>;
      nextCursor: string | null;
    }>(`/admin/events/${eventId}/content${qs}`);
  },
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
