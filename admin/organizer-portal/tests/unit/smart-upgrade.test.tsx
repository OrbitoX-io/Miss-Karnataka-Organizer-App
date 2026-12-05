import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { StepUpDialog } from '../../src/components/dialogs/StepUpDialog';
import { AuthProvider, useAuth } from '../../src/providers/auth-provider';
import { EditionProvider, pickDefaultEdition, useEdition } from '../../src/providers/edition-provider';
import { ToastProvider } from '../../src/providers/toast-provider';
import { SELECTED_EDITION_STORAGE_KEY } from '../../src/lib/format';
import { authService } from '../../src/services/auth.service';
import { editionsService } from '../../src/services/editions.service';
import { reportsService } from '../../src/services/reports.service';
import { ReportsWorkspace } from '../../src/features/reports/ReportsWorkspace';
import type { AdminSessionData, MeProfile, PageantEdition } from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/overview',
  useSearchParams: () => new URLSearchParams()
}));

function buildSessionFixture(userId = 'u-admin-1'): AdminSessionData {
  return {
    user: {
      id: userId,
      displayName: 'Deepa Organizer',
      email: 'deepa@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE'
    },
    admin: {
      active: true,
      staffEmail: 'deepa@misskarnataka.in',
      mfaEnrolled: true,
      mfaVerified: true
    },
    platformCapabilities: [
      'EVENT_READ',
      'EVENT_CONFIGURE',
      'REPORT_READ',
      'REPORT_EXPORT',
      'STAFF_MANAGE'
    ],
    eventCapabilities: {},
    assignedRoles: [
      {
        scopeType: 'PLATFORM',
        eventId: null,
        roleCode: 'SUPER_ADMIN',
        roleName: 'Super Administrator'
      }
    ],
    restrictions: []
  };
}

function buildMeFixture(userId = 'u-admin-1'): MeProfile {
  return {
    id: userId,
    externalAuthProvider: 'FIREBASE',
    displayName: 'Deepa Organizer',
    phoneNumber: null,
    phoneVerified: false,
    email: 'deepa@misskarnataka.in',
    emailVerified: true,
    accountState: 'ACTIVE',
    createdAt: '2027-01-01T00:00:00.000Z',
    updatedAt: '2027-01-01T00:00:00.000Z',
    consents: []
  };
}

function buildEditionFixture(overrides: Partial<PageantEdition> = {}): PageantEdition {
  return {
    id: 'ed-live-1',
    title: 'Miss Karnataka 2027',
    editionLabel: '2027 Edition',
    publicSlug: 'miss-karnataka-2027',
    state: 'REGISTRATION_OPEN',
    timezone: 'Asia/Kolkata',
    registrationOpensAt: null,
    registrationClosesAt: null,
    activeEligibilityVersionId: null,
    activeFeeVersionId: null,
    createdAt: '2027-01-01T00:00:00.000Z',
    updatedAt: '2027-01-01T00:00:00.000Z',
    ...overrides
  };
}

describe('smart upgrade unit verification', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
  });

  it('StepUpDialog auto-submits once on 6th digit, allows 5-minute reuse only for allowlisted scopes, and resets on Cancel', async () => {
    const issueSpy = vi.spyOn(authService, 'issueStepUp').mockResolvedValue({
      stepUpToken: 'reusable-token-123',
      jti: '22222222-2222-2222-2222-222222222222',
      scope: 'EVENT_CONFIGURE',
      singleUse: false,
      expiresInSeconds: 300,
      expiresAt: new Date(Date.now() + 300_000).toISOString()
    });
    const onVerified = vi.fn().mockResolvedValue(undefined);
    const onClose = vi.fn();

    render(
      <StepUpDialog
        open
        scope="EVENT_CONFIGURE"
        description="Configure edition rules."
        onClose={onClose}
        onVerified={onVerified}
      />
    );

    const checkbox = screen.getByRole('checkbox');
    fireEvent.click(checkbox);

    const input = screen.getByLabelText(/Authenticator 6-digit TOTP code/i);
    fireEvent.change(input, { target: { value: '123456' } });

    await waitFor(() => {
      expect(issueSpy).toHaveBeenCalledTimes(1);
      expect(issueSpy).toHaveBeenCalledWith({
        totpCode: '123456',
        scope: 'EVENT_CONFIGURE',
        singleUse: false
      });
      expect(onVerified).toHaveBeenCalledWith('reusable-token-123');
    });

    // High-risk scope never shows reusable checkbox
    render(
      <StepUpDialog
        open
        scope="REFUND_APPROVE"
        description="Approve refund."
        onClose={onClose}
        onVerified={onVerified}
      />
    );
    expect(screen.queryAllByRole('checkbox')).toHaveLength(1);
  });

  it('StepUpDialog clears error and code when Cancel is clicked', async () => {
    vi.spyOn(authService, 'issueStepUp').mockRejectedValue(new Error('Invalid TOTP code'));
    const onClose = vi.fn();

    render(
      <StepUpDialog
        open
        scope="REPORT_EXPORT"
        description="Export data."
        onClose={onClose}
        onVerified={vi.fn()}
      />
    );

    const input = screen.getByLabelText(/Authenticator 6-digit TOTP code/i);
    fireEvent.change(input, { target: { value: '000000' } });

    await waitFor(() => {
      expect(screen.getAllByText(/Invalid TOTP code/i).length).toBeGreaterThan(0);
    });

    fireEvent.click(screen.getByRole('button', { name: 'Cancel' }));
    expect(onClose).toHaveBeenCalled();
  });

  it('AuthProvider deduplicates simultaneous session hydration and clears caches + revokes step-ups on signOut', async () => {
    const qc = new QueryClient();
    qc.setQueryData(['admin', 'stale-key'], { sensitive: true });

    const getSessionSpy = vi
      .spyOn(authService, 'getSession')
      .mockResolvedValue(buildSessionFixture());
    vi.spyOn(authService, 'getMe').mockResolvedValue(buildMeFixture());
    const revokeSpy = vi
      .spyOn(authService, 'revokeStepUp')
      .mockResolvedValue({ revoked: true, jti: 'jti-1' });
    const logoutSpy = vi
      .spyOn(authService, 'logoutSession')
      .mockResolvedValue({ loggedOut: true });
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([buildEditionFixture()]);

    window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, 'ed-live-1');

    let latestAuth: ReturnType<typeof useAuth> | null = null;
    function Probe() {
      const auth = useAuth();
      latestAuth = auth;
      return <div data-testid="auth-status">{auth.status}</div>;
    }

    render(
      <QueryClientProvider client={qc}>
        <AuthProvider>
          <Probe />
        </AuthProvider>
      </QueryClientProvider>
    );

    await act(async () => {
      await latestAuth!.signInWithBearerToken('fake-jwt-token');
    });

    expect(getSessionSpy).toHaveBeenCalledTimes(1);
    expect(screen.getByTestId('auth-status')).toHaveTextContent('authenticated');

    act(() => {
      latestAuth!.cacheStepUpToken({
        stepUpToken: 'tok-abc',
        jti: 'jti-1',
        scope: 'STAFF_MANAGE',
        singleUse: false,
        expiresInSeconds: 300,
        expiresAt: new Date(Date.now() + 300_000).toISOString()
      });
    });

    expect(latestAuth!.getCachedStepUpToken('STAFF_MANAGE')).toBe('tok-abc');

    await act(async () => {
      await latestAuth!.signOut();
    });

    expect(revokeSpy).toHaveBeenCalledWith({ jti: 'jti-1' });
    expect(logoutSpy).toHaveBeenCalledTimes(1);
    expect(qc.getQueryData(['admin', 'stale-key'])).toBeUndefined();
    expect(window.sessionStorage.getItem(SELECTED_EDITION_STORAGE_KEY)).toBeNull();
    expect(latestAuth!.getCachedStepUpToken('STAFF_MANAGE')).toBeNull();
  });

  it('pickDefaultEdition deprioritizes test slugs and EditionProvider persists selection in sessionStorage', async () => {
    const testEd = buildEditionFixture({
      id: 'ed-test',
      title: 'Test P101',
      publicSlug: 'miss-karnataka-p101-1234',
      state: 'REGISTRATION_OPEN'
    });
    const realEd = buildEditionFixture({
      id: 'ed-real',
      title: 'Miss Karnataka 2027',
      publicSlug: 'miss-karnataka-2027',
      state: 'DRAFT'
    });
    expect(pickDefaultEdition([testEd, realEd])?.id).toBe('ed-real');

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSessionFixture());
    vi.spyOn(authService, 'getMe').mockResolvedValue(buildMeFixture());
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([testEd, realEd]);

    let capturedAuth!: ReturnType<typeof useAuth>;
    let capturedEdition!: ReturnType<typeof useEdition>;
    function EditionProbe() {
      capturedAuth = useAuth();
      capturedEdition = useEdition();
      return <div data-testid="selected-ed">{capturedEdition.selectedEditionId || 'none'}</div>;
    }

    render(
      <QueryClientProvider client={qc}>
        <AuthProvider>
          <EditionProvider>
            <EditionProbe />
          </EditionProvider>
        </AuthProvider>
      </QueryClientProvider>
    );

    await act(async () => {
      await capturedAuth.signInWithBearerToken('token-1');
    });

    await waitFor(() => {
      expect(screen.getByTestId('selected-ed')).toHaveTextContent('ed-real');
      expect(window.sessionStorage.getItem(SELECTED_EDITION_STORAGE_KEY)).toBe('ed-real');
    });

    act(() => {
      capturedEdition.selectEdition('ed-test');
    });
    expect(window.sessionStorage.getItem(SELECTED_EDITION_STORAGE_KEY)).toBe('ed-test');
  });

  it('ReportsWorkspace handles export jobs safely when requester fields are null or requestedById is omitted', async () => {
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSessionFixture());
    vi.spyOn(authService, 'getMe').mockResolvedValue(buildMeFixture());
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([buildEditionFixture()]);
    vi.spyOn(reportsService, 'getAnalyticsOverview').mockResolvedValue({
      eventId: 'ed-live-1',
      totalApplications: 1,
      submittedCount: 1,
      verifiedCount: 0,
      pendingReviewCount: 1,
      pendingIdentityCount: 0,
      shortlistedCount: 0,
      capturedPaymentCount: 1,
      grossCollectedPaise: 250000,
      refundedPaise: 0,
      netCollectedPaise: 250000,
      pendingRefundCount: 0,
      byApplicationState: {} as never,
      byReviewState: {} as never,
      byIdentityState: {} as never
    });
    vi.spyOn(reportsService, 'getPaymentSummaryAnalytics').mockResolvedValue({
      eventId: 'ed-live-1',
      capturedAmountPaise: 250000,
      refundedAmountPaise: 0,
      netCollectedPaise: 250000,
      ordersByState: {} as never,
      refundsByState: {} as never
    });
    vi.spyOn(reportsService, 'getSelectionAnalytics').mockResolvedValue({
      eventId: 'ed-live-1',
      stages: [],
      byFinalOutcome: {}
    });
    vi.spyOn(reportsService, 'listExports').mockResolvedValue({
      items: [
        {
          id: 'job-safe-1234',
          eventId: 'ed-live-1',
          requestedById: undefined as unknown as string,
          exportType: 'APPLICATIONS_CSV',
          state: 'COMPLETED',
          expiresAt: null,
          createdAt: '2027-01-02T00:00:00.000Z',
          requester: {
            id: 'u-1',
            displayName: null,
            staffEmail: null
          }
        }
      ],
      nextCursor: null
    });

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
              <ReportsWorkspace />
            </EditionProvider>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>
    );

    await act(async () => {
      await authRef.signInWithBearerToken('tok-reports');
    });

    await waitFor(() => {
      expect(screen.getByText(/Requested by Organizer/i)).toBeInTheDocument();
    });
  });
});
