import { apiFetch } from './api/api-client';
import type { PaginatedAuditLogsData } from './api/types';

export const auditService = {
  listAuditLogs: (eventId: string, cursor?: string, limit = 25) => {
    const qs = new URLSearchParams();
    if (cursor) qs.set('cursor', cursor);
    qs.set('limit', String(limit));
    return apiFetch<PaginatedAuditLogsData>(
      `/admin/events/${eventId}/audit-logs?${qs.toString()}`
    );
  }
};
