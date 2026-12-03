'use client';

import React, { useState } from 'react';
import { KeyRound, ShieldCheck } from 'lucide-react';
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
  const [totpCode, setTotpCode] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    const cleaned = totpCode.trim();
    if (!/^\d{6}$/.test(cleaned)) {
      setError('Enter the 6-digit code from your authenticator app.');
      return;
    }

    setSubmitting(true);
    setError(null);
    try {
      const issued = await authService.issueStepUp({
        totpCode: cleaned,
        scope,
        singleUse: true
      });
      setTotpCode('');
      await onVerified(issued.stepUpToken);
      onClose();
    } catch (err) {
      setError(getErrorMessage(err, 'Step-up verification failed.'));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <ModalDialog
      open={open}
      onClose={() => {
        if (!submitting) {
          setError(null);
          setTotpCode('');
          onClose();
        }
      }}
      title={title}
      eyebrow={`PRIVILEGED SCOPE · ${scope}`}
      description={description}
      maxWidthClass="max-w-md"
    >
      <form onSubmit={handleSubmit} className="space-y-4">
        <AlertBanner tone="info" title="Single-use audited authorization">
          This token authorizes one sensitive operation under scope <code>{scope}</code> and is
          logged to the immutable audit trail.
        </AlertBanner>

        {error && (
          <AlertBanner tone="danger" title="Verification error">
            {error}
          </AlertBanner>
        )}

        <FormField
          label="Authenticator 6-digit TOTP code"
          htmlFor="stepup-totp-input"
          hint="Wait for the next 30-second code if you recently completed another step-up."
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
              onChange={(e) => setTotpCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
              className="pl-10 font-mono tracking-[0.25em]"
              autoFocus
            />
          </div>
        </FormField>

        <div className="flex justify-end gap-2.5 pt-1">
          <SecondaryButton type="button" onClick={onClose} disabled={submitting}>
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
