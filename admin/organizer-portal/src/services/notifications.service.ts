import { apiFetch } from './api/api-client';
import type {
  CreateCampaignDto,
  NotificationCampaignQueryParams,
  NotificationCampaignRecord
} from './api/types';

export const notificationsService = {
  listCampaigns: (
    eventId: string,
    params: NotificationCampaignQueryParams = {}
  ) => {
    const qs = new URLSearchParams();
    if (params.state) qs.set('state', params.state);
    if (params.createdFrom) qs.set('createdFrom', params.createdFrom);
    if (params.createdTo) qs.set('createdTo', params.createdTo);
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<{ items: NotificationCampaignRecord[]; nextCursor: string | null }>(
      `/admin/events/${eventId}/notification-campaigns${query ? `?${query}` : ''}`
    );
  },
  createCampaign: (eventId: string, dto: CreateCampaignDto) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns`,
      { method: 'POST', body: dto }
    ),
  previewAudience: (eventId: string, campaignId: string) =>
    apiFetch<{ campaignId: string; resolvedCount: number }>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/audience-preview`,
      { method: 'POST' }
    ),
  approveCampaign: (eventId: string, campaignId: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/approval`,
      { method: 'POST' }
    ),
  sendCampaign: (eventId: string, campaignId: string, stepUpToken: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/send`,
      { method: 'POST', stepUpToken }
    ),
  getCampaign: (eventId: string, campaignId: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}`
    )
};
