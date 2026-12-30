import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { Capability } from '@mk/shared-types';
import { HelpCentreWorkspace } from '../../src/features/help-centre/HelpCentreWorkspace';
import { HelpCentreSubmitModal } from '../../src/features/contestants/ContestantHelpCentreModals';
import { helpCentreService } from '../../src/services/help-centre.service';
import { editionsService } from '../../src/services/editions.service';
import { ToastProvider } from '../../src/providers/toast-provider';

const pushSpy = vi.fn();

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: pushSpy, replace: vi.fn() }),
  usePathname: () => '/help-centre',
}));

vi.mock('../../src/providers/auth-provider', () => ({
  useAuth: () => ({
    status: 'authenticated',
    user: { id: 'admin-1', displayName: 'Priya Admin', email: 'admin@mk.in', accountState: 'ACTIVE' },
    roleLabel: 'Super Admin',
    grantedCapabilities: new Set<Capability>([
      'DASHBOARD_READ',
      'APPLICATION_READ',
      'APPLICATION_DECIDE',
      'IDENTITY_VERIFY',
      'NOTIFICATION_READ',
    ]),
    hasCapability: () => true,
    signOut: vi.fn(),
  }),
}));

vi.mock('../../src/providers/edition-provider', () => ({
  useEdition: () => ({
    selectedEditionId: 'ev-2027',
    selectedEdition: {
      id: 'ev-2027',
      title: 'Miss Karnataka 2027',
      editionLabel: '2027 Edition',
      state: 'REGISTRATION_OPEN',
      timezone: 'Asia/Kolkata',
    },
    editions: [],
    setSelectedEditionId: vi.fn(),
    isLoading: false,
  }),
}));

vi.mock('../../src/services/system-health.service', () => ({
  systemHealthService: {
    getReadiness: vi.fn().mockResolvedValue({
      status: 'ok',
      checks: { worker: 'ok' },
    }),
  },
}));

vi.mock('../../src/services/applications.service', () => ({
  applicationsService: {
    getDashboard: vi.fn().mockResolvedValue({ totalApplications: 1 }),
  },
}));

vi.mock('../../src/services/notifications.service', () => ({
  notificationsService: {
    listCampaigns: vi.fn().mockResolvedValue({ items: [] }),
  },
}));

function wrap(ui: React.ReactElement) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={client}>
      <ToastProvider>{ui}</ToastProvider>
    </QueryClientProvider>,
  );
}

describe('Help Centre workspace & assist modals', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    pushSpy.mockReset();
  });

  it('lists stuck account-only users and lets admin start an application draft', async () => {
    vi.spyOn(editionsService, 'getPublishedEligibilityRules').mockResolvedValue({
      id: 'elig-1',
      eventId: 'ev-2027',
      versionNumber: 1,
      ageMinYears: 18,
      ageMaxYears: 28,
      ageCutoffDate: '2027-01-01',
      minHeightCm: 160,
      nationalityCategories: ['INDIAN'],
      maritalStatusRule: 'UNMARRIED',
      karnatakaRule: 'ANY_CONNECTION',
      requiredDeclarations: ['TERMS_AND_PRIVACY'],
      requiredDocumentTypes: ['AADHAAR'],
      rulesTextVersion: 'v1',
      publishedAt: '2026-12-01T00:00:00Z',
    });

    vi.spyOn(helpCentreService, 'searchContestants').mockResolvedValue({
      items: [
        {
          userId: 'u-stuck',
          displayName: 'Kavya Nair',
          email: 'kavya@example.com',
          phoneNumber: '+919876543210',
          createdAt: '2026-12-20T10:00:00Z',
          telemetry: {
            lastSeenAt: '2026-12-29T12:00:00Z',
            lastIpAddress: '49.37.148.10',
            lastLocation: 'Bengaluru, KA, IN',
            lastPlatform: 'ANDROID',
            lastDeviceSummary: 'Samsung SM-S928B · Android 15',
          },
          profileKyc: {
            kycStatus: 'NOT_STARTED',
            kycLabel: 'Not Started',
            documentType: null,
            maskedIdNumber: null,
          },
          application: null,
        },
      ],
    });

    const startSpy = vi
      .spyOn(helpCentreService, 'startOrResumeApplication')
      .mockResolvedValue({ id: 'app-new-1' } as never);

    wrap(<HelpCentreWorkspace />);

    await waitFor(() => {
      expect(screen.getByText('Kavya Nair')).toBeInTheDocument();
      expect(screen.getByText(/Account only · No application/i)).toBeInTheDocument();
    });

    fireEvent.click(screen.getByRole('button', { name: /Start Application/i }));

    await waitFor(() => {
      expect(
        screen.getByText(/Start Application on Behalf of Contestant/i),
      ).toBeInTheDocument();
    });

    fireEvent.change(screen.getByLabelText(/Help Centre support reason/i), {
      target: { value: 'Ticket #412: contestant requested draft setup.' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Create Draft & Open/i }));

    await waitFor(() => {
      expect(startSpy).toHaveBeenCalledWith(
        'ev-2027',
        'u-stuck',
        expect.objectContaining({
          declarations: ['TERMS_AND_PRIVACY'],
          reason: 'Ticket #412: contestant requested draft setup.',
        }),
      );
      expect(pushSpy).toHaveBeenCalledWith('/contestants/app-new-1');
    });
  });

  it('HelpCentreSubmitModal submits application with support reason', async () => {
    const submitSpy = vi
      .spyOn(helpCentreService, 'submitApplicationForContestant')
      .mockResolvedValue({ id: 'app-1', applicationState: 'SUBMITTED' } as never);
    const onCompleted = vi.fn().mockResolvedValue(undefined);
    const onClose = vi.fn();

    wrap(
      <HelpCentreSubmitModal
        open={true}
        onClose={onClose}
        editionId="ev-2027"
        applicationId="app-1"
        onCompleted={onCompleted}
      />,
    );

    fireEvent.change(screen.getByLabelText(/Help Centre support reason/i), {
      target: { value: 'Verified with contestant over phone.' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Submit \/ Lock Application/i }));

    await waitFor(() => {
      expect(submitSpy).toHaveBeenCalledWith(
        'ev-2027',
        'app-1',
        'Verified with contestant over phone.',
      );
      expect(onCompleted).toHaveBeenCalledTimes(1);
    });
  });
});
