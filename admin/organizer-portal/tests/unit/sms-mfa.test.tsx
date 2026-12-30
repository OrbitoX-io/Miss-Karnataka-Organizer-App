import React from 'react';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { SmsMfaSettingsCard } from '../../src/features/settings/SmsMfaSettingsCard';
import * as firebaseMfa from '../../src/lib/firebase-mfa';
import { ToastProvider } from '../../src/providers/toast-provider';

const authState = {
  firebaseConfigured: true,
  firebaseAuthenticated: true,
};

vi.mock('../../src/providers/auth-provider', () => ({
  useAuth: () => authState,
}));

vi.mock('../../src/lib/firebase', () => ({
  getFirebaseAuth: () => ({ currentUser: { uid: 'admin-uid-1' } }),
}));

describe('SmsMfaSettingsCard', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    authState.firebaseConfigured = true;
    authState.firebaseAuthenticated = true;
  });

  it('allows enrolling an SMS second factor and updates status to Protected', async () => {
    vi.spyOn(firebaseMfa, 'listEnrolledMfaFactors').mockReturnValue([]);
    const sendSpy = vi
      .spyOn(firebaseMfa, 'sendMfaEnrollSms')
      .mockResolvedValue('vid-enroll-1');
    const enrollSpy = vi
      .spyOn(firebaseMfa, 'completeMfaEnrollSms')
      .mockResolvedValue([
        {
          uid: 'factor-uid-1',
          displayName: 'Admin Mobile',
          phoneNumber: '+919876543210',
          factorId: 'phone',
        },
      ]);

    render(
      <ToastProvider>
        <SmsMfaSettingsCard />
      </ToastProvider>,
    );

    expect(screen.getByText('Not enrolled')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText(/Mobile number/i), {
      target: { value: '+919876543210' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Send Verification Code/i }));

    await waitFor(() => {
      expect(sendSpy).toHaveBeenCalledWith(
        expect.anything(),
        '+919876543210',
        'mfa-enroll-recaptcha',
      );
      expect(screen.getByLabelText(/6-digit SMS verification code/i)).toBeInTheDocument();
    });

    fireEvent.change(screen.getByLabelText(/6-digit SMS verification code/i), {
      target: { value: '123456' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Confirm & Enable 2FA/i }));

    await waitFor(() => {
      expect(enrollSpy).toHaveBeenCalledWith(expect.anything(), 'vid-enroll-1', '123456');
      expect(screen.getByText(/Protected · \+919876543210/i)).toBeInTheDocument();
    });
  });

  it('shows enrolled factor and allows disabling SMS 2FA', async () => {
    vi.spyOn(firebaseMfa, 'listEnrolledMfaFactors').mockReturnValue([
      {
        uid: 'factor-uid-1',
        displayName: 'Admin Mobile',
        phoneNumber: '+919876543210',
        factorId: 'phone',
      },
    ]);
    const unenrollSpy = vi
      .spyOn(firebaseMfa, 'unenrollMfaFactorByUid')
      .mockResolvedValue([]);

    render(
      <ToastProvider>
        <SmsMfaSettingsCard />
      </ToastProvider>,
    );

    expect(screen.getByText(/Protected · \+919876543210/i)).toBeInTheDocument();
    const disableButtons = screen.getAllByRole('button', { name: /Disable 2FA/i });
    fireEvent.click(disableButtons[0]);

    await waitFor(() => {
      expect(screen.getByText(/Disable SMS Two-Factor Authentication\?/i)).toBeInTheDocument();
    });

    const confirmButtons = screen.getAllByRole('button', { name: /Disable 2FA/i });
    fireEvent.click(confirmButtons[confirmButtons.length - 1]);

    await waitFor(() => {
      expect(unenrollSpy).toHaveBeenCalledWith(expect.anything(), 'factor-uid-1');
      expect(screen.getByText('Not enrolled')).toBeInTheDocument();
    });
  });
});
