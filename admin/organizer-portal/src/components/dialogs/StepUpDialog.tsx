'use client';

import React, { useCallback, useEffect, useRef, useState } from 'react';
import { KeyRound, ShieldCheck } from 'lucide-react';
import { REUSABLE_STEPUP_SCOPES, useOptionalAuth } from '../../providers/auth-provider';
import { authService } from '../../services/auth.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { FormField, PrimaryButton, SecondaryButton, TextInput } from '../forms/FormFields';
import { AlertBanner } from '../feedback/States';
import { ModalDialog } from './ConfirmDialog';

export type StepUpScope =
  | 'EVENT_PUBLISH'
  | 'EVENT_CONFIGURE'
  | 'IDENTITY_ACCESS'
  | 'IDENTITY_VERIFY'
  | 'REFUND_APPROVE'
  | 'NOTIFICATION_SEND'
  | 'REPORT_EXPORT'
  | 'STAFF_MANAGE'
  | 'PRIVACY_ACTION'
  | 'MFA_MANAGE';

function getTotpWindowRemainingSeconds(): number {
  return 30 - (Math.floor(Date.now() / 1000) % 30);
}

export function StepUpDialog({
  open,
  scope,
  title = 'Step-Up Verification Required',
  description,
  onClose,
  onVerified
}: {
  open: boolean;
  scope: StepUpScope;
  title?: string;
  description: string;
  onClose: () => void;
  onVerified: (stepUpToken: string) => void | Promise<void>;
}) {
  const authCtx = useOptionalAuth();
  const [totpCode, setTotpCode] = useState('');
  const [rememberSession, setRememberSession] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [secondsLeft, setSecondsLeft] = useState<number>(() => getTotpWindowRemainingSeconds());
  const autoSubmittedCodeRef = useRef<string | null>(null);
  const isReusableEligible = REUSABLE_STEPUP_SCOPES.has(scope);

  const resetAndClose = useCallback(() => {
    if (submitting) return;
    setError(null);
    setTotpCode('');
    setRememberSession(false);
    autoSubmittedCodeRef.current = null;
    onClose();
  }, [onClose, submitting]);

  useEffect(() => {
    if (!open) {
      setError(null);
      setTotpCode('');
      setRememberSession(false);
      autoSubmittedCodeRef.current = null;
      return;
    }
    setSecondsLeft(getTotpWindowRemainingSeconds());
    const timer = window.setInterval(() => {
      setSecondsLeft(getTotpWindowRemainingSeconds());
    }, 1000);
    return () => window.clearInterval(timer);
  }, [open]);

  const submitCode = useCallback(
    async (rawCode: string) => {
      const cleaned = rawCode.trim();
      if (!/^\d{6}$/.test(cleaned)) {
        setError('Enter the 6-digit code from your authenticator app.');
        return;
      }

      setSubmitting(true);
      setError(null);
      const requestSingleUse = !(isReusableEligible && rememberSession);
      try {
        const issued = await authService.issueStepUp({
          totpCode: cleaned,
          scope,
          singleUse: requestSingleUse
        });
        if (!issued.singleUse) {
          authCtx?.cacheStepUpToken(issued);
        }
        setTotpCode('');
        setRememberSession(false);
        autoSubmittedCodeRef.current = null;
        await onVerified(issued.stepUpToken);
        onClose();
      } catch (err) {
        setError(getErrorMessage(err, 'Step-up verification failed.'));
      } finally {
        setSubmitting(false);
      }
    },
    [authCtx, isReusableEligible, onClose, onVerified, rememberSession, scope]
  );

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    await submitCode(totpCode);
  };

  const handleCodeChange = (nextRaw: string) => {
    const digits = nextRaw.replace(/\D/g, '').slice(0, 6);
    setTotpCode(digits);
    if (digits.length < 6) {
      autoSubmittedCodeRef.current = null;
      return;
    }
    if (!submitting && autoSubmittedCodeRef.current !== digits) {
      autoSubmittedCodeRef.current = digits;
      void submitCode(digits);
    }
  };

  return (
    <ModalDialog
      open={open}
      onClose={resetAndClose}
      title={title}
      eyebrow={`PRIVILEGED SCOPE · ${scope}`}
      description={description}
      maxWidthClass="max-w-md"
    >
      <form onSubmit={handleSubmit} className="space-y-4">
        <AlertBanner
          tone="info"
          title={
            isReusableEligible
              ? 'Audited configuration authorization'
              : 'Single-use audited authorization'
          }
        >
          This verification authorizes sensitive operation <code>{scope}</code> and is recorded in
          the immutable audit trail.
        </AlertBanner>

        {error && (
          <AlertBanner tone="danger" title="Verification error">
            {error}
          </AlertBanner>
        )}

        <FormField
          label="Authenticator 6-digit TOTP code"
          htmlFor="stepup-totp-input"
          hint={`Code rotates in ${secondsLeft}s · Submits automatically on the 6th digit.`}
          error={error ?? undefined}
          required
        >
          <div className="relative">
            <KeyRound
              className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[var(--muted)]"
              aria-hidden="true"
            />
            <TextInput
              id="stepup-totp-input"
              inputMode="numeric"
              autoComplete="one-time-code"
              maxLength={6}
              placeholder="123456"
              value={totpCode}
              onChange={(e) => handleCodeChange(e.target.value)}
              className="pl-10 font-mono tracking-[0.25em]"
              disabled={submitting}
              autoFocus
            />
          </div>
        </FormField>

        {isReusableEligible && (
          <label className="flex cursor-pointer items-start gap-2.5 rounded-xl border border-[var(--line)] bg-[#FAF7FB] px-3 py-2.5 text-xs text-[#49394F]">
            <input
              type="checkbox"
              checked={rememberSession}
              onChange={(e) => setRememberSession(e.target.checked)}
              className="mt-0.5 h-3.5 w-3.5 rounded border-[#C8B9CF] accent-[#28192F]"
            />
            <span>
              <strong className="block font-semibold text-[var(--ink)]">
                Keep unlocked for 5 minutes (memory-only)
              </strong>
              <span className="text-[11px] text-[var(--muted)]">
                Avoids re-entering codes while configuring this workflow. Revoked on sign-out.
              </span>
            </span>
          </label>
        )}

        <div className="flex justify-end gap-2.5 pt-1">
          <SecondaryButton type="button" onClick={resetAndClose} disabled={submitting}>
            Cancel
          </SecondaryButton>
          <PrimaryButton type="submit" disabled={submitting || totpCode.length !== 6}>
            <ShieldCheck className="h-4 w-4" aria-hidden="true" />
            {submitting ? 'Verifying…' : 'Verify & Proceed'}
          </PrimaryButton>
        </div>
      </form>
    </ModalDialog>
  );
}
