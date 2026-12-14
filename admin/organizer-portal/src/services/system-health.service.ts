import { getApiBaseUrl } from './api/api-client';

export interface SystemHealthReadiness {
  status: string;
  service: string;
  timestamp: string;
  checks: {
    postgres: string;
    redis: string;
    worker: 'ok' | 'unavailable' | 'unknown';
    workerLastBeatAt?: string;
    diskUsagePercent?: number;
    diskStatus?: string;
    quarantineBacklogCount?: number;
    outboxPendingCount?: number;
    quarantineBacklogStatus?: string;
  };
}

export function getHealthRootUrl(): string {
  return getApiBaseUrl().replace(/\/api\/v1\/?$/, '');
}

export const systemHealthService = {
  async getReadiness(): Promise<SystemHealthReadiness> {
    const response = await fetch(`${getHealthRootUrl()}/health/ready`, {
      method: 'GET',
      cache: 'no-store',
    });
    if (!response.ok) {
      throw new Error(`Health readiness check returned HTTP ${response.status}`);
    }
    return (await response.json()) as SystemHealthReadiness;
  },
};
