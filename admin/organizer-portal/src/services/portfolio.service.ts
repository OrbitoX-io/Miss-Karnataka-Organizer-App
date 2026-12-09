import { apiFetch, apiFetchBlob } from './api/api-client';
import type {
  ApplicationAssetSummary,
  AssetVersionRecord,
  PortfolioDecisionDto,
  ReviewAssignmentRecord
} from './api/types';

export const portfolioService = {
  getReviewQueue: (eventId: string, assigneeUserId?: string) => {
    const qs = assigneeUserId
      ? `?assigneeUserId=${encodeURIComponent(assigneeUserId)}`
      : '';
    return apiFetch<ReviewAssignmentRecord[]>(
      `/admin/events/${eventId}/review-queue${qs}`
    );
  },
  listAssetVersions: (assetId: string) =>
    apiFetch<AssetVersionRecord[]>(`/assets/${assetId}/versions`),
  issuePreviewTicket: (
    assetId: string,
    variant: 'preview' | 'original' = 'preview',
    purpose?: string
  ) =>
    apiFetch<{ ticket: string; expiresInSeconds: number }>(
      `/assets/${assetId}/preview-ticket`,
      { method: 'POST', body: { variant, purpose } }
    ),
  decidePortfolioAsset: (
    eventId: string,
    assetId: string,
    dto: PortfolioDecisionDto
  ) =>
    apiFetch<ApplicationAssetSummary>(
      `/admin/events/${eventId}/assets/${assetId}/review-decisions`,
      { method: 'POST', body: dto }
    ),
  fetchProtectedAssetBlob: async (
    assetId: string,
    ticket: string,
    variant: 'preview' | 'original' = 'preview',
    side?: 'FRONT' | 'BACK'
  ) => {
    const sideQs = side ? `&side=${side}` : '';
    return apiFetchBlob(
      `/assets/${assetId}/content?ticket=${encodeURIComponent(ticket)}&variant=${variant}${sideQs}`,
      { skipAuth: true }
    );
  }
};
