'use client';

import React, { useEffect, useState } from 'react';
import { ShieldAlert, ShieldCheck, Smartphone, Trash2 } from 'lucide-react';
import { getFirebaseAuth } from '../../lib/firebase';
import {
  completeMfaEnrollSms,
  listEnrolledMfaFactors,
  sendMfaEnrollSms,
  unenrollMfaFactorByUid,
  type EnrolledMfaFactor,
} from '../../lib/firebase-mfa';
import { useAuth } from '../../providers/auth-provider';
import { useToast } from '../../providers/toast-provider';
import { getErrorMessage } from '../../services/api/error-handler';
import { PanelCard } from '../../components/cards/Cards';
import { ConfirmDialog } from '../../components/dialogs/ConfirmDialog';
import { AlertBanner } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextInput,
} from '../../components/forms/FormFields';

function formatMfaError(err: unknown): string {
  const code =
    typeof err === 'object' && err !== null && 'code' in err
      ? String((err as { code?: unknown }).code ?? '')
      : '';
  switch (code) {
    case 'auth/requires-recent-login':
      return 'For security, sign out and sign back in before changing SMS two-factor authentication.';
    case 'auth/invalid-phone-number':
      return 'Enter a valid phone number in E.164 format (for example +919876543210).';
    case 'auth/invalid-verification-code':
      return 'The 6-digit SMS code is incorrect. Please check and retry.';
    case 'auth/second-factor-already-in-use':
      return 'This mobile number is already enrolled for two-factor authentication.';
    default:
      return getErrorMessage(err, 'Unable to update SMS two-factor authentication.');
  }
}

export function SmsMfaSettingsCard() {
  const { firebaseConfigured, firebaseAuthenticated } = useAuth();
  const { notify } = useToast();

  const [factors, setFactors] = useState<EnrolledMfaFactor[]>([]);
  const [phoneInput, setPhoneInput] = useState('+91');
  const [verificationId, setVerificationId] = useState<string | null>(null);
  const [smsCode, setSmsCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [disableTarget, setDisableTarget] = useState<EnrolledMfaFactor | null>(null);

  useEffect(() => {
    if (!firebaseConfigured || !firebaseAuthenticated) {
      setFactors([]);
      return;
    }
    setFactors(listEnrolledMfaFactors(getFirebaseAuth()));
  }, [firebaseConfigured, firebaseAuthenticated]);

  const handleSendCode = async (e: React.FormEvent) => {
    e.preventDefault();
    const auth = getFirebaseAuth();
    if (!auth) return;
    setBusy(true);
    setError(null);
    try {
      const vid = await sendMfaEnrollSms(auth, phoneInput, 'mfa-enroll-recaptcha');
      setVerificationId(vid);
      notify({
        title: 'Verification code sent',
        description: `Enter the 6-digit SMS code sent to ${phoneInput.trim()}.`,
        tone: 'info',
      });
    } catch (err) {
      setError(formatMfaError(err));
    } finally {
      setBusy(false);
    }
  };

  const handleConfirmEnroll = async (e: React.FormEvent) => {
    e.preventDefault();
    const auth = getFirebaseAuth();
    if (!auth || !verificationId) return;
    setBusy(true);
    setError(null);
    try {
      const updated = await completeMfaEnrollSms(auth, verificationId, smsCode);
      setFactors(updated);
      setVerificationId(null);
      setSmsCode('');
      notify({
        title: 'SMS two-factor authentication enabled',
        tone: 'success',
      });
    } catch (err) {
      setError(formatMfaError(err));
    } finally {
      setBusy(false);
    }
  };

  const handleDisable = async () => {
    if (!disableTarget) return;
    const auth = getFirebaseAuth();
    if (!auth) return;
    setBusy(true);
    setError(null);
    try {
      const updated = await unenrollMfaFactorByUid(auth, disableTarget.uid);
      setFactors(updated);
      setDisableTarget(null);
      notify({
        title: 'SMS two-factor authentication disabled',
        tone: 'info',
      });
    } catch (err) {
      setError(formatMfaError(err));
      setDisableTarget(null);
    } finally {
      setBusy(false);
    }
  };

  return (
    <PanelCard
      title="SMS Two-Factor Authentication (MFA)"
      subtitle="Optional extra SMS verification step when signing in with Firebase email and password."
    >
      <div className="space-y-4">
        <div id="mfa-enroll-recaptcha" />

        {!firebaseConfigured || !firebaseAuthenticated ? (
          <AlertBanner tone="info" title="Requires Firebase email sign-in">
            Sign in with your Firebase staff email and password to enroll or manage SMS two-factor
            authentication.
          </AlertBanner>
        ) : (
          <>
            <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs">
              <div className="flex items-center gap-2.5">
                <span className="inline-flex h-8 w-8 items-center justify-center rounded-full bg-[#EFE7FA] text-[#6E4D9C]">
                  {factors.length > 0 ? (
                    <ShieldCheck className="h-4 w-4 text-[#2D6A4F]" />
                  ) : (
                    <ShieldAlert className="h-4 w-4 text-[#6E4D9C]" />
                  )}
                </span>
                <div>
                  <p className="m-0 font-semibold text-[var(--ink)]">
                    {factors.length > 0
                      ? `Protected · ${factors[0].phoneNumber || 'Enrolled Phone'}`
                      : 'Not enrolled'}
                  </p>
                  <p className="m-0 text-[11px] text-[var(--muted)]">
                    {factors.length > 0
                      ? 'An SMS code is required on every new sign-in.'
                      : 'Enroll a mobile number to add SMS two-factor security.'}
                  </p>
                </div>
              </div>
              <StatusBadge status={factors.length > 0 ? 'ACTIVE' : 'DISABLED'} />
            </div>

            {error && (
              <AlertBanner tone="danger" title="SMS MFA error">
                {error}
              </AlertBanner>
            )}

            {factors.length > 0 ? (
              <div className="space-y-2.5">
                {factors.map((factor) => (
                  <div
                    key={factor.uid}
                    className="flex items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-white px-4 py-3 text-xs"
                  >
                    <div className="flex items-center gap-2.5">
                      <Smartphone className="h-4 w-4 text-[#6E4D9C]" />
                      <div>
                        <p className="m-0 font-semibold text-[var(--ink)]">
                          {factor.phoneNumber || 'SMS Phone Factor'}
                        </p>
                        <p className="m-0 text-[11px] text-[var(--muted)]">
                          {factor.displayName || 'Admin Mobile'}
                        </p>
                      </div>
                    </div>
                    <SecondaryButton
                      type="button"
                      disabled={busy}
                      onClick={() => setDisableTarget(factor)}
                    >
                      <Trash2 className="h-3.5 w-3.5 text-[#A24B47]" />
                      Disable 2FA
                    </SecondaryButton>
                  </div>
                ))}
              </div>
            ) : !verificationId ? (
              <form onSubmit={handleSendCode} className="space-y-3">
                <FormField
                  label="Mobile number (E.164 format)"
                  htmlFor="mfa-enroll-phone"
                  hint="Include country code, for example +919876543210."
                  required
                >
                  <TextInput
                    id="mfa-enroll-phone"
                    type="tel"
                    required
                    placeholder="+919876543210"
                    value={phoneInput}
                    onChange={(e) => setPhoneInput(e.target.value)}
                  />
                </FormField>
                <FormActions>
                  <PrimaryButton type="submit" disabled={busy || phoneInput.trim().length < 8}>
                    <Smartphone className="h-4 w-4" />
                    {busy ? 'Sending SMS…' : 'Send Verification Code'}
                  </PrimaryButton>
                </FormActions>
              </form>
            ) : (
              <form onSubmit={handleConfirmEnroll} className="space-y-3">
                <FormField
                  label="6-digit SMS verification code"
                  htmlFor="mfa-enroll-code"
                  hint={`Sent to ${phoneInput.trim()}.`}
                  required
                >
                  <TextInput
                    id="mfa-enroll-code"
                    type="text"
                    inputMode="numeric"
                    maxLength={6}
                    required
                    placeholder="123456"
                    value={smsCode}
                    onChange={(e) => setSmsCode(e.target.value)}
                  />
                </FormField>
                <FormActions>
                  <SecondaryButton
                    type="button"
                    disabled={busy}
                    onClick={() => {
                      setVerificationId(null);
                      setSmsCode('');
                    }}
                  >
                    Change Number
                  </SecondaryButton>
                  <PrimaryButton type="submit" disabled={busy || smsCode.trim().length < 6}>
                    <ShieldCheck className="h-4 w-4" />
                    {busy ? 'Verifying…' : 'Confirm & Enable 2FA'}
                  </PrimaryButton>
                </FormActions>
              </form>
            )}
          </>
        )}
      </div>

      <ConfirmDialog
        open={Boolean(disableTarget)}
        onClose={() => setDisableTarget(null)}
        onConfirm={() => void handleDisable()}
        title="Disable SMS Two-Factor Authentication?"
        description={`Removing ${disableTarget?.phoneNumber || 'this mobile number'} turns off SMS verification for future logins.`}
        confirmLabel="Disable 2FA"
        destructive
        loading={busy}
      />
    </PanelCard>
  );
}
