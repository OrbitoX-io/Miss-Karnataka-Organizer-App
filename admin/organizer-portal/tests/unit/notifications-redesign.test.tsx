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
import { notificationsService } from '../../src/services/notifications.service';
import { selectionService } from '../../src/services/selection.service';
import { systemHealthService } from '../../src/services/system-health.service';
import { NotificationsWorkspace } from '../../src/features/notifications/NotificationsWorkspace';
import type { AdminSessionData, MeProfile, PageantEdition } from '../../src/services/api/types';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/notifications',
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
      id: 'notif-user-1',
      displayName: 'Aarav Comms',
      email: 'aarav.comms@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'aarav.comms@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'NOTIFICATION_READ',
      'NOTIFICATION_DRAFT',
      'NOTIFICATION_APPROVE',
      'NOTIFICATION_SEND',
      'SELECTION_READ',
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

describe('NotificationsWorkspace lavender redesign', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
    window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, EDITION.id);
    vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession());
    vi.spyOn(authService, 'getMe').mockResolvedValue({ id: 'notif-user-1' } as MeProfile);
    vi.spyOn(editionsService, 'listEvents').mockResolvedValue([EDITION]);
    vi.spyOn(selectionService, 'listStages').mockResolvedValue([]);
    vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
      status: 'ok',
      service: 'mk-api',
      timestamp: '2027-01-15T10:00:00.000Z',
      checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
    });
  });

  it('renders metrics, live message preview, campaign draft creation, dual-approver controls, and queues tab', async () => {
    vi.spyOn(notificationsService, 'listCampaigns').mockResolvedValue({
      items: [
        {
          id: 'cmp-self',
          eventId: EDITION.id,
          title: 'Portfolio Re-upload Reminder',
          body: 'Update pending portfolio photos before Friday.',
          audienceSpecJson: { segment: 'ACTION_REQUIRED' },
          channels: ['FCM'],
          state: 'DRAFT',
          resolvedCount: null,
          draftedByUserId: 'notif-user-1',
          approvedByUserId: null,
          createdAt: '2027-01-12T08:00:00.000Z',
          updatedAt: '2027-01-12T08:30:00.000Z',
        },
        {
          id: 'cmp-peer',
          eventId: EDITION.id,
          title: 'Bengaluru Audition Schedule',
          body: 'Arrive at Palace Grounds by 8:30 AM IST.',
          audienceSpecJson: { segment: 'SUBMITTED_APPLICANTS' },
          channels: ['FCM', 'EMAIL'],
          state: 'DRAFT',
          resolvedCount: 184,
          draftedByUserId: 'other-admin',
          approvedByUserId: null,
          createdAt: '2027-01-12T09:00:00.000Z',
          updatedAt: '2027-01-12T09:30:00.000Z',
        },
      ],
      nextCursor: null,
    });

    const createSpy = vi.spyOn(notificationsService, 'createCampaign').mockResolvedValue({
      id: 'cmp-new',
      eventId: EDITION.id,
      title: 'Audition Reminder',
      body: 'Carry your original ID proof to registration.',
      audienceSpecJson: { segment: 'SUBMITTED_APPLICANTS' },
      channels: ['FCM'],
      state: 'DRAFT',
      resolvedCount: null,
      draftedByUserId: 'notif-user-1',
      approvedByUserId: null,
      createdAt: '2027-01-12T10:00:00.000Z',
      updatedAt: '2027-01-12T10:00:00.000Z',
    });

    vi.spyOn(notificationsService, 'getQueues').mockResolvedValue({
      redisAvailable: true,
      outboxPending: { notifications: 4, emailDelivery: 6 },
      scheduledCampaigns: [],
      notifications: {
        counts: { waiting: 3, active: 1, delayed: 2, completed: 45, failed: 0, paused: 0 },
        delayedJobs: [],
        failedJobs: [],
      },
      emailDelivery: {
        counts: { waiting: 2, active: 0, delayed: 1, completed: 38, failed: 0, paused: 0 },
        delayedJobs: [],
        failedJobs: [],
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
              <NotificationsWorkspace />
            </EditionProvider>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    await act(async () => {
      await authRef.signInWithBearerToken('tok-notifications');
    });

    await waitFor(
      () => {
        expect(
          screen.getByRole('heading', { level: 1, name: /Notification Campaigns/i }),
        ).toBeInTheDocument();
        expect(screen.getByText('Live message preview')).toBeInTheDocument();
        expect(screen.getByText('Portfolio Re-upload Reminder')).toBeInTheDocument();
        expect(screen.getByText('Bengaluru Audition Schedule')).toBeInTheDocument();
      },
      { timeout: 4000 },
    );

    // Self-drafted campaign blocks self-approval; peer-drafted allows approval
    expect(screen.getByRole('button', { name: /Needs Distinct Approver/i })).toBeDisabled();
    expect(screen.getByRole('button', { name: /^Approve$/i })).toBeEnabled();

    // Embedded Delivery health monitor loads immediately on Campaigns view
    await waitFor(() => {
      expect(screen.getByText('Delivery health')).toBeInTheDocument();
      expect(screen.getByText('Redis connected')).toBeInTheDocument();
    });

    // Search filter narrows loaded campaign history
    const historySearch = screen.getByLabelText(/Search campaign history/i);
    fireEvent.change(historySearch, { target: { value: 'Audition' } });
    expect(screen.getByText('Bengaluru Audition Schedule')).toBeInTheDocument();
    expect(screen.queryByText('Portfolio Re-upload Reminder')).not.toBeInTheDocument();
    fireEvent.change(historySearch, { target: { value: '' } });

    // Switch to Email template tab + test starter preset + switch preview tabs
    fireEvent.click(screen.getByRole('button', { name: /Email template/i }));
    fireEvent.click(screen.getByRole('button', { name: /^Announcement$/i }));
    expect(screen.getByText(/Official Update/i)).toBeInTheDocument();
    expect(screen.getByText(/Open Applicant Portal/i)).toBeInTheDocument();

    // Switch preview back to Push and toggle Email off (leaving FCM only) + submit draft
    fireEvent.click(screen.getByRole('button', { name: /Push preview/i }));
    fireEvent.click(screen.getByRole('button', { name: /^Email$/i }));
    fireEvent.change(screen.getByLabelText(/Notification title/i), {
      target: { value: 'Audition Reminder' },
    });
    fireEvent.change(screen.getByLabelText(/Message body/i), {
      target: { value: 'Carry your original ID proof to registration.' },
    });
    expect(screen.getByText('Audition Reminder')).toBeInTheDocument();
    expect(screen.getByText('Carry your original ID proof to registration.')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: /Create Campaign Draft/i }));
    await waitFor(() => {
      expect(createSpy).toHaveBeenCalledWith(
        EDITION.id,
        expect.objectContaining({
          title: 'Audition Reminder',
          body: 'Carry your original ID proof to registration.',
          channels: ['FCM'],
        }),
      );
    });

    // Open queues via embedded Delivery health CTA or top tab
    fireEvent.click(screen.getByRole('button', { name: /Open queues & schedule/i }));
    await waitFor(() => {
      expect(screen.getByText('Push Notification Queue (notifications)')).toBeInTheDocument();
      expect(screen.getByText('Scheduled & In-Flight Campaigns')).toBeInTheDocument();
    });
  }, 15000);
});
