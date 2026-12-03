import { apiFetch } from './api/api-client';
import type { CreateCampaignDto, NotificationCampaignRecord } from './api/types';

export const notificationsService = {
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
