import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { PortfolioSlotCard } from '../../src/components/reviews/PortfolioSlotCard';
import { IdentityDecisionPanel } from '../../src/components/reviews/IdentityDecisionPanel';
import { ToastProvider } from '../../src/providers/toast-provider';
import type { AdminApplicationDetail, ApplicationAssetSummary } from '../../src/services/api/types';

vi.mock('../../src/providers/auth-provider', async (importOriginal) => {
  const actual = await importOriginal<typeof import('../../src/providers/auth-provider')>();
  return {
    ...actual,
    useOptionalAuth: () => null,
    useAuth: () => ({
      hasCapability: () => true,
    }),
  };
});

describe('Admin Portal Automated Validation Failure UI', () => {
  it('displays automated validation failure code, message, and Versions button on PortfolioSlotCard', () => {
    const onViewVersions = vi.fn();
    const rejectedAsset: ApplicationAssetSummary = {
      id: 'asset-rejected-1',
      slot: 'CLOSE_UP',
      state: 'REJECTED',
      reviewState: 'NOT_UPLOADED',
      reviewFeedback: null,
      validationState: 'FAILED',
      validationFailureCode: 'FILE_FORMAT_UNSUPPORTED',
      validationFailureMessage:
        'HEIC/HEIF photos are not supported. Please convert or upload a JPEG or PNG image.',
      failureSource: 'AUTOMATED_VALIDATION',
      updatedAt: '2026-12-15T07:30:00.000Z',
    };

    render(
      <PortfolioSlotCard
        slot="CLOSE_UP"
        asset={rejectedAsset}
        contestantName="Ananya Rao"
        onApprove={vi.fn()}
        onRequestReupload={vi.fn()}
        onReject={vi.fn()}
        onViewVersions={onViewVersions}
      />,
    );

    expect(
      screen.getByText(/Automated security validation failed \(FILE_FORMAT_UNSUPPORTED\)/i),
    ).toBeInTheDocument();
    expect(screen.getByText(/HEIC\/HEIF photos are not supported/i)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: /Versions/i }));
    expect(onViewVersions).toHaveBeenCalledWith(rejectedAsset);
  });

  it('displays automated KYC validation rejection reason on IdentityDecisionPanel', async () => {
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const rejectedIdAsset: ApplicationAssetSummary = {
      id: 'asset-id-rejected',
      slot: 'IDENTITY_DOCUMENT',
      state: 'REJECTED',
      reviewState: 'NOT_UPLOADED',
      reviewFeedback: null,
      validationState: 'FAILED',
      validationFailureCode: 'SECURITY_SCAN_TIMEOUT',
      validationFailureMessage:
        'Security scan timed out while inspecting this file. Please try uploading again.',
      failureSource: 'AUTOMATED_VALIDATION',
      updatedAt: '2026-12-15T07:35:00.000Z',
    };

    const appDetail = {
      id: 'app-1',
      eventId: 'ev-1',
      ownerUserId: 'user-1',
      contestantCode: 'MK27-001',
      fullName: 'Ananya Rao',
      preferredDisplayName: null,
      dateOfBirth: '2003-01-01',
      heightCm: 170,
      instagramHandle: null,
      applicationState: 'DRAFT',
      eligibilityState: 'PASSED',
      identityVerificationState: 'NOT_STARTED',
      reviewState: 'NOT_STARTED',
      currentSelectionStageId: null,
      currentSelectionResult: null,
      finalOutcome: 'NONE',
      outsideKarnatakaNote: null,
      legalHold: false,
      legalHoldReason: null,
      submittedAt: null,
      createdAt: '2026-12-15T07:00:00.000Z',
      updatedAt: '2026-12-15T07:35:00.000Z',
      birthDistrict: null,
      nativeDistrict: null,
      currentDistrict: null,
      assets: [rejectedIdAsset],
      reviews: [],
      reviewAssignments: [],
      privateDetails: {
        idDocumentType: 'AADHAAR',
        maskedIdNumber: 'XXXX-XXXX-4321',
      },
    } as unknown as AdminApplicationDetail;

    render(
      <QueryClientProvider client={qc}>
        <ToastProvider>
          <IdentityDecisionPanel
            editionId="ev-1"
            app={appDetail}
            identityAsset={rejectedIdAsset}
          />
        </ToastProvider>
      </QueryClientProvider>,
    );

    expect(
      await screen.findByText(/KYC upload rejected by automated validation \(SECURITY_SCAN_TIMEOUT\)/i),
    ).toBeInTheDocument();
    expect(screen.getByText(/Security scan timed out while inspecting this file/i)).toBeInTheDocument();
  });
});
