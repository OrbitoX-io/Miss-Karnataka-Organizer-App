import type { ErrorEnvelope, SuccessEnvelope } from '@mk/shared-types';
import { getClientRuntimeConfig } from '../../lib/runtime-config';

export function getApiBaseUrl(): string {
  return getClientRuntimeConfig().apiBaseUrl;
}

export const API_BASE_URL = getApiBaseUrl();

export class ApiClientError extends Error {
  constructor(
    public readonly code: string,
    message: string,
    public readonly requestId: string,
    public readonly status: number,
    public readonly fieldErrors?: Record<string, string[]>,
  ) {
    super(message);
    this.name = 'ApiClientError';
  }
}

type TokenProvider = () => Promise<string | null> | string | null;
type AppCheckTokenProvider = () => Promise<string | null> | string | null;
type SessionIdProvider = () => string | null;
type UnauthenticatedHandler = (error: ApiClientError) => void;

let tokenProvider: TokenProvider = () => null;
let appCheckTokenProvider: AppCheckTokenProvider = () => null;
let sessionIdProvider: SessionIdProvider = () => null;
let unauthenticatedHandler: UnauthenticatedHandler | null = null;

export function registerTokenProvider(provider: TokenProvider): void {
  tokenProvider = provider;
}

export function registerAppCheckTokenProvider(provider: AppCheckTokenProvider): void {
  appCheckTokenProvider = provider;
}

export function registerSessionIdProvider(provider: SessionIdProvider): void {
  sessionIdProvider = provider;
}

export function registerUnauthenticatedHandler(handler: UnauthenticatedHandler | null): void {
  unauthenticatedHandler = handler;
}

export interface ApiRequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  token?: string;
  idempotencyKey?: string;
  body?: unknown;
  signal?: AbortSignal;
  skipAuth?: boolean;
}

function createRequestId(): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `web_${crypto.randomUUID()}`;
  }
  return `web_${Date.now()}_${Math.random().toString(16).slice(2)}`;
}

async function buildHeaders(
  options: ApiRequestOptions,
  isJsonBody: boolean,
): Promise<Record<string, string>> {
  const headers: Record<string, string> = {
    'X-Request-Id': createRequestId(),
  };

  if (isJsonBody) {
    headers['Content-Type'] = 'application/json';
  }

  if (!options.skipAuth) {
    const token = options.token ?? (await tokenProvider());
    if (token) {
      headers.Authorization = `Bearer ${token}`;
    }
    const adminSessionId = sessionIdProvider();
    if (adminSessionId) {
      headers['X-Admin-Session-Id'] = adminSessionId;
    }
  }

  const appCheckToken = await appCheckTokenProvider();
  if (appCheckToken) {
    headers['X-Firebase-AppCheck'] = appCheckToken;
  }

  if (options.idempotencyKey) {
    headers['Idempotency-Key'] = options.idempotencyKey;
  }

  return headers;
}

export async function apiFetch<T>(path: string, options: ApiRequestOptions = {}): Promise<T> {
  const hasBody = options.body !== undefined;
  const headers = await buildHeaders(options, hasBody);

  let response: Response;
  try {
    response = await fetch(`${getApiBaseUrl()}${path}`, {
      method: options.method ?? 'GET',
      headers,
      body: hasBody ? JSON.stringify(options.body) : undefined,
      cache: 'no-store',
      signal: options.signal,
    });
  } catch (networkErr) {
    throw new ApiClientError(
      'SERVICE_UNAVAILABLE',
      networkErr instanceof Error
        ? networkErr.message
        : 'Unable to reach the Miss Karnataka API server.',
      headers['X-Request-Id'],
      0,
    );
  }

  if (response.status === 204) {
    return undefined as T;
  }

  let parsed: SuccessEnvelope<T> | ErrorEnvelope | null = null;
  try {
    parsed = (await response.json()) as SuccessEnvelope<T> | ErrorEnvelope;
  } catch {
    throw new ApiClientError(
      'INTERNAL',
      `Unexpected non-JSON response (${response.status}).`,
      headers['X-Request-Id'],
      response.status,
    );
  }

  if (!response.ok || (parsed && 'error' in parsed)) {
    const errPayload: {
      code: string;
      message: string;
      requestId: string;
      fieldErrors?: Record<string, string[]>;
    } =
      parsed && 'error' in parsed
        ? parsed.error
        : {
            code:
              response.status === 401
                ? 'UNAUTHENTICATED'
                : response.status === 403
                  ? 'PERMISSION_DENIED'
                  : 'INTERNAL',
            message: `Request failed with HTTP ${response.status}.`,
            requestId: headers['X-Request-Id'],
          };

    const clientError = new ApiClientError(
      errPayload.code,
      errPayload.message,
      errPayload.requestId || headers['X-Request-Id'],
      response.status,
      errPayload.fieldErrors,
    );

    if (response.status === 401 && !options.skipAuth && unauthenticatedHandler) {
      unauthenticatedHandler(clientError);
    }

    throw clientError;
  }

  return (parsed as SuccessEnvelope<T>).data;
}

export async function apiUploadBinary<T>(
  path: string,
  payload: Blob | File | ArrayBuffer,
  options: Omit<ApiRequestOptions, 'method' | 'body'> = {},
): Promise<T> {
  const headers = await buildHeaders(options, false);
  headers['Content-Type'] = 'application/octet-stream';

  let response: Response;
  try {
    response = await fetch(`${getApiBaseUrl()}${path}`, {
      method: 'PUT',
      headers,
      body: payload,
      cache: 'no-store',
      signal: options.signal,
    });
  } catch (networkErr) {
    throw new ApiClientError(
      'SERVICE_UNAVAILABLE',
      networkErr instanceof Error ? networkErr.message : 'Unable to upload binary media payload.',
      headers['X-Request-Id'],
      0,
    );
  }

  let parsed: SuccessEnvelope<T> | ErrorEnvelope | null = null;
  try {
    parsed = (await response.json()) as SuccessEnvelope<T> | ErrorEnvelope;
  } catch {
    throw new ApiClientError(
      'INTERNAL',
      `Unexpected non-JSON upload response (${response.status}).`,
      headers['X-Request-Id'],
      response.status,
    );
  }

  if (!response.ok || (parsed && 'error' in parsed)) {
    const errPayload: {
      code: string;
      message: string;
      requestId: string;
      fieldErrors?: Record<string, string[]>;
    } =
      parsed && 'error' in parsed
        ? parsed.error
        : {
            code:
              response.status === 401
                ? 'UNAUTHENTICATED'
                : response.status === 403
                  ? 'PERMISSION_DENIED'
                  : 'INTERNAL',
            message: `Upload failed with HTTP ${response.status}.`,
            requestId: headers['X-Request-Id'],
          };

    const clientError = new ApiClientError(
      errPayload.code,
      errPayload.message,
      errPayload.requestId || headers['X-Request-Id'],
      response.status,
      errPayload.fieldErrors,
    );
    if (response.status === 401 && !options.skipAuth && unauthenticatedHandler) {
      unauthenticatedHandler(clientError);
    }
    throw clientError;
  }

  return (parsed as SuccessEnvelope<T>).data;
}

export async function apiFetchBlob(
  path: string,
  options: Omit<ApiRequestOptions, 'body'> = {},
): Promise<{ blob: Blob; contentType: string; filename?: string }> {
  const headers = await buildHeaders(options, false);

  const response = await fetch(`${getApiBaseUrl()}${path}`, {
    method: options.method ?? 'GET',
    headers,
    cache: 'no-store',
    signal: options.signal,
  });

  if (!response.ok) {
    let message = `Download failed with HTTP ${response.status}.`;
    let code = response.status === 401 ? 'UNAUTHENTICATED' : 'INTERNAL';
    let requestId = headers['X-Request-Id'];
    try {
      const json = (await response.json()) as ErrorEnvelope;
      if (json && 'error' in json) {
        code = json.error.code;
        message = json.error.message;
        requestId = json.error.requestId || requestId;
      }
    } catch {
      // keep fallback message
    }
    const clientError = new ApiClientError(code, message, requestId, response.status);
    if (response.status === 401 && !options.skipAuth && unauthenticatedHandler) {
      unauthenticatedHandler(clientError);
    }
    throw clientError;
  }

  const disposition = response.headers.get('content-disposition') ?? '';
  const filenameMatch = disposition.match(/filename="?([^"]+)"?/i);

  return {
    blob: await response.blob(),
    contentType: response.headers.get('content-type') || 'application/octet-stream',
    filename: filenameMatch?.[1],
  };
}

export function getMediaStreamUrl(
  assetId: string,
  ticket: string,
  variant: 'preview' | 'original' = 'preview',
): string {
  return `${getApiBaseUrl()}/assets/${assetId}/content?ticket=${encodeURIComponent(ticket)}&variant=${variant}`;
}
