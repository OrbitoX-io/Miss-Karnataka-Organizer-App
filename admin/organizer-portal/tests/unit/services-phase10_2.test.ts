import { afterEach, describe, expect, it, vi } from 'vitest';
import { registerTokenProvider } from '../../src/services/api/api-client';
import { applicationsService } from '../../src/services/applications.service';
import { authService } from '../../src/services/auth.service';
import { editionsService } from '../../src/services/editions.service';
import { eventsService } from '../../src/services/events.service';
import { notificationsService } from '../../src/services/notifications.service';
import { paymentsService } from '../../src/services/payments.service';
import { reportsService } from '../../src/services/reports.service';
import { sponsorsService } from '../../src/services/sponsors.service';

function jsonOk(data: unknown) {
  return new Response(
    JSON.stringify({
      data,
      meta: { requestId: 'req_u1', servedAt: '2026-12-03T10:00:00Z' },
    }),
    { status: 200, headers: { 'Content-Type': 'application/json' } },
  );
}

describe('Phase 10.2 service modules', () => {
  afterEach(() => {
    vi.restoreAllMocks();
    registerTokenProvider(() => null);
  });

  it('calls GET /admin/auth/session via authService.getSession()', async () => {
    registerTokenProvider(() => 'tok_1');
    const spy = vi.spyOn(globalThis, 'fetch').mockResolvedValue(jsonOk({ user: { id: 'u1' } }));
    await authService.getSession();
    expect(String(spy.mock.calls[0][0])).toMatch(/\/admin\/auth\/session$/);
  });

  it('serializes all Phase 10.1 application filters into query params', async () => {
    registerTokenProvider(() => 'tok_1');
    const spy = vi
      .spyOn(globalThis, 'fetch')
      .mockResolvedValue(jsonOk({ items: [], nextCursor: null }));
    await applicationsService.listApplications('ev1', {
      districtId: 'd1',
      paymentState: 'CAPTURED',
      identityVerificationState: 'VERIFIED',
      selectionStageId: 's1',
      createdFrom: '2026-11-01T00:00:00Z',
      createdTo: '2026-11-30T23:59:59Z',
      search: 'MK27',
      limit: 20,
    });
    const url = new URL(String(spy.mock.calls[0][0]));
    expect(url.searchParams.get('districtId')).toBe('d1');
    expect(url.searchParams.get('paymentState')).toBe('CAPTURED');
    expect(url.searchParams.get('identityVerificationState')).toBe('VERIFIED');
    expect(url.searchParams.get('selectionStageId')).toBe('s1');
    expect(url.searchParams.get('createdFrom')).toBe('2026-11-01T00:00:00Z');
    expect(url.searchParams.get('createdTo')).toBe('2026-11-30T23:59:59Z');
    expect(url.searchParams.get('search')).toBe('MK27');
  });

  it('calls analytics endpoints and listExports cleanly', async () => {
    registerTokenProvider(() => 'tok_1');
    const spy = vi
      .spyOn(globalThis, 'fetch')
      .mockImplementation(async () => jsonOk({ items: [], nextCursor: null }));

    await reportsService.getAnalyticsOverview('ev1');
    await reportsService.getApplicationTrends('ev1', { from: '2026-11-01T00:00:00Z' });
    await reportsService.getDistrictAnalytics('ev1');
    await reportsService.getPaymentSummaryAnalytics('ev1');
    await reportsService.getSelectionAnalytics('ev1');
    await reportsService.listExports('ev1', { exportType: 'PAYMENTS_CSV', state: 'COMPLETED' });

    const paths = spy.mock.calls.map((c) => new URL(String(c[0])).pathname);
    expect(paths.some((p) => p.endsWith('/analytics/overview'))).toBe(true);
    expect(paths.some((p) => p.endsWith('/analytics/application-trends'))).toBe(true);
    expect(paths.some((p) => p.endsWith('/analytics/districts'))).toBe(true);
    expect(paths.some((p) => p.endsWith('/analytics/payment-summary'))).toBe(true);
    expect(paths.some((p) => p.endsWith('/analytics/selection'))).toBe(true);
    expect(paths.some((p) => p.endsWith('/exports'))).toBe(true);
  });

  it('covers notification campaigns, sponsors logo pipeline, schedules PATCH, versions, and refund rejection', async () => {
    registerTokenProvider(() => 'tok_1');
    const spy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('/public-media/') && String(input).endsWith('/content')) {
        return new Response(new Uint8Array([0x89, 0x50, 0x4e, 0x47]), {
          status: 200,
          headers: { 'Content-Type': 'image/png' },
        });
      }
      return jsonOk({});
    });

    await notificationsService.listCampaigns('ev1', { state: 'SENT' });
    await sponsorsService.listSponsorTiers('ev1');
    await sponsorsService.listSponsors('ev1', { published: true });
    await sponsorsService.updateSponsor('ev1', 'sp1', { brandName: 'Updated Brand' });
    await sponsorsService.createSponsorLogoUploadSession('ev1', {
      declaredMimeType: 'image/png',
      expectedBytes: 500,
    });
    await sponsorsService.uploadSponsorLogoContent('ev1', 'sess1', new Blob(['png']));
    await sponsorsService.completeSponsorLogoUpload('ev1', 'sess1');
    await sponsorsService.getUnpublishedSponsorPreview('ev1', 'pub1');
    await sponsorsService.publishSponsorMedia('ev1', 'pub1', true);
    await eventsService.listSchedules('ev1', { published: false });
    await eventsService.updateSchedule('ev1', 'sch1', { title: 'Updated Audition' });
    await editionsService.listEligibilityVersions('ev1');
    await editionsService.listFeeVersions('ev1');
    await paymentsService.rejectRefund('ev1', 'ref1', 'Invalid claim');

    expect(spy.mock.calls.length).toBe(14);
    const rejCall = spy.mock.calls[13];
    expect(String(rejCall[0])).toMatch(/\/refunds\/ref1\/rejection$/);
    const rejHeaders = rejCall[1]?.headers as Record<string, string>;
    expect(rejHeaders['X-Step-Up-Token']).toBeUndefined();
    expect(rejHeaders['Idempotency-Key']).toBeTruthy();
  });
});
