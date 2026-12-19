import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AuthProvider, useAuth } from '../../src/providers/auth-provider';
import { EditionProvider } from '../../src/providers/edition-provider';
import { ToastProvider } from '../../src/providers/toast-provider';
import { SELECTED_EDITION_STORAGE_KEY } from '../../src/lib/format';
import { applicationsService } from '../../src/services/applications.service';
import { authService } from '../../src/services/auth.service';
import { editionsService } from '../../src/services/editions.service';
import { notificationsService } from '../../src/services/notifications.service';
import { portfolioService } from '../../src/services/portfolio.service';
import { systemHealthService } from '../../src/services/system-health.service';
import { PortfolioReviewWorkspace } from '../../src/features/portfolio/PortfolioReviewWorkspace';
import type {
  AdminApplicationDetail,
  AdminSessionData,
  MeProfile,
  PageantEdition,
} from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/portfolio-review',
  useSearchParams: () => new URLSearchParams(),
}));

const EDITION: PageantEdition = {
  id: 'ed-2027',
  title: 'Miss Karnataka 2027',
  editionLabel: '2027 Edition',
  publicSlug: 'miss-karnataka-2027',
  state: 'REGISTRATION_OPEN',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: '2026-12-01T04:30:00.000Z',
  registrationClosesAt: '2027-01-31T18:29:00.000Z',
  activeEligibilityVersionId: 'elig-1',
  activeFeeVersionId: 'fee-1',
  createdAt: '2026-11-01T00:00:00.000Z',
  updatedAt: '2026-12-01T00:00:00.000Z',
};

function buildSession(): AdminSessionData {
  return {
    user: {
      id: 'rev-1',
      displayName: 'Meera Reviewer',
      email: 'meera@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'meera@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'APPLICATION_READ',
      'APPLICATION_DECIDE',
      'PORTFOLIO_REVIEW',
      'REVIEW_QUEUE_READ',
    ],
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

function buildDetail(id: string, fullName: string, code: string): AdminApplicationDetail {
  return {
    id,
    eventId: EDITION.id,
    ownerUserId: `owner-${id}`,
    contestantCode: code,
    fullName,
    preferredDisplayName: null,
    dateOfBirth: '2003-04-12',
    heightCm: 172,
    instagramHandle: '@ananya',
    applicationState: 'SUBMITTED',
    eligibilityState: 'PASSED',
    identityVerificationState: 'VERIFIED',
    reviewState: 'IN_REVIEW',
    currentSelectionStageId: null,
    currentSelectionResult: null,
    finalOutcome: 'NONE',
    outsideKarnatakaNote: null,
    legalHold: false,
    legalHoldReason: null,
    submittedAt: '2027-01-12T08:00:00.000Z',
    createdAt: '2027-01-10T08:00:00.000Z',
    updatedAt: '2027-01-12T09:00:00.000Z',
    birthDistrict: { id: 'd-blr', code: 'BLR', name: 'Bengaluru Urban' },
    nativeDistrict: { id: 'd-blr', code: 'BLR', name: 'Bengaluru Urban' },
    currentDistrict: { id: 'd-blr', code: 'BLR', name: 'Bengaluru Urban' },
    kycStatus: 'VERIFIED',
    kycLabel: 'Verified',
    assets: [
      {
        id: `${id}-close`,
        slot: 'CLOSE_UP',
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'PENDING_REVIEW',
        reviewFeedback: null,
        currentVersionId: 'v-1',
        currentVersionNumber: 2,
        updatedAt: '2027-01-12T09:00:00.000Z',
      },
      {
        id: `${id}-mid`,
        slot: 'MID_LENGTH',
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'APPROVED',
        reviewFeedback: null,
        currentVersionId: 'v-1',
        currentVersionNumber: 1,
        updatedAt: '2027-01-12T09:00:00.000Z',
      },
    ],
    reviews: [],
    reviewAssignments: [],
    readiness: {
      isReadyForApproval: false,
      blockers: ['1 or more portfolio photo slots still awaiting approval.'],
      checks: {
        notWithdrawn: true,
        eligibilityPassed: true,
        identityVerified: true,
        portfolioApprovedCount: 1,
        portfolioTotalCount: 4,
        submitted: true,
        profileComplete: true,
        declarationsAccepted: true,
      },
    },
  };
}

describe('PortfolioReviewWorkspace lavender studio redesign', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
    window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, EDITION.id);
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession());
    vi.spyOn(authService, 'getMe').mockResolvedValue({ id: 'rev-1' } as MeProfile);
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([EDITION]);
    vi.spyOn(applicationsService, 'getDashboard').mockResolvedValue({
      eventId: EDITION.id,
      totalApplications: 2,
      submittedCount: 2,
      verifiedCount: 0,
      shortlistedCount: 0,
      pendingReviewCount: 2,
      pendingIdCount: 0,
      actionRequiredCount: 1,
      pendingSelectionCount: 0,
      paymentExceptions: 0,
      pendingRefundCount: 0,
      kycCounts: {
        notStarted: 0,
        incomplete: 0,
        pendingReview: 0,
        underReview: 0,
        actionRequired: 0,
        verified: 2,
        rejected: 0,
      },
    });
    vi.spyOn(notificationsService, 'listCampaigns').mockResolvedValue({
      items: [],
      nextCursor: null,
    });
    vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
      status: 'ok',
      service: 'mk-api',
      timestamp: '2027-01-15T10:00:00.000Z',
      checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
    });
    vi.spyOn(portfolioService, 'issuePreviewTicket').mockResolvedValue({
      ticket: 'signed-ticket',
      expiresInSeconds: 60,
    });
    vi.spyOn(portfolioService, 'fetchProtectedAssetBlob').mockResolvedValue({
      blob: new Blob(['img'], { type: 'image/jpeg' }),
      contentType: 'image/jpeg',
    });
    URL.createObjectURL = vi.fn(() => 'blob:mock-preview');
    URL.revokeObjectURL = vi.fn();
  });

  it('renders 3-zone lavender studio, live queue filtering, inspector readiness, and slot decisions', async () => {
    vi.spyOn(portfolioService, 'getReviewQueue').mockResolvedValue([
      {
        id: 'assign-a',
        eventId: EDITION.id,
        applicationId: 'app-1',
        assigneeUserId: 'rev-1',
        assignmentType: 'PORTFOLIO_REVIEW',
        assignedById: 'rev-1',
        assignedAt: '2027-01-12T08:00:00.000Z',
        active: true,
        application: {
          id: 'app-1',
          contestantCode: 'MK-2027-0417',
          fullName: 'Ananya Menon',
          reviewState: 'IN_REVIEW',
          identityVerificationState: 'VERIFIED',
          submittedAt: '2027-01-12T08:00:00.000Z',
        },
      },
      {
        id: 'assign-b',
        eventId: EDITION.id,
        applicationId: 'app-2',
        assigneeUserId: 'rev-2',
        assignmentType: 'PORTFOLIO_REVIEW',
        assignedById: 'rev-1',
        assignedAt: '2027-01-12T08:30:00.000Z',
        active: true,
        application: {
          id: 'app-2',
          contestantCode: 'MK-2027-0422',
          fullName: 'Kavya Shetty',
          reviewState: 'ACTION_REQUIRED',
          identityVerificationState: 'VERIFIED',
          submittedAt: '2027-01-12T08:30:00.000Z',
        },
      },
    ]);
    vi.spyOn(applicationsService, 'listApplications').mockResolvedValue({
      items: [],
      nextCursor: null,
    });
    const detailSpy = vi
      .spyOn(applicationsService, 'getApplicationDetail')
      .mockImplementation(async (_ed, appId) =>
        appId === 'app-2'
          ? buildDetail('app-2', 'Kavya Shetty', 'MK-2027-0422')
          : buildDetail('app-1', 'Ananya Menon', 'MK-2027-0417'),
      );
    const decideSpy = vi.spyOn(portfolioService, 'decidePortfolioAsset').mockResolvedValue({
      id: 'app-1-close',
      slot: 'CLOSE_UP',
      state: 'AVAILABLE_FOR_REVIEW',
      reviewState: 'APPROVED',
      reviewFeedback: null,
      updatedAt: '2027-01-12T10:00:00.000Z',
    });

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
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
              <PortfolioReviewWorkspace />
            </EditionProvider>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    await act(async () => {
      await authRef.signInWithBearerToken('tok-portfolio');
    });

    await waitFor(
      () => {
        expect(
          screen.getByRole('heading', { name: /Portfolio Review Workspace/i }),
        ).toBeInTheDocument();
        expect(screen.getByText('Review overview')).toBeInTheDocument();
        expect(screen.getByText('Portfolio checklist')).toBeInTheDocument();
        expect(screen.getByText('Required portfolio photos')).toBeInTheDocument();
      },
      { timeout: 4000 },
    );

    expect(screen.getAllByText('Ananya Menon').length).toBeGreaterThanOrEqual(2);
    expect(screen.getByRole('link', { name: /Open full contestant profile/i })).toHaveAttribute(
      'href',
      '/contestants/app-1',
    );
    expect(screen.getByRole('button', { name: /Verify Application/i })).toBeDisabled();

    // Approve close-up photograph calls real portfolio decision endpoint
    fireEvent.click(screen.getByRole('button', { name: /^Approve$/i }));
    await waitFor(() => {
      expect(decideSpy).toHaveBeenCalledWith(
        EDITION.id,
        'app-1-close',
        expect.objectContaining({ outcome: 'APPROVED' }),
      );
    });

    // Advance to next applicant
    fireEvent.click(screen.getByRole('button', { name: /Next Applicant/i }));
    await waitFor(() => {
      expect(detailSpy).toHaveBeenCalledWith(EDITION.id, 'app-2');
      expect(screen.getAllByText('Kavya Shetty').length).toBeGreaterThanOrEqual(2);
    });
  }, 15000);
});
