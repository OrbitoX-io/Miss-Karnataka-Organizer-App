import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { Capability } from '@mk/shared-types';
import { AppVersionSettingsCard } from '../../src/features/settings/AppVersionSettingsCard';
import { appVersionService, type AppVersionConfig } from '../../src/services/app-version.service';
import { ToastProvider } from '../../src/providers/toast-provider';

const mockCapsRef: { current: ReadonlySet<Capability> | null } = {
  current: new Set<Capability>(['EVENT_READ', 'EVENT_CONFIGURE']),
};

vi.mock('../../src/providers/auth-provider', () => ({
  useAuth: () => ({
    grantedCapabilities: mockCapsRef.current,
  }),
}));

const BASE_CONFIG: AppVersionConfig = {
  enabled: true,
  latestVersion: '1.0.1',
  latestBuildNumber: 5,
  minVersion: '1.0.0',
  minBuildNumber: 1,
  forceUpdate: false,
  title: 'Update Available',
  message: 'A newer version of Miss Karnataka is available.',
  androidStoreUrl:
    'https://play.google.com/store/apps/details?id=com.htcl.feminamissindiakarnataka',
  iosStoreUrl: '',
  updatedAt: '2026-12-29T12:00:00.000Z',
  updatedBy: 'admin-1',
  firestoreDocumentPath: 'app_config/version',
};

function renderCard() {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={client}>
      <ToastProvider>
        <AppVersionSettingsCard />
      </ToastProvider>
    </QueryClientProvider>,
  );
}

describe('AppVersionSettingsCard', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    mockCapsRef.current = new Set<Capability>(['EVENT_READ', 'EVENT_CONFIGURE']);
  });

  it('loads config from API and submits updates to Firestore endpoint', async () => {
    const getSpy = vi.spyOn(appVersionService, 'getConfig').mockResolvedValue(BASE_CONFIG);
    const updateSpy = vi
      .spyOn(appVersionService, 'updateConfig')
      .mockResolvedValue({ ...BASE_CONFIG, latestVersion: '1.0.2', forceUpdate: true });

    renderCard();

    await waitFor(() => {
      expect(getSpy).toHaveBeenCalledTimes(1);
      expect(screen.getByText(/Last updated/i)).toBeInTheDocument();
    });

    const latestInput = screen.getByRole('textbox', { name: /Latest version/i });
    await waitFor(() => {
      expect(latestInput).not.toBeDisabled();
    });

    fireEvent.change(latestInput, {
      target: { value: '1.0.2' },
    });
    fireEvent.click(screen.getByRole('checkbox', { name: /Force update below latest/i }));
    fireEvent.click(screen.getByRole('button', { name: /Save Version Config/i }));

    await waitFor(() => {
      expect(updateSpy).toHaveBeenCalledWith(
        expect.objectContaining({
          latestVersion: '1.0.2',
          forceUpdate: true,
        }),
      );
    });
  });

  it('renders read-only banner when EVENT_CONFIGURE is missing', async () => {
    mockCapsRef.current = new Set<Capability>(['EVENT_READ']);
    vi.spyOn(appVersionService, 'getConfig').mockResolvedValue(BASE_CONFIG);

    renderCard();

    await waitFor(() => {
      expect(screen.getByText(/Read-only view/i)).toBeInTheDocument();
    });
    expect(screen.getByRole('button', { name: /Save Version Config/i })).toBeDisabled();
  });
});
