import { apiFetch, apiFetchBlob } from './api/api-client';
import type { CreateExportDto, ExportJobRecord } from './api/types';

export const reportsService = {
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
    apiFetchBlob(`/admin/events/${eventId}/exports/${jobId}/content`)
};
