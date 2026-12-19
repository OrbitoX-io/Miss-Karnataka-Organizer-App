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
import { selectionService } from '../../src/services/selection.service';
import { systemHealthService } from '../../src/services/system-health.service';
import { SelectionWorkspace } from '../../src/features/selection/SelectionWorkspace';
import type {
  AdminDashboardData,
  AdminSessionData,
  MeProfile,
  PageantEdition,
} from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/selection',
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
      id: 'sel-admin-1',
      displayName: 'Deepa Selection',
      email: 'deepa.sel@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'deepa.sel@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'EVENT_CONFIGURE',
      'APPLICATION_READ',
      'SELECTION_READ',
      'SELECTION_MANAGE',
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

describe('SelectionWorkspace lavender redesign', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
    window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, EDITION.id);
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession());
    vi.spyOn(authService, 'getMe').mockResolvedValue({ id: 'sel-admin-1' } as MeProfile);
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([EDITION]);
    vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
      status: 'ok',
      service: 'mk-api',
      timestamp: '2027-01-15T10:00:00.000Z',
      checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
    });
    vi.spyOn(applicationsService, 'getDashboard').mockResolvedValue({
      totalApplications: 25,
      submittedCount: 18,
      pendingReviewCount: 4,
      pendingIdCount: 2,
    } as AdminDashboardData);
  });

  it('renders summary stats, lavender stage cards, submitted progression list, custom result dropdown, and decision modal', async () => {
    vi.spyOn(selectionService, 'listStages').mockResolvedValue([
      {
        id: 'st-1',
        eventId: EDITION.id,
        code: 'AUDITION_ROUND',
        name: 'Audition Round',
        displayOrder: 1,
        isFinalStage: false,
        createdAt: '2027-01-01T00:00:00.000Z',
      },
      {
        id: 'st-2',
        eventId: EDITION.id,
        code: 'GRAND_FINALE',
        name: 'Grand Finale',
        displayOrder: 2,
        isFinalStage: true,
        createdAt: '2027-01-02T00:00:00.000Z',
      },
    ]);

    vi.spyOn(applicationsService, 'listApplications').mockResolvedValue({
      items: [
        {
          id: 'app-sel-1',
          contestantCode: 'MK-2027-0108',
          fullName: 'Ananya Rao',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          reviewState: 'VERIFIED',
          identityVerificationState: 'VERIFIED',
          latestPaymentState: 'CAPTURED',
          currentSelectionStageId: 'st-1',
          currentSelectionResult: 'ADVANCED',
          finalOutcome: 'NONE',
          createdAt: '2027-01-10T10:00:00.000Z',
          submittedAt: '2027-01-12T10:00:00.000Z',
        },
        {
          id: 'app-sel-2',
          contestantCode: 'MK-2027-0112',
          fullName: 'Kavya Shetty',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          reviewState: 'VERIFIED',
          identityVerificationState: 'VERIFIED',
          latestPaymentState: 'CAPTURED',
          currentSelectionStageId: null,
          currentSelectionResult: null,
          finalOutcome: 'NONE',
          createdAt: '2027-01-11T10:00:00.000Z',
          submittedAt: '2027-01-12T11:00:00.000Z',
        },
      ],
      nextCursor: null,
    });

    const setResultSpy = vi.spyOn(selectionService, 'setStageResult').mockResolvedValue({
      decision: {
        id: 'dec-1',
        stageId: 'st-1',
        result: 'INVITED',
        createdAt: '2027-01-16T09:00:00.000Z',
      },
      application: {
        id: 'app-sel-2',
        currentSelectionStageId: 'st-1',
        currentSelectionResult: 'INVITED',
        finalOutcome: 'NONE',
      },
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
              <SelectionWorkspace />
            </EditionProvider>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    await act(async () => {
      await authRef.signInWithBearerToken('tok-selection');
    });

    await waitFor(() => {
      expect(
        screen.getByRole('heading', { level: 1, name: /Selection & Shortlisting/i }),
      ).toBeInTheDocument();
      expect(screen.getByText('Configured selection stages')).toBeInTheDocument();
      expect(screen.getByText('Audition Round')).toBeInTheDocument();
      expect(screen.getByText('Grand Finale')).toBeInTheDocument();
      expect(screen.getByText('Ananya Rao')).toBeInTheDocument();
      expect(screen.getByText('Kavya Shetty')).toBeInTheDocument();
    });

    // Filter using custom glass Result dropdown
    fireEvent.click(screen.getByRole('button', { name: 'Filter contestants by selection result' }));
    fireEvent.click(screen.getByRole('option', { name: 'Not yet evaluated' }));
    await waitFor(() => {
      expect(screen.queryByText('Ananya Rao')).not.toBeInTheDocument();
      expect(screen.getByText('Kavya Shetty')).toBeInTheDocument();
    });

    // Open Record Result modal for Kavya Shetty and submit decision
    fireEvent.click(screen.getByRole('button', { name: /Record Result/i }));
    await waitFor(() => {
      expect(
        screen.getByRole('heading', { name: /Record Selection Decision/i }),
      ).toBeInTheDocument();
    });
    fireEvent.click(screen.getByRole('button', { name: 'JURY_SHORTLIST' }));
    fireEvent.click(screen.getByRole('button', { name: /Record Decision/i }));

    await waitFor(() => {
      expect(setResultSpy).toHaveBeenCalledWith(
        EDITION.id,
        'app-sel-2',
        expect.objectContaining({
          stageId: 'st-1',
          result: 'INVITED',
          finalOutcome: 'NONE',
          reasonCode: 'JURY_SHORTLIST',
        }),
      );
    });
  }, 15000);
});
