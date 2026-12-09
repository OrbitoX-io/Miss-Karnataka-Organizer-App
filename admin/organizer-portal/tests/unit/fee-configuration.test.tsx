import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { FeeConfigurationCard } from '../../src/components/finance/FeeConfigurationCard';
import { ToastProvider } from '../../src/providers/toast-provider';
import { editionsService } from '../../src/services/editions.service';
import type { FeeVersionItem } from '../../src/services/api/types';

vi.mock('../../src/providers/auth-provider', async (importOriginal) => {
  const actual = await importOriginal<typeof import('../../src/providers/auth-provider')>();
  return {
    ...actual,
    useOptionalAuth: () => null,
    useAuth: () => ({
      hasCapability: () => true
    })
  };
});

function buildFeeItem(overrides: Partial<FeeVersionItem> = {}): FeeVersionItem {
  return {
    id: 'fee-v1',
    eventId: 'ev-1',
    versionNumber: 1,
    baseAmountPaise: 250000,
    taxAmountPaise: 45000,
    totalAmountPaise: 295000,
    currency: 'INR',
    taxTreatment: 'GST_18_EXCLUSIVE',
    legalIssuerName: 'Miss Karnataka Official',
    gstNumber: null,
    publishedAt: '2027-01-01T00:00:00.000Z',
    createdAt: '2027-01-01T00:00:00.000Z',
    isActive: true,
    paymentOrdersCount: 0,
    isEditable: true,
    ...overrides
  };
}

function renderWithProviders(ui: React.ReactNode) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false } }
  });
  return render(
    <QueryClientProvider client={client}>
      <ToastProvider>{ui}</ToastProvider>
    </QueryClientProvider>
  );
}

describe('FeeConfigurationCard', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('allows switching an editable fee version to Free (₹0) and saving in place via PATCH', async () => {
    const v1 = buildFeeItem();
    vi.spyOn(editionsService, 'listFeeVersions').mockResolvedValue({
      eventId: 'ev-1',
      activeFeeVersionId: v1.id,
      items: [v1]
    });
    const updateSpy = vi
      .spyOn(editionsService, 'updateFeeVersion')
      .mockResolvedValue({
        ...v1,
        baseAmountPaise: 0,
        taxAmountPaise: 0,
        totalAmountPaise: 0,
        taxTreatment: 'NO_GST'
      });

    renderWithProviders(<FeeConfigurationCard eventId="ev-1" editionLabel="2027 Edition" />);

    const saveBtn = await screen.findByRole('button', { name: /Save Changes to v1/i });
    fireEvent.click(screen.getByRole('button', { name: /Free \(₹0\)/i }));

    expect(await screen.findByText(/Direct Free Submission Enabled/i)).toBeTruthy();

    fireEvent.click(saveBtn);

    await waitFor(() => {
      expect(updateSpy).toHaveBeenCalledWith(
        'ev-1',
        'fee-v1',
        expect.objectContaining({
          baseAmountPaise: 0,
          taxAmountPaise: 0,
          taxTreatment: 'NO_GST',
          legalIssuerName: 'Miss Karnataka Official'
        })
      );
    });
  });

  it('locks in-place edit when orders exist and activates historical versions in one click', async () => {
    const v2 = buildFeeItem({
      id: 'fee-v2',
      versionNumber: 2,
      baseAmountPaise: 149900,
      taxAmountPaise: 0,
      totalAmountPaise: 149900,
      taxTreatment: 'NO_GST',
      isActive: true,
      paymentOrdersCount: 2,
      isEditable: false
    });
    const v1 = buildFeeItem({
      id: 'fee-v1',
      versionNumber: 1,
      baseAmountPaise: 0,
      taxAmountPaise: 0,
      totalAmountPaise: 0,
      taxTreatment: 'NO_GST',
      isActive: false,
      paymentOrdersCount: 0,
      isEditable: true
    });

    vi.spyOn(editionsService, 'listFeeVersions').mockResolvedValue({
      eventId: 'ev-1',
      activeFeeVersionId: v2.id,
      items: [v2, v1]
    });
    const activateSpy = vi
      .spyOn(editionsService, 'activateFeeVersion')
      .mockResolvedValue({
        eventId: 'ev-1',
        activeFeeVersionId: v1.id,
        activatedVersion: { ...v1, isActive: true }
      });

    renderWithProviders(<FeeConfigurationCard eventId="ev-1" editionLabel="2027 Edition" />);

    expect(await screen.findByText(/Fee v2 is locked/i)).toBeTruthy();
    expect(screen.queryByRole('button', { name: /Save Changes to v2/i })).toBeNull();

    fireEvent.click(screen.getByRole('button', { name: /Activate v1/i }));

    await waitFor(() => {
      expect(activateSpy).toHaveBeenCalledWith('ev-1', 'fee-v1');
    });
  });
});
