import { apiFetch, apiUploadBinary } from './api/api-client';
import type {
  CreateCampaignDto,
  NotificationCampaignQueryParams,
  NotificationCampaignRecord,
  NotificationQueuesOverview,
} from './api/types';

function makeIdempotencyKey(prefix: string): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `${prefix}_${crypto.randomUUID()}`;
  }
  return `${prefix}_${Date.now()}_${Math.random().toString(16).slice(2)}`;
}

export const notificationsService = {
  listCampaigns: (eventId: string, params: NotificationCampaignQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (params.state) qs.set('state', params.state);
    if (params.createdFrom) qs.set('createdFrom', params.createdFrom);
    if (params.createdTo) qs.set('createdTo', params.createdTo);
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<{ items: NotificationCampaignRecord[]; nextCursor: string | null }>(
      `/admin/events/${eventId}/notification-campaigns${query ? `?${query}` : ''}`,
    );
  },
  createCampaign: (eventId: string, dto: CreateCampaignDto) =>
    apiFetch<NotificationCampaignRecord>(`/admin/events/${eventId}/notification-campaigns`, {
      method: 'POST',
      body: dto,
    }),
  previewAudience: (eventId: string, campaignId: string) =>
    apiFetch<{ campaignId: string; resolvedCount: number }>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/audience-preview`,
      { method: 'POST' },
    ),
  approveCampaign: (eventId: string, campaignId: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/approval`,
      { method: 'POST' },
    ),
  scheduleCampaign: (eventId: string, campaignId: string, scheduledFor: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/schedule`,
      { method: 'POST', body: { scheduledFor } },
    ),
  cancelCampaign: (eventId: string, campaignId: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/cancel`,
      { method: 'POST' },
    ),
  deleteCampaign: (eventId: string, campaignId: string) =>
    apiFetch<{ deleted: boolean; id: string }>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}`,
      { method: 'DELETE' },
    ),
  sendCampaign: (eventId: string, campaignId: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}/send`,
      { method: 'POST' },
    ),
  getCampaign: (eventId: string, campaignId: string) =>
    apiFetch<NotificationCampaignRecord>(
      `/admin/events/${eventId}/notification-campaigns/${campaignId}`,
    ),
  getQueues: (eventId: string) =>
    apiFetch<NotificationQueuesOverview>(`/admin/events/${eventId}/notification-campaigns/queues`),
  retryQueueJob: (eventId: string, queueName: 'notifications' | 'email-delivery', jobId: string) =>
    apiFetch<{ retried: boolean; queueName: string; jobId: string }>(
      `/admin/events/${eventId}/notification-campaigns/queues/${encodeURIComponent(queueName)}/jobs/${encodeURIComponent(jobId)}/retry`,
      { method: 'POST' },
    ),
  uploadCampaignImage: async (eventId: string, file: File) => {
    const mime = file.type === 'image/png' ? 'image/png' : 'image/jpeg';
    const session = await apiFetch<{ sessionId: string }>(
      `/admin/events/${eventId}/notification-campaigns/image-upload-sessions`,
      {
        method: 'POST',
        idempotencyKey: makeIdempotencyKey('notif_img'),
        body: { declaredMimeType: mime, expectedBytes: file.size },
      },
    );
    await apiUploadBinary(
      `/admin/events/${eventId}/notification-campaigns/image-upload-sessions/${session.sessionId}/content`,
      file,
    );
    return apiFetch<{
      sessionId: string;
      publicAssetId: string;
      validationState: string;
      published: boolean;
      publicUrl: string;
    }>(
      `/admin/events/${eventId}/notification-campaigns/image-upload-sessions/${session.sessionId}/complete`,
      { method: 'POST' },
    );
  },
};
