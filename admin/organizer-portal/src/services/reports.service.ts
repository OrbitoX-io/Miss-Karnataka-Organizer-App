import { apiFetch, apiFetchBlob } from './api/api-client';
import type {
  AnalyticsDistrictsData,
  AnalyticsOverviewData,
  AnalyticsPaymentSummaryData,
  AnalyticsSelectionData,
  AnalyticsTrendsData,
  ApplicationTrendsQueryParams,
  CreateExportDto,
  ExportJobQueryParams,
  ExportJobRecord
} from './api/types';

export const reportsService = {
  listExports: (eventId: string, params: ExportJobQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (params.exportType) qs.set('exportType', params.exportType);
    if (params.state) qs.set('state', params.state);
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<{ items: ExportJobRecord[]; nextCursor: string | null }>(
      `/admin/events/${eventId}/exports${query ? `?${query}` : ''}`
    );
  },
  createExportJob: (
    eventId: string,
    exportType: CreateExportDto['exportType'],
    stepUpToken: string
  ) =>
    apiFetch<ExportJobRecord>(`/admin/events/${eventId}/exports`, {
      method: 'POST',
      stepUpToken,
      body: { exportType }
    }),
  getExportJob: (eventId: string, jobId: string) =>
    apiFetch<ExportJobRecord>(`/admin/events/${eventId}/exports/${jobId}`),
  downloadExportJob: (eventId: string, jobId: string) =>
    apiFetchBlob(`/admin/events/${eventId}/exports/${jobId}/content`),
  getAnalyticsOverview: (eventId: string) =>
    apiFetch<AnalyticsOverviewData>(`/admin/events/${eventId}/analytics/overview`),
  getApplicationTrends: (
    eventId: string,
    params: ApplicationTrendsQueryParams = {}
  ) => {
    const qs = new URLSearchParams();
    if (params.from) qs.set('from', params.from);
    if (params.to) qs.set('to', params.to);
    const query = qs.toString();
    return apiFetch<AnalyticsTrendsData>(
      `/admin/events/${eventId}/analytics/application-trends${query ? `?${query}` : ''}`
    );
  },
  getDistrictAnalytics: (eventId: string) =>
    apiFetch<AnalyticsDistrictsData>(`/admin/events/${eventId}/analytics/districts`),
  getPaymentSummaryAnalytics: (eventId: string) =>
    apiFetch<AnalyticsPaymentSummaryData>(
      `/admin/events/${eventId}/analytics/payment-summary`
    ),
  getSelectionAnalytics: (eventId: string) =>
    apiFetch<AnalyticsSelectionData>(`/admin/events/${eventId}/analytics/selection`)
};
