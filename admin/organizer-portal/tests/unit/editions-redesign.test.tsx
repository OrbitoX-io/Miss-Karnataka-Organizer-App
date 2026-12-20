import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AuthProvider, useAuth } from '../../src/providers/auth-provider';
import { EditionProvider } from '../../src/providers/edition-provider';
import { ToastProvider } from '../../src/providers/toast-provider';
import { SELECTED_EDITION_STORAGE_KEY } from '../../src/lib/format';
import { authService } from '../../src/services/auth.service';
import { editionsService } from '../../src/services/editions.service';
import { eventsService } from '../../src/services/events.service';
import { selectionService } from '../../src/services/selection.service';
import { systemHealthService } from '../../src/services/system-health.service';
import { EditionsDirectory } from '../../src/features/editions/EditionsDirectory';
import type { AdminSessionData, MeProfile, PageantEdition } from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/editions',
  useSearchParams: () => new URLSearchParams(),
}));

const ED_LIVE: PageantEdition = {
  id: 'ed-live',
  title: 'Miss Karnataka 2027',
  editionLabel: '2027 Edition',
  publicSlug: 'miss-karnataka-2027',
  state: 'REGISTRATION_OPEN',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: '2026-12-01T04:30:00.000Z',
  registrationClosesAt: '2027-01-31T18:29:00.000Z',
  activeEligibilityVersionId: 'elig-1',
  activeFeeVersionId: 'fee-1',
  publishedScheduleCount: 1,
  selectionStageCount: 3,
  createdAt: '2026-11-01T00:00:00.000Z',
  updatedAt: '2026-12-01T00:00:00.000Z',
};

const ED_DRAFT: PageantEdition = {
  id: 'ed-draft',
  title: 'Miss Karnataka 2028',
  editionLabel: '2028 Edition',
  publicSlug: 'miss-karnataka-2028',
  state: 'DRAFT',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: null,
  registrationClosesAt: null,
  activeEligibilityVersionId: null,
  activeFeeVersionId: null,
  publishedScheduleCount: 0,
  selectionStageCount: 0,
  createdAt: '2026-12-10T00:00:00.000Z',
  updatedAt: '2026-12-10T00:00:00.000Z',
};

function buildSession(): AdminSessionData {
  return {
    user: {
      id: 'u-1',
      displayName: 'Kavya Director',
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
    platformCapabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'EVENT_CREATE',
      'EVENT_CONFIGURE',
      'SELECTION_READ',
      'SCHEDULE_MANAGE',
    ],
    eventCapabilities: {},
    assignedRoles: [
      {
        assignmentId: 'a-1',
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
    id: 'u-1',
    externalAuthProvider: 'FIREBASE',
    displayName: 'Kavya Director',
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

describe('EditionsDirectory lavender redesign & shared components', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
  });

  it('renders real edition stats, filters, search, shared setup progress & calendar, and create modal', async () => {
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession());
    vi.spyOn(authService, 'getMe').mockResolvedValue(buildMe());
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([ED_LIVE, ED_DRAFT]);
    vi.spyOn(eventsService, 'listSchedules').mockResolvedValue({
      timezone: 'Asia/Kolkata',
      items: [
        {
          id: 'sched-1',
          eventId: ED_LIVE.id,
          title: 'Bengaluru Audition Day',
          description: null,
          scheduleType: 'AUDITION',
          startsAt: new Date(Date.now() + 3600_000).toISOString(),
          endsAt: new Date(Date.now() + 7200_000).toISOString(),
          venueDetails: 'Palace Grounds',
          published: true,
          createdAt: new Date().toISOString(),
        },
      ],
      nextCursor: null,
    });
    vi.spyOn(selectionService, 'listStages').mockResolvedValue([
      {
        id: 'st-1',
        eventId: ED_LIVE.id,
        code: 'AUDITIONS',
        name: 'Auditions',
        displayOrder: 0,
        isFinalStage: false,
        createdAt: new Date().toISOString(),
      },
    ]);
    vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
      status: 'ok',
      service: 'api',
      timestamp: new Date().toISOString(),
      checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
    });
    window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, ED_LIVE.id);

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
              <EditionsDirectory />
            </EditionProvider>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    await act(async () => {
      await authRef.signInWithBearerToken('tok-editions');
    });

    await waitFor(() => {
      expect(
        screen.getByRole('heading', { level: 1, name: 'Pageant Editions' }),
      ).toBeInTheDocument();
      expect(screen.getByText('Miss Karnataka 2027')).toBeInTheDocument();
      expect(screen.getByText('Miss Karnataka 2028')).toBeInTheDocument();
    });

    // Shared SetupProgressCard and PageantCalendarPanel rendered in right rail
    expect(screen.getByText('Setup progress')).toBeInTheDocument();
    expect(screen.getByText('Bengaluru Audition Day')).toBeInTheDocument();

    // Filter pills filter real edition cards
    fireEvent.click(screen.getByRole('button', { name: /Draft/i }));
    expect(screen.queryByText('Miss Karnataka 2027')).not.toBeInTheDocument();
    expect(screen.getByText('Miss Karnataka 2028')).toBeInTheDocument();

    // Switch back to All editions & search
    fireEvent.click(screen.getByRole('button', { name: /All editions/i }));
    const searchInput = screen.getByLabelText('Search editions');
    fireEvent.change(searchInput, { target: { value: '2027' } });
    expect(screen.getByText('Miss Karnataka 2027')).toBeInTheDocument();
    expect(screen.queryByText('Miss Karnataka 2028')).not.toBeInTheDocument();

    // Clear search and test Duplicate template modal prefill (2028 is newest first)
    fireEvent.change(searchInput, { target: { value: '' } });
    const dupButtons = screen.getAllByRole('button', { name: /Duplicate template/i });
    fireEvent.click(dupButtons[0]);
    expect(await screen.findByText('Create Pageant Edition')).toBeInTheDocument();
    expect(screen.getByRole('textbox', { name: /^Title/ })).toHaveValue(
      'Miss Karnataka 2028 (Next)',
    );
  }, 15000);
});
