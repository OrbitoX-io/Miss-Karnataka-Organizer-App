import { afterEach, describe, expect, it, vi } from 'vitest';
import {
  ApiClientError,
  apiFetch,
  apiFetchBlob,
  registerAppCheckTokenProvider,
  registerTokenProvider,
  registerUnauthenticatedHandler,
} from '../../src/services/api/api-client';

describe('apiFetch client', () => {
  afterEach(() => {
    vi.restoreAllMocks();
    registerTokenProvider(() => null);
    registerAppCheckTokenProvider(() => null);
    registerUnauthenticatedHandler(null);
  });

  it('attaches Bearer, X-Firebase-AppCheck, X-Request-Id, and Idempotency-Key headers and unwraps data', async () => {
    registerTokenProvider(() => 'firebase-id-token-123');
    registerAppCheckTokenProvider(() => 'app-check-token-456');
    const fetchSpy = vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(
        JSON.stringify({
          data: { ok: true },
          meta: { requestId: 'req_1', servedAt: '2027-01-01T00:00:00Z' },
        }),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      ),
    );

    const res = await apiFetch<{ ok: boolean }>('/admin/events', {
      method: 'POST',
      idempotencyKey: 'idem-xyz',
      body: { title: 'Miss Karnataka 2027' },
    });

    expect(res).toEqual({ ok: true });
    expect(fetchSpy).toHaveBeenCalledTimes(1);
    const [, init] = fetchSpy.mock.calls[0];
    const headers = init?.headers as Record<string, string>;
    expect(headers.Authorization).toBe('Bearer firebase-id-token-123');
    expect(headers['X-Firebase-AppCheck']).toBe('app-check-token-456');
    expect(headers['X-Step-Up-Token']).toBeUndefined();
    expect(headers['Idempotency-Key']).toBe('idem-xyz');
    expect(headers['X-Request-Id']).toMatch(/^web_/);
  });

  it('throws ApiClientError and invokes unauthenticatedHandler on 401', async () => {
    const onUnauth = vi.fn();
    registerUnauthenticatedHandler(onUnauth);
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(
        JSON.stringify({
          error: {
            code: 'UNAUTHENTICATED',
            message: 'Session expired',
            requestId: 'req_401',
          },
        }),
        { status: 401, headers: { 'Content-Type': 'application/json' } },
      ),
    );

    await expect(apiFetch('/me')).rejects.toBeInstanceOf(ApiClientError);
    expect(onUnauth).toHaveBeenCalledTimes(1);
  });

  it('does not invoke unauthenticatedHandler on 401 when skipAuth is true (ticketed media)', async () => {
    const onUnauth = vi.fn();
    registerUnauthenticatedHandler(onUnauth);
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(
        JSON.stringify({
          error: {
            code: 'UNAUTHENTICATED',
            message: 'Media stream ticket has already been used or expired.',
            requestId: 'req_media_401',
          },
        }),
        { status: 401, headers: { 'Content-Type': 'application/json' } },
      ),
    );

    await expect(
      apiFetchBlob('/assets/a1/content?ticket=used&variant=original', { skipAuth: true }),
    ).rejects.toBeInstanceOf(ApiClientError);
    expect(onUnauth).not.toHaveBeenCalled();
  });
});
