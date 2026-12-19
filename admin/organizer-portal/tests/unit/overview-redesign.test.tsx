import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { Capability } from '@mk/shared-types';
import { AuthProvider, useAuth } from '../../src/providers/auth-provider';
import { EditionProvider } from '../../src/providers/edition-provider';
import { ToastProvider } from '../../src/providers/toast-provider';
import { SELECTED_EDITION_STORAGE_KEY } from '../../src/lib/format';
import { authService } from '../../src/services/auth.service';
import { editionsService } from '../../src/services/editions.service';
import { applicationsService } from '../../src/services/applications.service';
import { reportsService } from '../../src/services/reports.service';
import { auditService } from '../../src/services/audit.service';
import { eventsService } from '../../src/services/events.service';
import { selectionService } from '../../src/services/selection.service';
import { notificationsService } from '../../src/services/notifications.service';
import { systemHealthService } from '../../src/services/system-health.service';
import { OverviewDashboard } from '../../src/features/overview/OverviewDashboard';
import {
  buildMonthCalendarCells,
  computeEditionReadiness,
  describeAuditActivity,
  getTodayPartsInTimezone,
} from '../../src/features/overview/overview-utils';
import type { AdminSessionData, MeProfile, PageantEdition } from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/overview',
  useSearchParams: () => new URLSearchParams(),
}));

const EDITION_2027: PageantEdition = {
  id: 'ed-2027',
  title: 'Miss Karnataka 2027',
  editionLabel: '2027 Edition',
  publicSlug: 'miss-karnataka-2027',
  state: 'REGISTRATION_OPEN',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: null,
  registrationClosesAt: null,
  activeEligibilityVersionId: 'elig-1',
  activeFeeVersionId: 'fee-1',
  publishedScheduleCount: 2,
  selectionStageCount: 3,
  createdAt: '2026-11-01T00:00:00.000Z',
  updatedAt: '2026-12-01T00:00:00.000Z',
};

const EDITION_2026: PageantEdition = {
  id: 'ed-2026',
  title: 'Miss Karnataka 2026',
  editionLabel: '2026 Edition',
  publicSlug: 'miss-karnataka-2026',
  state: 'COMPLETED',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: null,
  registrationClosesAt: null,
  activeEligibilityVersionId: 'elig-0',
  activeFeeVersionId: null,
  publishedScheduleCount: 0,
  selectionStageCount: 0,
  createdAt: '2025-11-01T00:00:00.000Z',
  updatedAt: '2026-06-01T00:00:00.000Z',
};

function buildSession(caps: Capability[]): AdminSessionData {
  return {
    user: {
      id: 'u-admin-1',
      displayName: 'Kavya Organizer',
      email: 'kavya@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'kavya@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: caps,
    eventCapabilities: {},
    assignedRoles: [
      {
        assignmentId: 'assign-1',
        scopeType: 'PLATFORM',
        eventId: null,
        roleCode: 'SUPER_ADMIN',
        roleName: 'Super Administrator',
      },
    ],
    restrictions: [],
  };
}

function buildMe(): MeProfile {
  return {
    id: 'u-admin-1',
    externalAuthProvider: 'FIREBASE',
    displayName: 'Kavya Organizer',
    phoneNumber: null,
    phoneVerified: false,
    email: 'kavya@misskarnataka.in',
    emailVerified: true,
    accountState: 'ACTIVE',
    createdAt: '2026-11-01T00:00:00.000Z',
    updatedAt: '2026-12-01T00:00:00.000Z',
    consents: [],
  };
}

async function renderOverview(caps: Capability[]) {
  const qc = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession(caps));
  vi.spyOn(authService, 'getMe').mockResolvedValue(buildMe());
  vi.spyOn(editionsService, 'listEvents').mockResolvedValue([EDITION_2027, EDITION_2026]);
  vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
    status: 'ok',
    service: 'api',
    timestamp: new Date().toISOString(),
    checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
  });
  window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, EDITION_2027.id);

  let authRef!: ReturnType<typeof useAuth>;
  function AuthBoot() {
    authRef = useAuth();
    return null;
  }

  render(
    <QueryClientProvider client={qc}>
      <ToastProvider>
        <AuthProvider>
          <AuthBoot />
          <EditionProvider>
            <OverviewDashboard />
          </EditionProvider>
        </AuthProvider>
      </ToastProvider>
    </QueryClientProvider>,
  );

  await act(async () => {
    await authRef.signInWithBearerToken('test-token');
  });
}

describe('Organizer Overview redesign', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
  });

  it('computes readiness, calendar grid, and audit activity descriptions accurately', () => {
    const partialReadiness = computeEditionReadiness(EDITION_2026, 0, 0);
    expect(partialReadiness.completedCount).toBe(2);
    expect(partialReadiness.totalCount).toBe(5);
    expect(partialReadiness.percentage).toBe(40);

    const fullReadiness = computeEditionReadiness(EDITION_2027, 3, 2);
    expect(fullReadiness.completedCount).toBe(5);
    expect(fullReadiness.percentage).toBe(100);

    const cells = buildMonthCalendarCells(2026, 11); // December 2026
    expect(cells).toHaveLength(42);
    expect(cells.filter((c) => c.inMonth)).toHaveLength(31);

    const appActivity = describeAuditActivity(
      {
        id: 'aud-1',
        actorUserId: 'u-1',
        actorType: 'ADMIN',
        eventId: EDITION_2027.id,
        action: 'IDENTITY_VERIFICATION_VERIFIED',
        entityType: 'APPLICATION',
        entityId: '11111111-1111-4111-8111-111111111111',
        reasonCode: null,
        requestId: 'req-1',
        source: 'REST_API',
        createdAt: new Date().toISOString(),
      },
      EDITION_2027.id,
    );
    expect(appActivity.title).toBe('Identity verified');
    expect(appActivity.href).toBe('/contestants/11111111-1111-4111-8111-111111111111');
  });

  it('loads live backend stats, switches editions, changes chart range, filters calendar & contestants', async () => {
    const todayParts = getTodayPartsInTimezone('Asia/Kolkata');

    const getDashboardSpy = vi
      .spyOn(applicationsService, 'getDashboard')
      .mockImplementation(async (eventId) => ({
        eventId,
        totalApplications: eventId === EDITION_2027.id ? 42 : 120,
        submittedCount: eventId === EDITION_2027.id ? 31 : 98,
        verifiedCount: eventId === EDITION_2027.id ? 19 : 84,
        shortlistedCount: eventId === EDITION_2027.id ? 8 : 25,
        pendingReviewCount: eventId === EDITION_2027.id ? 7 : 0,
        pendingIdCount: eventId === EDITION_2027.id ? 5 : 0,
        actionRequiredCount: eventId === EDITION_2027.id ? 3 : 1,
        pendingSelectionCount: eventId === EDITION_2027.id ? 4 : 0,
        paymentExceptions: 1,
        pendingRefundCount: 2,
        kycCounts: {
          notStarted: 4,
          incomplete: 2,
          pendingReview: 5,
          underReview: 0,
          actionRequired: 1,
          verified: 19,
          rejected: 0,
        },
      }));

    vi.spyOn(reportsService, 'getAnalyticsOverview').mockImplementation(async (eventId) => ({
      eventId,
      timezone: 'Asia/Kolkata',
      totalApplications: eventId === EDITION_2027.id ? 42 : 120,
      submittedCount: eventId === EDITION_2027.id ? 31 : 98,
      verifiedCount: eventId === EDITION_2027.id ? 19 : 84,
      pendingReviewCount: eventId === EDITION_2027.id ? 7 : 0,
      pendingIdentityCount: eventId === EDITION_2027.id ? 5 : 0,
      shortlistedCount: eventId === EDITION_2027.id ? 8 : 25,
      capturedPaymentCount: 30,
      grossCollectedPaise: 450000,
      refundedPaise: 0,
      netCollectedPaise: 450000,
      pendingRefundCount: 2,
      byApplicationState: {} as never,
      byReviewState: {
        NOT_STARTED: 4,
        IN_REVIEW: 3,
        ACTION_REQUIRED: 3,
        RESUBMITTED: 0,
        VERIFIED: 19,
        NOT_APPROVED: 0,
      },
      byIdentityState: {} as never,
    }));

    const trendsSpy = vi.spyOn(reportsService, 'getApplicationTrends').mockResolvedValue({
      eventId: EDITION_2027.id,
      timezone: 'Asia/Kolkata',
      from: '2026-12-01T00:00:00.000Z',
      to: '2026-12-18T00:00:00.000Z',
      totals: { created: 14, submitted: 10, verified: 6 },
      points: [{ date: todayParts.dateKey, createdCount: 6, submittedCount: 4, verifiedCount: 3 }],
    });

    vi.spyOn(reportsService, 'getDistrictAnalytics').mockResolvedValue({
      eventId: EDITION_2027.id,
      totalApplications: 42,
      districts: [
        {
          districtId: 'd-blr',
          districtCode: 'BLR',
          districtName: 'Bengaluru Urban',
          applicationCount: 24,
          submittedCount: 18,
          verifiedCount: 12,
        },
      ],
    });

    const listAppsSpy = vi.spyOn(applicationsService, 'listApplications').mockResolvedValue({
      items: [
        {
          id: 'app-real-1',
          contestantCode: 'MK27-001',
          fullName: 'Meghana Hegde',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          identityVerificationState: 'VERIFIED',
          reviewState: 'IN_REVIEW',
          currentSelectionStageId: null,
          currentSelectionResult: null,
          finalOutcome: 'NONE',
          currentDistrictId: 'd-blr',
          currentDistrict: { id: 'd-blr', code: 'BLR', name: 'Bengaluru Urban' },
          submittedAt: new Date().toISOString(),
          createdAt: new Date().toISOString(),
        },
      ],
      nextCursor: null,
    });

    vi.spyOn(auditService, 'listAuditLogs').mockResolvedValue({
      items: [
        {
          id: 'aud-1',
          actorUserId: 'u-admin-1',
          actorType: 'ADMIN',
          eventId: EDITION_2027.id,
          action: 'PORTFOLIO_ASSET_APPROVED',
          entityType: 'APPLICATION',
          entityId: '11111111-1111-4111-8111-111111111111',
          reasonCode: null,
          requestId: 'req-1',
          source: 'REST_API',
          createdAt: new Date().toISOString(),
        },
      ],
      nextCursor: null,
    });

    vi.spyOn(eventsService, 'listSchedules').mockResolvedValue({
      timezone: 'Asia/Kolkata',
      items: [
        {
          id: 'sched-1',
          eventId: EDITION_2027.id,
          title: 'Mysuru Zonal Audition',
          description: 'Morning check-in',
          scheduleType: 'AUDITION',
          startsAt: new Date(`${todayParts.dateKey}T10:00:00+05:30`).toISOString(),
          endsAt: new Date(`${todayParts.dateKey}T13:00:00+05:30`).toISOString(),
          venueDetails: 'Mysuru Convention Hall',
          published: true,
          createdAt: new Date().toISOString(),
        },
      ],
      nextCursor: null,
    });

    vi.spyOn(selectionService, 'listStages').mockResolvedValue([
      {
        id: 'st-1',
        eventId: EDITION_2027.id,
        code: 'AUDITIONS',
        name: 'Auditions',
        displayOrder: 0,
        isFinalStage: false,
        createdAt: new Date().toISOString(),
      },
    ]);

    vi.spyOn(notificationsService, 'listCampaigns').mockResolvedValue({
      items: [
        {
          id: 'camp-1',
          eventId: EDITION_2027.id,
          title: 'Audition Reminder',
          body: 'Bring ID proof.',
          audienceSpecJson: { segment: 'SUBMITTED_APPLICANTS' },
          state: 'PENDING_APPROVAL',
          resolvedCount: 31,
          draftedByUserId: 'u-admin-1',
          approvedByUserId: null,
          createdAt: new Date().toISOString(),
          updatedAt: new Date().toISOString(),
        },
      ],
      nextCursor: null,
    });

    await renderOverview([
      'DASHBOARD_READ',
      'EVENT_READ',
      'APPLICATION_READ',
      'PORTFOLIO_REVIEW',
      'IDENTITY_DOCUMENT_READ',
      'SELECTION_READ',
      'PAYMENT_READ',
      'SCHEDULE_MANAGE',
      'NOTIFICATION_READ',
      'REPORT_READ',
      'AUDIT_READ',
    ]);

    // Real greeting & live contestant + event + activity data
    await waitFor(
      () => {
        expect(
          screen.getByRole('heading', { level: 1, name: /Kavya Organizer/i }),
        ).toBeInTheDocument();
        expect(screen.getByText('Meghana Hegde')).toBeInTheDocument();
        expect(screen.getByText('Mysuru Zonal Audition')).toBeInTheDocument();
        expect(screen.getByText('Portfolio approved')).toBeInTheDocument();
      },
      { timeout: 4000 },
    );

    // Live edition KPIs rendered & linked (42 total, 31 submitted, 19 verified, 8 shortlisted)
    expect(screen.getByRole('link', { name: /Across this edition/i })).toHaveTextContent('42');
    expect(screen.getByRole('link', { name: /Ready for review/i })).toHaveTextContent('31');
    expect(screen.getByRole('link', { name: /Identity & review approved/i })).toHaveTextContent(
      '19',
    );
    expect(screen.getByRole('link', { name: /Advanced applicants/i })).toHaveTextContent('8');

    // Dynamic readiness & Create event CTA
    expect(screen.getByText('5 of 5')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: /Create event/i })).toHaveAttribute(
      'href',
      '/events?create=1',
    );

    // Chart range filter invokes backend API with updated window
    fireEvent.click(screen.getByRole('button', { name: '7D' }));
    await waitFor(() => {
      expect(trendsSpy.mock.calls.length).toBeGreaterThanOrEqual(2);
    });

    // Contestant inline filter calls backend search
    const filterInput = screen.getByLabelText('Filter recent contestants');
    fireEvent.change(filterInput, { target: { value: 'Meghana' } });
    await waitFor(() => {
      expect(listAppsSpy).toHaveBeenCalledWith(
        EDITION_2027.id,
        expect.objectContaining({ search: 'Meghana' }),
      );
    });

    // Notification indicator shows pending campaign and opens popover
    const notifyBtn = screen.getByRole('button', { name: 'Notifications' });
    expect(screen.getByLabelText(/1 pending notification campaigns/i)).toBeInTheDocument();
    fireEvent.click(notifyBtn);
    expect(await screen.findByText('Audition Reminder')).toBeInTheDocument();

    // Calendar date click filters schedule cards
    const todayBtn = screen.getByRole('button', {
      name: new RegExp(`^${todayParts.dateKey}`),
    });
    fireEvent.click(todayBtn);
    expect(screen.getByText('Mysuru Zonal Audition')).toBeInTheDocument();

    // Switching edition via custom lavender dropdown updates dashboard queries
    const editionButton = screen.getByRole('button', { name: 'Select pageant edition' });
    fireEvent.click(editionButton);
    const edition2026Option = await screen.findByRole('option', {
      name: /2026 Edition/i,
    });
    fireEvent.click(edition2026Option);
    await waitFor(() => {
      expect(getDashboardSpy).toHaveBeenCalledWith(EDITION_2026.id);
    });
  }, 15000);

  it('respects role-based permissions for restricted reviewers and opens/closes mobile nav cleanly', async () => {
    vi.spyOn(applicationsService, 'getDashboard').mockResolvedValue({
      eventId: EDITION_2027.id,
      totalApplications: 42,
      submittedCount: 31,
      verifiedCount: 19,
      shortlistedCount: 8,
      pendingReviewCount: 7,
      pendingIdCount: 5,
      actionRequiredCount: 3,
      pendingSelectionCount: 4,
      paymentExceptions: 1,
      pendingRefundCount: 2,
    });
    vi.spyOn(applicationsService, 'listApplications').mockResolvedValue({
      items: [],
      nextCursor: null,
    });
    vi.spyOn(eventsService, 'listSchedules').mockResolvedValue({
      timezone: 'Asia/Kolkata',
      items: [],
      nextCursor: null,
    });

    await renderOverview(['DASHBOARD_READ', 'EVENT_READ', 'APPLICATION_READ', 'PORTFOLIO_REVIEW']);

    await waitFor(() => {
      expect(screen.getByText('Portfolio review')).toBeInTheDocument();
    });

    // Restricted reviewer should NOT see Refund approvals, Create event, or Audit activity
    expect(screen.queryByText('Refund approvals')).not.toBeInTheDocument();
    expect(screen.queryByRole('link', { name: /Create event/i })).not.toBeInTheDocument();
    expect(
      screen.getByText(/Application trend analytics require Reports permission/i),
    ).toBeInTheDocument();
    expect(screen.getByText(/Recent activity feed requires audit log access/i)).toBeInTheDocument();

    // Mobile nav drawer opens and closes without leaving blocking dialog
    fireEvent.click(screen.getByRole('button', { name: 'Open navigation menu' }));
    expect(await screen.findByRole('dialog', { name: 'Organizer navigation' })).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Close menu' }));
    await waitFor(() => {
      expect(
        screen.queryByRole('dialog', { name: 'Organizer navigation' }),
      ).not.toBeInTheDocument();
    });
  }, 15000);
});
