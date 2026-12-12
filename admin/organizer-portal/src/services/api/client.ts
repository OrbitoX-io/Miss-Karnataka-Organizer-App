import type { ErrorEnvelope, SuccessEnvelope } from '@mk/shared-types';
import { getClientRuntimeConfig } from '../../lib/runtime-config';

function getApiBaseUrl(): string {
  return getClientRuntimeConfig().apiBaseUrl;
}

export class ApiClientError extends Error {
  constructor(
    public readonly code: string,
    message: string,
    public readonly requestId: string,
  ) {
    super(message);
  }
}

export async function apiFetch<T>(
  path: string,
  options: {
    method?: string;
    token?: string;
    body?: unknown;
  } = {},
): Promise<T> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    'X-Request-Id': `web_${crypto.randomUUID()}`,
  };
  if (options.token) {
    headers.Authorization = `Bearer ${options.token}`;
  }

  const res = await fetch(`${getApiBaseUrl()}${path}`, {
    method: options.method ?? 'GET',
    headers,
    body: options.body ? JSON.stringify(options.body) : undefined,
    cache: 'no-store',
  });

  const json = (await res.json()) as SuccessEnvelope<T> | ErrorEnvelope;
  if (!res.ok || 'error' in json) {
    const err =
      'error' in json
        ? json.error
        : { code: 'INTERNAL', message: 'Request failed', requestId: 'unknown' };
    throw new ApiClientError(err.code, err.message, err.requestId);
  }
  return json.data;
}

export function getMediaStreamUrl(assetId: string, ticket: string): string {
  return `${getApiBaseUrl()}/assets/${assetId}/content?ticket=${encodeURIComponent(ticket)}`;
}
