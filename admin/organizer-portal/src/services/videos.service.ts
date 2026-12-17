import { apiFetch } from './api/api-client';
import type {
  CreateStageVideoDto,
  ResolvedYouTubePreview,
  StageVideoListResponse,
  StageVideoRecord,
  UpdateStageVideoDto,
} from './api/types';

export interface StageVideoQueryParams {
  published?: boolean;
  category?: string;
  featured?: boolean;
  search?: string;
}

export const videosService = {
  listPublishedVideos: (eventId: string) =>
    apiFetch<StageVideoRecord[]>(`/public/events/${eventId}/videos`, {
      skipAuth: true,
    }),

  listVideos: (eventId: string, params: StageVideoQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (typeof params.published === 'boolean') qs.set('published', String(params.published));
    if (params.category && params.category !== 'All') qs.set('category', params.category);
    if (typeof params.featured === 'boolean') qs.set('featured', String(params.featured));
    if (params.search?.trim()) qs.set('search', params.search.trim());
    const query = qs.toString();
    return apiFetch<StageVideoListResponse>(
      `/admin/events/${eventId}/videos${query ? `?${query}` : ''}`,
    );
  },

  resolveYouTubeUrl: (eventId: string, urlOrId: string) =>
    apiFetch<ResolvedYouTubePreview>(`/admin/events/${eventId}/videos/resolve`, {
      method: 'POST',
      body: { urlOrId },
    }),

  createVideo: (eventId: string, dto: CreateStageVideoDto) =>
    apiFetch<StageVideoRecord>(`/admin/events/${eventId}/videos`, {
      method: 'POST',
      body: dto,
    }),

  updateVideo: (eventId: string, videoId: string, dto: UpdateStageVideoDto) =>
    apiFetch<StageVideoRecord>(`/admin/events/${eventId}/videos/${videoId}`, {
      method: 'PATCH',
      body: dto,
    }),

  reorderVideos: (eventId: string, orderedIds: string[]) =>
    apiFetch<StageVideoListResponse>(`/admin/events/${eventId}/videos/reorder`, {
      method: 'POST',
      body: { orderedIds },
    }),

  deleteVideo: (eventId: string, videoId: string) =>
    apiFetch<{ deleted: boolean; id: string }>(`/admin/events/${eventId}/videos/${videoId}`, {
      method: 'DELETE',
    }),
};
