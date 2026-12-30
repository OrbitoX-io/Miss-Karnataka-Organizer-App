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
import { identityService } from '../../src/services/identity.service';
import { portfolioService } from '../../src/services/portfolio.service';
import { selectionService } from '../../src/services/selection.service';
import { staffService } from '../../src/services/staff.service';
import { ApplicationsWorkspace } from '../../src/features/applications/ApplicationsWorkspace';
import { ContestantDetailWorkspace } from '../../src/features/contestants/ContestantDetailWorkspace';
import { IdentityDecisionPanel } from '../../src/components/reviews/IdentityDecisionPanel';
import { PortfolioSlotCard } from '../../src/components/reviews/PortfolioSlotCard';
import {
  buildUnifiedHistory,
  getContestantCodeSummary,
  humanizeEnum,
} from '../../src/features/contestants/contestant-labels';
import type {
  AdminApplicationDetail,
  AdminSessionData,
  ApplicationAssetSummary,
  DistrictRecord,
  MeProfile,
  PageantEdition,
} from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/contestants',
  useSearchParams: () => new URLSearchParams(),
}));

const EDITION: PageantEdition = {
  id: 'ed-live-1',
  title: 'Miss Karnataka 2027',
  editionLabel: '2027 Edition',
  publicSlug: 'miss-karnataka-2027',
  state: 'REGISTRATION_OPEN',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: null,
  registrationClosesAt: null,
  activeEligibilityVersionId: 'elig-v1',
  activeFeeVersionId: 'fee-v1',
  createdAt: '2027-01-01T00:00:00.000Z',
  updatedAt: '2027-01-01T00:00:00.000Z',
};

const DISTRICTS: DistrictRecord[] = [
  { id: 'dist-blr', code: 'BLR', name: 'Bengaluru Urban', active: true },
  { id: 'dist-mys', code: 'MYS', name: 'Mysuru', active: true },
];

function buildSession(caps: Capability[]): AdminSessionData {
  return {
    user: {
      id: 'u-admin-1',
      displayName: 'Deepa Director',
      email: 'deepa@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'deepa@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: [],
    eventCapabilities: {
      [EDITION.id]: caps,
    },
    assignedRoles: [
      {
        scopeType: 'EVENT',
        eventId: EDITION.id,
        roleCode: 'EDITION_DIRECTOR',
        roleName: 'Edition Director',
      },
    ],
    restrictions: [],
  };
}

function buildMe(): MeProfile {
  return {
    id: 'u-admin-1',
    externalAuthProvider: 'FIREBASE',
    displayName: 'Deepa Director',
    phoneNumber: null,
    phoneVerified: false,
    email: 'deepa@misskarnataka.in',
    emailVerified: true,
    accountState: 'ACTIVE',
    createdAt: '2027-01-01T00:00:00.000Z',
    updatedAt: '2027-01-01T00:00:00.000Z',
    consents: [],
  };
}

function buildDetailFixture(
  overrides: Partial<AdminApplicationDetail> = {},
): AdminApplicationDetail {
  return {
    id: 'app-1111-2222-3333-444444444444',
    eventId: EDITION.id,
    contestantCode: 'MK-2027-042',
    applicationState: 'SUBMITTED',
    eligibilityState: 'PASSED',
    reviewState: 'IN_REVIEW',
    identityVerificationState: 'PENDING_REVIEW',
    paymentState: 'CAPTURED',
    finalOutcomeState: 'NONE',
    fullName: 'Kaveri Rao',
    preferredDisplayName: 'Kaveri R',
    dateOfBirth: '2003-05-10',
    heightCm: 170,
    instagramHandle: 'kaveri_mk',
    nationalityCategory: 'INDIAN_CITIZEN',
    maritalStatus: 'UNMARRIED',
    birthDistrict: DISTRICTS[1],
    nativeDistrict: DISTRICTS[1],
    currentDistrict: DISTRICTS[0],
    outsideKarnatakaNote: null,
    submittedAt: '2027-02-01T10:00:00.000Z',
    createdAt: '2027-01-15T10:00:00.000Z',
    updatedAt: '2027-02-02T10:00:00.000Z',
    ownerContact: {
      phoneNumber: '+919876543210',
      phoneVerified: true,
      email: 'kaveri@example.com',
      emailVerified: true,
      contacts: [],
    },
    privateDetails: {
      emergencyContactName: 'Lakshmi Rao',
      emergencyContactPhone: '+919800001122',
    },
    user: {
      id: 'u-contestant-1',
      displayName: 'Kaveri Rao',
      email: 'kaveri@example.com',
      phoneNumber: '+919876543210',
      phoneVerified: true,
    },
    currentStage: null,
    eligibilityVersion: {
      id: 'elig-v1',
      ageMinYears: 18,
      ageMaxYears: 27,
      ageCutoffDate: '2027-12-31',
      minHeightCm: 160,
      karnatakaRule: 'STRICT_OR_MANUAL_DOMICILE',
      rulesTextVersion: '2027.1',
    },
    assets: [
      {
        id: 'asset-cu',
        slot: 'CLOSE_UP',
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'APPROVED',
        reviewFeedback: null,
        currentVersionId: 'ver-cu-1',
        createdAt: '2027-01-16T08:00:00.000Z',
        updatedAt: '2027-01-16T08:05:00.000Z',
      },
      {
        id: 'asset-ml',
        slot: 'MID_LENGTH',
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'APPROVED',
        reviewFeedback: null,
        currentVersionId: 'ver-ml-1',
        createdAt: '2027-01-16T08:00:00.000Z',
        updatedAt: '2027-01-16T08:05:00.000Z',
      },
      {
        id: 'asset-id',
        slot: 'IDENTITY_DOCUMENT',
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'PENDING_REVIEW',
        reviewFeedback: null,
        currentVersionId: 'ver-id-1',
        createdAt: '2027-01-16T08:00:00.000Z',
        updatedAt: '2027-01-16T08:05:00.000Z',
      },
    ],
    reviews: [
      {
        id: 'rev-1',
        scope: 'PORTFOLIO_SLOT',
        targetAssetId: 'asset-cu',
        outcome: 'APPROVED',
        reasonCode: null,
        notes: 'Sharp close-up portrait.',
        createdAt: '2027-02-02T09:00:00.000Z',
        reviewer: {
          id: 'u-admin-1',
          displayName: 'Deepa Director',
          email: 'deepa@misskarnataka.in',
        },
      },
    ],
    statusEvents: [
      {
        id: 'ev-1',
        dimension: 'APPLICATION',
        fromState: 'PAYMENT_REQUIRED',
        toState: 'SUBMITTED',
        publicMessage: 'Application submitted after fee confirmation.',
        createdAt: '2027-02-01T10:00:00.000Z',
        actor: { id: 'u-contestant-1', displayName: 'Kaveri Rao', email: 'kaveri@example.com' },
      },
    ],
    reviewAssignments: [],
    payments: [
      {
        id: 'pay-1',
        merchantOrderRef: 'ORD-101',
        amountPaise: 250000,
        currency: 'INR',
        state: 'CAPTURED',
        createdAt: '2027-02-01T09:50:00.000Z',
      },
    ],
    declarations: [
      { declarationCode: 'TRUE_INFO', accepted: true, acceptedAt: '2027-02-01T09:40:00.000Z' },
    ],
    readiness: {
      isReadyForApproval: false,
      blockers: [
        'Government photo ID must be verified before final approval.',
        'All 4 canonical portfolio photographs must be approved (2/4 approved).',
      ],
      checks: {
        notWithdrawn: true,
        eligibilityPassed: true,
        identityVerified: false,
        portfolioApprovedCount: 2,
        portfolioTotalCount: 4,
        submitted: true,
        profileComplete: true,
        declarationsAccepted: true,
      },
    },
    ...overrides,
  };
}

async function renderWithSession(caps: Capability[], node: React.ReactNode) {
  const qc = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession(caps));
  vi.spyOn(authService, 'getMe').mockResolvedValue(buildMe());
  vi.spyOn(editionsService, 'listEvents').mockResolvedValue([EDITION]);
  window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, EDITION.id);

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
          <EditionProvider>{node}</EditionProvider>
        </AuthProvider>
      </ToastProvider>
    </QueryClientProvider>,
  );

  await act(async () => {
    await authRef.signInWithBearerToken('test-token');
  });
}

describe('Contestants directory & profile redesign', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
  });

  it('humanizes backend enums, summarizes contestant codes safely, and merges history timeline', () => {
    expect(humanizeEnum('ELIGIBILITY_REVIEW_REQUIRED')).toBe('Eligibility Review');
    expect(humanizeEnum('REUPLOAD_REQUESTED')).toBe('KYC Action Required');
    expect(humanizeEnum('UNDER_REVIEW')).toBe('Under Review');

    expect(getContestantCodeSummary({ contestantCode: null, applicationState: 'DRAFT' })).toEqual({
      label: 'Draft (not submitted)',
      isCode: false,
    });
    expect(
      getContestantCodeSummary({ contestantCode: 'MK-2027-042', applicationState: 'SUBMITTED' }),
    ).toEqual({
      label: 'MK-2027-042',
      isCode: true,
    });

    const detail = buildDetailFixture();
    const timeline = buildUnifiedHistory(detail);
    expect(timeline.length).toBe(2);
    expect(timeline[0].id).toBe('rev-rev-1');
    expect(timeline[1].id).toBe('ev-ev-1');
  });

  it('ApplicationsWorkspace supports custom glass dropdown filters, More Filters drawer, and humanized labels', async () => {
    const listSpy = vi.spyOn(applicationsService, 'listApplications').mockResolvedValue({
      items: [
        {
          id: 'app-1',
          contestantCode: null,
          fullName: 'Ananya Shetty',
          applicationState: 'DRAFT',
          eligibilityState: 'PASSED',
          reviewState: 'NOT_STARTED',
          identityVerificationState: 'NOT_STARTED',
          latestPaymentState: 'NOT_STARTED',
          finalOutcomeState: 'NONE',
          currentDistrict: DISTRICTS[0],
          createdAt: '2027-01-10T10:00:00.000Z',
          submittedAt: null,
        },
        {
          id: 'app-2',
          contestantCode: 'MK-2027-042',
          fullName: 'Kaveri Rao',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          reviewState: 'IN_REVIEW',
          identityVerificationState: 'PENDING_REVIEW',
          latestPaymentState: 'CAPTURED',
          finalOutcomeState: 'NONE',
          currentDistrict: DISTRICTS[1],
          createdAt: '2027-01-11T10:00:00.000Z',
          submittedAt: '2027-01-12T10:00:00.000Z',
        },
      ],
      nextCursor: null,
    });
    vi.spyOn(editionsService, 'listDistricts').mockResolvedValue(DISTRICTS);
    vi.spyOn(selectionService, 'listStages').mockResolvedValue([]);

    await renderWithSession(['APPLICATION_READ'], <ApplicationsWorkspace />);

    await waitFor(() => {
      expect(screen.getByText('Ananya Shetty')).toBeInTheDocument();
      expect(screen.getByText('Kaveri Rao')).toBeInTheDocument();
    });

    // Quick filters section has been removed cleanly
    expect(
      screen.queryByRole('group', { name: /Quick contestant triage filters/i }),
    ).not.toBeInTheDocument();

    // District & humanized draft text appear cleanly
    expect(screen.getByText('Draft (not submitted)')).toBeInTheDocument();
    expect(screen.getByText(/Mysuru/i)).toBeInTheDocument();
    expect(screen.getAllByRole('link', { name: /Open Profile/i }).length).toBe(2);

    // Custom KYC glass dropdown triggers filtered fetch
    fireEvent.click(screen.getByRole('button', { name: 'Filter by KYC verification state' }));
    fireEvent.click(screen.getByRole('option', { name: 'KYC Pending' }));
    await waitFor(() => {
      expect(listSpy).toHaveBeenLastCalledWith(
        EDITION.id,
        expect.objectContaining({
          identityVerificationState: 'PENDING_REVIEW',
        }),
      );
    });

    // Toggle More Filters drawer and verify count badge updates when custom District dropdown changes
    fireEvent.click(screen.getByRole('button', { name: /More Filters/i }));
    fireEvent.click(screen.getByLabelText('District'));
    fireEvent.click(screen.getByRole('option', { name: 'Mysuru' }));
    expect(screen.getByRole('button', { name: /More Filters \(1\)/i })).toBeInTheDocument();
  }, 15000);

  it('PortfolioSlotCard renders inline Approve / Re-upload / Reject / Versions controls cleanly', async () => {
    const asset: ApplicationAssetSummary = {
      id: 'asset-cu',
      slot: 'CLOSE_UP',
      state: 'AVAILABLE_FOR_REVIEW',
      reviewState: 'PENDING_REVIEW',
      reviewFeedback: null,
      currentVersionId: 'ver-cu-1',
      createdAt: '2027-01-16T08:00:00.000Z',
      updatedAt: '2027-01-16T08:05:00.000Z',
    };
    const onApprove = vi.fn();
    const onRequestReupload = vi.fn();
    const onReject = vi.fn();
    const onViewVersions = vi.fn();

    vi.spyOn(portfolioService, 'issuePreviewTicket').mockResolvedValue({
      ticket: 'signed-ticket',
      expiresInSeconds: 60,
    });
    vi.spyOn(portfolioService, 'fetchProtectedAssetBlob').mockResolvedValue(
      new Blob(['img'], { type: 'image/jpeg' }),
    );
    URL.createObjectURL = vi.fn(() => 'blob:mock-preview');
    URL.revokeObjectURL = vi.fn();

    await renderWithSession(
      ['PORTFOLIO_REVIEW'],
      <div className="grid grid-cols-2 gap-4">
        <PortfolioSlotCard
          slot="CLOSE_UP"
          asset={asset}
          contestantName="Kaveri Rao"
          onApprove={onApprove}
          onRequestReupload={onRequestReupload}
          onReject={onReject}
          onViewVersions={onViewVersions}
        />
        <PortfolioSlotCard
          slot="NO_MAKEUP"
          asset={undefined}
          contestantName="Kaveri Rao"
          onApprove={onApprove}
          onRequestReupload={onRequestReupload}
          onReject={onReject}
          onViewVersions={onViewVersions}
        />
      </div>,
    );

    expect(screen.getByText('No photograph uploaded yet')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: /^Approve$/i }));
    fireEvent.click(screen.getByRole('button', { name: /^Re-upload$/i }));
    fireEvent.click(screen.getByRole('button', { name: /^Reject$/i }));
    fireEvent.click(screen.getByRole('button', { name: /^Versions$/i }));

    expect(onApprove).toHaveBeenCalledWith(asset);
    expect(onRequestReupload).toHaveBeenCalledWith(asset);
    expect(onReject).toHaveBeenCalledWith(asset);
    expect(onViewVersions).toHaveBeenCalledWith(asset);
  });

  it('IdentityDecisionPanel supports View KYC Document, Start Review, Verify KYC, and reason-gated Reject / Correction', async () => {
    const detail = buildDetailFixture();
    const idAsset = detail.assets.find((a) => a.slot === 'IDENTITY_DOCUMENT');
    const startSpy = vi.spyOn(identityService, 'startIdentityReview').mockResolvedValue({
      id: detail.id,
      identityVerificationState: 'UNDER_REVIEW',
    });
    const verifySpy = vi.spyOn(identityService, 'verifyIdentity').mockResolvedValue({
      id: detail.id,
      identityVerificationState: 'VERIFIED',
      reviewState: detail.reviewState,
    });

    await renderWithSession(
      ['IDENTITY_DOCUMENT_READ', 'IDENTITY_VERIFY'],
      <IdentityDecisionPanel editionId={EDITION.id} app={detail} identityAsset={idAsset} />,
    );

    expect(screen.getByRole('button', { name: /View KYC Document/i })).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: /^Start Review$/i }));
    await waitFor(() => {
      expect(startSpy).toHaveBeenCalledWith(EDITION.id, detail.id, idAsset?.currentVersionId);
    });

    fireEvent.click(screen.getByRole('button', { name: /^Verify KYC$/i }));

    await waitFor(() => {
      expect(verifySpy).toHaveBeenCalledWith(
        EDITION.id,
        detail.id,
        expect.objectContaining({ outcome: 'VERIFIED' }),
      );
      expect(screen.getByRole('button', { name: /^Reject KYC$/i })).toBeEnabled();
    });

    // Reject opens required reason modal
    fireEvent.click(screen.getByRole('button', { name: /^Reject KYC$/i }));
    expect(screen.getByText(/Mark KYC Not Approved/i)).toBeInTheDocument();
  }, 15000);

  it('ContestantDetailWorkspace renders 5 tabs, server readiness blockers, and Edit Profile PATCH flow', async () => {
    const detail = buildDetailFixture();
    vi.spyOn(applicationsService, 'getApplicationDetail').mockResolvedValue(detail);
    vi.spyOn(editionsService, 'listDistricts').mockResolvedValue(DISTRICTS);
    vi.spyOn(selectionService, 'listStages').mockResolvedValue([
      {
        id: 'st-1',
        eventId: EDITION.id,
        name: 'State Auditions',
        code: 'AUDITIONS',
        displayOrder: 1,
        isFinalStage: false,
        createdAt: '2027-01-01T00:00:00.000Z',
      },
    ]);
    vi.spyOn(staffService, 'listStaff').mockResolvedValue([]);
    vi.spyOn(portfolioService, 'issuePreviewTicket').mockResolvedValue({
      ticket: 'signed-ticket',
      expiresInSeconds: 60,
    });
    vi.spyOn(portfolioService, 'fetchProtectedAssetBlob').mockResolvedValue(
      new Blob(['img'], { type: 'image/jpeg' }),
    );
    URL.createObjectURL = vi.fn(() => 'blob:mock-preview');
    URL.revokeObjectURL = vi.fn();

    const patchSpy = vi
      .spyOn(applicationsService, 'updateApplicationDetails')
      .mockResolvedValue({ ...detail, fullName: 'Kaveri S Rao' });
    const sendMsgSpy = vi
      .spyOn(applicationsService, 'sendNotification')
      .mockResolvedValue({
        applicationId: detail.id,
        channels: ['FCM', 'EMAIL'],
        pushQueued: true,
        emailQueued: true,
      });

    await renderWithSession(
      [
        'APPLICATION_READ',
        'APPLICATION_DECIDE',
        'APPLICATION_ASSIGN',
        'PORTFOLIO_REVIEW',
        'IDENTITY_DOCUMENT_READ',
        'IDENTITY_VERIFY',
        'SELECTION_MANAGE',
        'STAFF_READ',
        'NOTIFICATION_SEND',
      ],
      <ContestantDetailWorkspace applicationId={detail.id} />,
    );

    await waitFor(() => {
      expect(screen.getByRole('heading', { level: 1, name: 'Kaveri Rao' })).toBeInTheDocument();
    });

    // Readiness blockers appear clearly on Personal Overview
    expect(screen.getByText(/Verification Readiness/i)).toBeInTheDocument();
    expect(
      screen.getByText(/Government photo ID must be verified before final approval/i),
    ).toBeInTheDocument();

    // Contact details appear inside Applicant particulars & eligibility
    expect(screen.getByText(/Contact details/i)).toBeInTheDocument();
    expect(screen.getByText('+919876543210')).toBeInTheDocument();
    expect(screen.getByText('kaveri@example.com')).toBeInTheDocument();
    expect(screen.getByText('Lakshmi Rao')).toBeInTheDocument();
    expect(screen.getByText('+919800001122')).toBeInTheDocument();

    // Direct Push / Email modal sends message via POST /applications/:id/notifications
    fireEvent.click(screen.getByRole('button', { name: /Send Push \/ Email/i }));
    expect(screen.getByText(/Send Push Notification \/ Email/i)).toBeInTheDocument();
    fireEvent.change(screen.getByLabelText(/Subject \/ Notification Title/i), {
      target: { value: 'Audition Check-In' },
    });
    fireEvent.change(screen.getByLabelText(/^Message/i), {
      target: { value: 'Please report by 9:30 AM IST.' },
    });
    fireEvent.click(screen.getByRole('button', { name: /^Send Now$/i }));

    await waitFor(() => {
      expect(sendMsgSpy).toHaveBeenCalledWith(EDITION.id, detail.id, {
        channels: ['FCM', 'EMAIL'],
        title: 'Audition Check-In',
        message: 'Please report by 9:30 AM IST.',
      });
    });

    // Edit Profile modal prefills and calls PATCH endpoint
    fireEvent.click(screen.getByRole('button', { name: /Edit Profile/i }));
    const nameInput = screen.getByLabelText(/Full legal name/i);
    fireEvent.change(nameInput, { target: { value: 'Kaveri S Rao' } });
    fireEvent.click(screen.getByRole('button', { name: /Save Changes/i }));

    await waitFor(() => {
      expect(patchSpy).toHaveBeenCalledWith(
        EDITION.id,
        detail.id,
        expect.objectContaining({
          fullName: 'Kaveri S Rao',
          expectedUpdatedAt: detail.updatedAt,
        }),
      );
    });

    // Portfolio tab shows all 4 canonical slots including missing ones
    fireEvent.click(screen.getByRole('tab', { name: /Portfolio \(2\/4 Approved\)/i }));
    expect(screen.getByText('Close-Up Portrait')).toBeInTheDocument();
    expect(screen.getByText('Mid-Length Shot')).toBeInTheDocument();
    expect(screen.getByText('Full-Length Silhouette')).toBeInTheDocument();
    expect(screen.getByText('No Make-Up Natural')).toBeInTheDocument();

    // KYC & Assignments tab embeds single dedicated IdentityDecisionPanel and separates Profile vs App KYC
    fireEvent.click(screen.getByRole('tab', { name: /KYC & Assignments/i }));
    expect(screen.getByRole('button', { name: /View KYC Document/i })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /^Verify KYC$/i })).toBeInTheDocument();
    expect(screen.getByText(/Contestant Profile KYC \(Latest\)/i)).toBeInTheDocument();
    expect(screen.getByText(/Application KYC Evidence/i)).toBeInTheDocument();

    // Review & Decision History tab merges review & status timeline cleanly
    fireEvent.click(screen.getByRole('tab', { name: /Review & Decision History/i }));
    expect(screen.getByText(/Sharp close-up portrait\./i)).toBeInTheDocument();
    expect(screen.getByText(/Application submitted after fee confirmation\./i)).toBeInTheDocument();
  }, 15000);

  it('Hides Verify/Approve CTAs once portfolio slot, Government ID, and application are VERIFIED', async () => {
    const approvedAsset: ApplicationAssetSummary = {
      id: 'asset-cu-approved',
      slot: 'CLOSE_UP',
      state: 'AVAILABLE_FOR_REVIEW',
      reviewState: 'APPROVED',
      reviewFeedback: null,
      currentVersionId: 'ver-cu-2',
      currentVersionNumber: 2,
      createdAt: '2027-01-16T08:00:00.000Z',
      updatedAt: '2027-01-16T08:05:00.000Z',
    };

    const verifiedDetail = buildDetailFixture({
      identityVerificationState: 'VERIFIED',
      reviewState: 'VERIFIED',
      privateDetails: {
        idDocumentType: 'AADHAAR',
        maskedIdNumber: 'XXXX-XXXX-4321',
        idVerifiedAt: '2027-02-02T11:00:00.000Z',
        idVerificationNotes: 'Verified Aadhaar copy cleanly',
      },
      assets: [
        approvedAsset,
        {
          id: 'asset-id-ver',
          slot: 'IDENTITY_DOCUMENT',
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: 'APPROVED',
          reviewFeedback: null,
          currentVersionId: 'ver-id-2',
          currentVersionNumber: 2,
          hasBackSide: true,
          createdAt: '2027-01-16T08:00:00.000Z',
          updatedAt: '2027-01-16T08:05:00.000Z',
        },
      ],
      reviews: [
        {
          id: 'rev-all',
          scope: 'APPLICATION_OVERALL',
          targetAssetId: null,
          outcome: 'VERIFIED',
          reasonCode: 'ALL_CHECKS_PASSED',
          notes: 'Verified by director.',
          createdAt: '2027-02-02T11:10:00.000Z',
          reviewer: {
            id: 'u-admin-1',
            displayName: 'Deepa Director',
            email: 'deepa@misskarnataka.in',
          },
        },
      ],
      readiness: {
        isReadyForApproval: true,
        blockers: [],
        checks: {
          notWithdrawn: true,
          eligibilityPassed: true,
          identityVerified: true,
          portfolioApprovedCount: 4,
          portfolioTotalCount: 4,
          submitted: true,
          profileComplete: true,
          declarationsAccepted: true,
        },
      },
    });

    vi.spyOn(portfolioService, 'issuePreviewTicket').mockResolvedValue({
      ticket: 'signed-ticket',
      expiresInSeconds: 60,
    });
    vi.spyOn(portfolioService, 'fetchProtectedAssetBlob').mockResolvedValue(
      new Blob(['img'], { type: 'image/jpeg' }),
    );
    URL.createObjectURL = vi.fn(() => 'blob:mock-preview');
    URL.revokeObjectURL = vi.fn();

    await renderWithSession(
      ['PORTFOLIO_REVIEW', 'IDENTITY_DOCUMENT_READ', 'IDENTITY_VERIFY', 'APPLICATION_DECIDE'],
      <div className="space-y-6">
        <PortfolioSlotCard
          slot="CLOSE_UP"
          asset={approvedAsset}
          contestantName="Kaveri Rao"
          onApprove={vi.fn()}
          onRequestReupload={vi.fn()}
          onReject={vi.fn()}
          onViewVersions={vi.fn()}
        />
        <IdentityDecisionPanel
          editionId={EDITION.id}
          app={verifiedDetail}
          identityAsset={verifiedDetail.assets.find((a) => a.slot === 'IDENTITY_DOCUMENT')}
        />
      </div>,
    );

    expect(screen.getByText(/^Verified on current version$/i)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /^Approve$/i })).not.toBeInTheDocument();

    expect(screen.getByText(/KYC Verified on Current Version \(v2\)/i)).toBeInTheDocument();
    expect(screen.getAllByText(/XXXX-XXXX-4321/i).length).toBeGreaterThan(0);
    expect(screen.queryByRole('button', { name: /^Verify KYC$/i })).not.toBeInTheDocument();

    vi.spyOn(applicationsService, 'getApplicationDetail').mockResolvedValue(verifiedDetail);
    vi.spyOn(editionsService, 'listDistricts').mockResolvedValue(DISTRICTS);
    vi.spyOn(selectionService, 'listStages').mockResolvedValue([]);
    vi.spyOn(staffService, 'listStaff').mockResolvedValue([]);

    await renderWithSession(
      ['APPLICATION_READ', 'APPLICATION_DECIDE'],
      <ContestantDetailWorkspace applicationId={verifiedDetail.id} />,
    );

    await waitFor(() => {
      expect(screen.getByText(/Application Verified/i)).toBeInTheDocument();
    });
    expect(screen.queryByRole('button', { name: /^Verify Application$/i })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /Verify \/ Decide/i })).not.toBeInTheDocument();
  }, 15000);
});
