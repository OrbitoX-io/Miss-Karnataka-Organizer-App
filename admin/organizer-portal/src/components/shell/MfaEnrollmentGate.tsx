'use client';

import React, { useState } from 'react';
import { KeyRound, ShieldCheck } from 'lucide-react';
import { authService } from '../../services/auth.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { useAuth } from '../../providers/auth-provider';
import { useToast } from '../../providers/toast-provider';
import { CrownMark, MysorePalaceDecoration } from '../branding/BrandMarks';
import { AlertBanner } from '../feedback/States';
import { FormField, PrimaryButton, SecondaryButton, TextInput } from '../forms/FormFields';

export function MfaEnrollmentGate() {
  const { markMfaVerified, signOut, user } = useAuth();
  const { notify } = useToast();
  const [enrollment, setEnrollment] = useState<{
    factorId: string;
    secretBase32: string;
    otpauthUri: string;
  } | null>(null);
  const [totpCode, setTotpCode] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleStartEnroll = async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await authService.enrollMfa();
      setEnrollment(data);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to initialize TOTP enrollment.'));
    } finally {
      setLoading(false);
    }
  };

  const handleVerify = async (event: React.FormEvent) => {
    event.preventDefault();
    if (!/^\d{6}$/.test(totpCode.trim())) {
      setError('Enter the 6-digit code from your authenticator app.');
      return;
    }
    setLoading(true);
    setError(null);
    try {
      await authService.verifyMfaEnrollment(totpCode.trim());
      notify({
        title: 'MFA verified',
        description: 'Your organizer TOTP factor is now active.',
        tone: 'success'
      });
      await markMfaVerified();
    } catch (err) {
      setError(getErrorMessage(err, 'Verification failed.'));
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-[var(--paper)] p-4">
      <div className="w-full max-w-lg overflow-hidden rounded-[20px] border border-[var(--line)] bg-[var(--white)] shadow-[var(--shadow-card)]">
        <div className="bg-[#28192F] px-6 py-6 text-center text-[#F6EFF8]">
          <CrownMark className="mx-auto h-11 w-16" />
          <h1 className="font-editorial mt-2 text-2xl font-semibold text-[#F2DFB8]">
            Organizer MFA Enrollment Required
          </h1>
          <p className="mt-1 text-xs text-[#C8BDCE]">
            Signed in as {user?.email || user?.phoneNumber || 'Organizer Staff'}
          </p>
        </div>

        <div className="space-y-4 p-6">
          <AlertBanner tone="warning" title="Mandatory TOTP security factor">
            Administrator accounts require an enrolled and verified 6-digit authenticator factor
            before accessing pageant operations.
          </AlertBanner>

          {error && (
            <AlertBanner tone="danger" title="MFA setup error">
              {error}
            </AlertBanner>
          )}

          {!enrollment ? (
            <div className="flex flex-wrap items-center justify-between gap-3 pt-2">
              <SecondaryButton type="button" onClick={() => void signOut()}>
                Sign out
              </SecondaryButton>
              <PrimaryButton type="button" onClick={handleStartEnroll} disabled={loading}>
                <KeyRound className="h-4 w-4" />
                {loading ? 'Generating secret…' : 'Generate TOTP Secret'}
              </PrimaryButton>
            </div>
          ) : (
            <form onSubmit={handleVerify} className="space-y-4">
              <div className="rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4 text-xs">
                <p className="m-0 font-semibold text-[var(--ink)]">
                  1. Add this setup key to Google Authenticator, 1Password, or Authy:
                </p>
                <code className="mt-2 block break-all rounded-lg bg-white px-3 py-2 font-mono text-xs text-[#28192F] select-all">
                  {enrollment.secretBase32}
                </code>
                <p className="mt-2 mb-0 text-[11px] text-[var(--muted)]">
                  OTPAuth URI:{' '}
                  <span className="break-all font-mono text-[10px]">{enrollment.otpauthUri}</span>
                </p>
              </div>

              <FormField label="2. Enter 6-digit verification code" htmlFor="mfa-verify-code" required>
                <TextInput
                  id="mfa-verify-code"
                  inputMode="numeric"
                  maxLength={6}
                  placeholder="123456"
                  value={totpCode}
                  onChange={(e) => setTotpCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                  className="font-mono tracking-[0.25em]"
                />
              </FormField>

              <div className="flex justify-end gap-2.5">
                <SecondaryButton type="button" onClick={() => void signOut()} disabled={loading}>
                  Sign out
                </SecondaryButton>
                <PrimaryButton type="submit" disabled={loading || totpCode.length !== 6}>
                  <ShieldCheck className="h-4 w-4" />
                  {loading ? 'Verifying…' : 'Verify & Unlock Portal'}
                </PrimaryButton>
              </div>
            </form>
          )}
        </div>

        <div className="px-6 pb-4">
          <MysorePalaceDecoration opacity={0.22} />
        </div>
      </div>
    </div>
  );
}
