import { apiFetch, apiFetchBlob, apiUploadBinary } from './api/api-client';
import type {
  AnalyticsDistrictsData,
  AnalyticsOverviewData,
  AnalyticsPaymentSummaryData,
  AnalyticsSelectionData,
  AnalyticsTrendsData,
  ApplicationTrendsQueryParams,
  CreateExportDto,
  ExportJobQueryParams,
  ExportJobRecord,
} from './api/types';

export type ContestantReportScope =
  'COMPLETE' | 'PERSONAL' | 'APPLICATION' | 'DOCUMENTS' | 'AUDITION' | 'SELECTION';

export interface ContestantReportParams {
  scope?: ContestantReportScope;
  format?: 'CSV' | 'XLSX';
  applicationState?: string;
  reviewState?: string;
  identityVerificationState?: string;
  selectionStageId?: string;
  currentSelectionResult?: string;
  createdFrom?: string;
  createdTo?: string;
  search?: string;
}

export interface ContestantImportPreview {
  fileType: 'CSV' | 'XLSX';
  totalRows: number;
  validRows: number;
  duplicateRows: number;
  invalidRows: number;
  preview: Array<{
    rowNumber: number;
    status: 'VALID' | 'DUPLICATE' | 'INVALID';
    fullName: string;
    email: string;
    mobileNumber: string;
    errors: string[];
  }>;
}

export interface ContestantImportSummary {
  totalRows: number;
  importedRows: number;
  skippedDuplicates: number;
  failedRows: number;
  errors: Array<{ rowNumber: number; errors: string[] }>;
}

export const reportsService = {
  downloadContestantReport: (eventId: string, params: ContestantReportParams = {}) => {
    const qs = new URLSearchParams();
    Object.entries(params).forEach(([key, value]) => {
      if (value) qs.set(key, String(value));
    });
    const query = qs.toString();
    return apiFetchBlob(`/admin/events/${eventId}/reports/contestants${query ? `?${query}` : ''}`);
  },
  downloadApplicationReport: (
    eventId: string,
    applicationId: string,
    format: 'CSV' | 'XLSX' = 'CSV',
  ) =>
    apiFetchBlob(`/admin/events/${eventId}/reports/applications/${applicationId}?format=${format}`),
  downloadImportTemplate: (eventId: string) =>
    apiFetchBlob(`/admin/events/${eventId}/reports/import-template`),
  previewContestantImport: (eventId: string, file: File) =>
    apiUploadBinary<ContestantImportPreview>(
      `/admin/events/${eventId}/reports/import/preview`,
      file,
    ),
  importContestants: (eventId: string, file: File) =>
    apiUploadBinary<ContestantImportSummary>(`/admin/events/${eventId}/reports/import`, file),
  listExports: (eventId: string, params: ExportJobQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (params.exportType) qs.set('exportType', params.exportType);
    if (params.state) qs.set('state', params.state);
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<{ items: ExportJobRecord[]; nextCursor: string | null }>(
      `/admin/events/${eventId}/exports${query ? `?${query}` : ''}`,
    );
  },
  createExportJob: (eventId: string, exportType: CreateExportDto['exportType']) =>
    apiFetch<ExportJobRecord>(`/admin/events/${eventId}/exports`, {
      method: 'POST',
      body: { exportType },
    }),
  getExportJob: (eventId: string, jobId: string) =>
    apiFetch<ExportJobRecord>(`/admin/events/${eventId}/exports/${jobId}`),
  downloadExportJob: (eventId: string, jobId: string) =>
    apiFetchBlob(`/admin/events/${eventId}/exports/${jobId}/content`),
  getAnalyticsOverview: (eventId: string) =>
    apiFetch<AnalyticsOverviewData>(`/admin/events/${eventId}/analytics/overview`),
  getApplicationTrends: (eventId: string, params: ApplicationTrendsQueryParams = {}) => {
    const qs = new URLSearchParams();
    if (params.from) qs.set('from', params.from);
    if (params.to) qs.set('to', params.to);
    const query = qs.toString();
    return apiFetch<AnalyticsTrendsData>(
      `/admin/events/${eventId}/analytics/application-trends${query ? `?${query}` : ''}`,
    );
  },
  getDistrictAnalytics: (eventId: string) =>
    apiFetch<AnalyticsDistrictsData>(`/admin/events/${eventId}/analytics/districts`),
  getPaymentSummaryAnalytics: (eventId: string) =>
    apiFetch<AnalyticsPaymentSummaryData>(`/admin/events/${eventId}/analytics/payment-summary`),
  getSelectionAnalytics: (eventId: string) =>
    apiFetch<AnalyticsSelectionData>(`/admin/events/${eventId}/analytics/selection`),
};
