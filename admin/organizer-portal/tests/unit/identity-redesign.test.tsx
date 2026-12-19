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
import { identityService } from '../../src/services/identity.service';
import { portfolioService } from '../../src/services/portfolio.service';
import { systemHealthService } from '../../src/services/system-health.service';
import { IdentityVerificationWorkspace } from '../../src/features/identity/IdentityVerificationWorkspace';
import type {
  AdminApplicationDetail,
  AdminSessionData,
  MeProfile,
  PageantEdition,
} from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/identity-verification',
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
      id: 'id-rev-1',
      displayName: 'Kavya KYC',
      email: 'kavya.kyc@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'kavya.kyc@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'APPLICATION_READ',
      'IDENTITY_DOCUMENT_READ',
      'IDENTITY_VERIFY',
      'REVIEW_QUEUE_READ',
      'AUDIT_READ',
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

function buildDetail(): AdminApplicationDetail {
  return {
    id: 'app-kyc-1',
    eventId: EDITION.id,
    ownerUserId: 'owner-1',
    contestantCode: 'MK-2027-0148',
    fullName: 'Ananya Rao',
    preferredDisplayName: null,
    dateOfBirth: '2004-08-18',
    heightCm: 171,
    instagramHandle: null,
    applicationState: 'SUBMITTED',
    eligibilityState: 'PASSED',
    identityVerificationState: 'PENDING_REVIEW',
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
    nativeDistrict: { id: 'd-mys', code: 'MYS', name: 'Mysuru' },
    currentDistrict: { id: 'd-blr', code: 'BLR', name: 'Bengaluru Urban' },
    kycStatus: 'PENDING_REVIEW',
    kycLabel: 'KYC Pending',
    assets: [
      {
        id: 'asset-id-1',
        slot: 'IDENTITY_DOCUMENT',
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'PENDING_REVIEW',
        reviewFeedback: null,
        currentVersionId: 'ver-id-2',
        currentVersionNumber: 2,
        hasBackSide: true,
        updatedAt: '2027-01-12T09:00:00.000Z',
      },
    ],
    reviews: [
      {
        id: 'rev-kyc-1',
        applicationId: 'app-kyc-1',
        reviewerId: 'id-rev-1',
        scope: 'IDENTITY',
        targetAssetId: 'asset-id-1',
        outcome: 'REUPLOAD_REQUESTED',
        reasonCode: 'BLURRY',
        notes: 'Please capture full document edges.',
        createdAt: '2027-01-11T09:00:00.000Z',
      },
    ],
    reviewAssignments: [],
    privateDetails: {
      idDocumentType: 'AADHAAR',
      maskedIdNumber: 'XXXX XXXX 4821',
    },
  };
}

describe('IdentityVerificationWorkspace lavender studio redesign', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
    window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, EDITION.id);
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession());
    vi.spyOn(authService, 'getMe').mockResolvedValue({ id: 'id-rev-1' } as MeProfile);
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([EDITION]);
    vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
      status: 'ok',
      service: 'mk-api',
      timestamp: '2027-01-15T10:00:00.000Z',
      checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
    });
    vi.spyOn(portfolioService, 'fetchProtectedAssetBlob').mockResolvedValue({
      blob: new Blob(['id'], { type: 'image/jpeg' }),
      contentType: 'image/jpeg',
    });
    URL.createObjectURL = vi.fn(() => 'blob:mock-kyc');
    URL.revokeObjectURL = vi.fn();
  });

  it('renders vault banner, 3-step stepper, queue, encrypted access gate, and right applicant inspector', async () => {
    vi.spyOn(portfolioService, 'getReviewQueue').mockResolvedValue([
      {
        id: 'assign-id-1',
        eventId: EDITION.id,
        applicationId: 'app-kyc-1',
        assigneeUserId: 'id-rev-1',
        assignmentType: 'IDENTITY_VERIFICATION',
        assignedById: 'id-rev-1',
        assignedAt: '2027-01-12T08:00:00.000Z',
        active: true,
        application: {
          id: 'app-kyc-1',
          contestantCode: 'MK-2027-0148',
          fullName: 'Ananya Rao',
          reviewState: 'IN_REVIEW',
          identityVerificationState: 'PENDING_REVIEW',
          submittedAt: '2027-01-12T08:00:00.000Z',
        },
      },
    ]);
    vi.spyOn(applicationsService, 'listApplications').mockResolvedValue({
      items: [],
      nextCursor: null,
    });
    vi.spyOn(applicationsService, 'getApplicationDetail').mockResolvedValue(buildDetail());
    const ticketSpy = vi
      .spyOn(identityService, 'issueIdentityDocumentAccessTicket')
      .mockResolvedValue({
        assetId: 'asset-id-1',
        ticket: 'kyc-ticket-1',
        expiresInSeconds: 60,
      });
    const verifySpy = vi.spyOn(identityService, 'verifyIdentity').mockResolvedValue({
      id: 'app-kyc-1',
      identityVerificationState: 'VERIFIED',
      reviewState: 'IN_REVIEW',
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
              <IdentityVerificationWorkspace />
            </EditionProvider>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    await act(async () => {
      await authRef.signInWithBearerToken('tok-kyc');
    });

    await waitFor(
      () => {
        expect(
          screen.getByRole('heading', { level: 1, name: /KYC Verification/i }),
        ).toBeInTheDocument();
        expect(screen.getByText('Restricted identity vault')).toBeInTheDocument();
        expect(screen.getByText('Authorize access')).toBeInTheDocument();
        expect(screen.getByText('Identity queue')).toBeInTheDocument();
        expect(screen.getByText('Applicant record')).toBeInTheDocument();
        expect(screen.getByText('Verification history')).toBeInTheDocument();
      },
      { timeout: 4000 },
    );

    // Unlock encrypted KYC document via audit purpose ticket
    fireEvent.click(screen.getByRole('button', { name: /^View KYC Document$/i }));
    await waitFor(() => {
      expect(ticketSpy).toHaveBeenCalledWith(
        EDITION.id,
        'app-kyc-1',
        'Official KYC verification check',
      );
      expect(screen.getByRole('button', { name: 'Front Side' })).toBeInTheDocument();
      expect(screen.getByRole('button', { name: 'Back Side' })).toBeInTheDocument();
    });

    // Verify KYC
    fireEvent.click(screen.getByRole('button', { name: /^Verify KYC$/i }));
    await waitFor(() => {
      expect(verifySpy).toHaveBeenCalledWith(
        EDITION.id,
        'app-kyc-1',
        expect.objectContaining({
          outcome: 'VERIFIED',
          expectedVersionId: 'ver-id-2',
        }),
      );
    });
  }, 15000);
});
