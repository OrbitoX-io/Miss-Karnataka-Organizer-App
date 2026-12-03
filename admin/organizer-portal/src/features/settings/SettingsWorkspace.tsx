'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useMutation } from '@tanstack/react-query';
import { Crown, KeyRound, ShieldCheck, User } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { authService } from '../../services/auth.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { PanelCard } from '../../components/cards/Cards';
import { StepUpDialog } from '../../components/dialogs/StepUpDialog';
import { AlertBanner } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextInput
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

export function SettingsWorkspace() {
  const { user, roleLabel, refreshProfile } = useAuth();
  const { selectedEdition } = useEdition();
  const { notify } = useToast();

  const [displayName, setDisplayName] = useState(user?.displayName || '');
  const [mfaEnrollment, setMfaEnrollment] = useState<{
    factorId: string;
    secretBase32: string;
    otpauthUri: string;
  } | null>(null);
  const [totpCode, setTotpCode] = useState('');
  const [reenrollStepUpOpen, setReenrollStepUpOpen] = useState(false);

  useEffect(() => {
    if (user?.displayName) setDisplayName(user.displayName);
  }, [user?.displayName]);

  const updateProfileMutation = useMutation({
    mutationFn: () => authService.updateMe({ displayName: displayName.trim() }),
    onSuccess: async () => {
      await refreshProfile();
      notify({ title: 'Organizer profile updated', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' })
  });

  const startEnrollment = async (stepUpToken?: string) => {
    try {
      const res = await authService.enrollMfa(stepUpToken);
      setMfaEnrollment(res);
      notify({
        title: 'New TOTP secret generated',
        description: 'Scan or copy the setup key and enter your 6-digit code to activate.',
        tone: 'info'
      });
    } catch (err) {
      if (getErrorMessage(err).toLowerCase().includes('step-up')) {
        setReenrollStepUpOpen(true);
      } else {
        notify({ title: 'MFA enrollment error', description: getErrorMessage(err), tone: 'error' });
      }
    }
  };

  const verifyMutation = useMutation({
    mutationFn: () => authService.verifyMfaEnrollment(totpCode.trim()),
    onSuccess: async () => {
      setMfaEnrollment(null);
      setTotpCode('');
      await refreshProfile();
      notify({ title: 'Authenticator factor verified & rotated', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Verification failed', description: getErrorMessage(err), tone: 'error' })
  });

  return (
    <OrganizerAppShell section="Settings">
      <PageHeader
        eyebrow="ACCOUNT, SECURITY & EDITION CONFIG"
        title="Organizer Settings"
        description="Manage your organizer display identity, TOTP multi-factor authenticator, and jump to edition configuration."
      />

      <ResponsiveGrid cols={2}>
        <PanelCard title="Organizer profile" subtitle="Bound to your authenticated Firebase identity.">
          <form
            onSubmit={(e) => {
              e.preventDefault();
              updateProfileMutation.mutate();
            }}
            className="space-y-4"
          >
            <div className="flex items-center justify-between rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs">
              <div>
                <p className="m-0 font-semibold text-[var(--ink)]">{user?.email || user?.phoneNumber || 'Organizer'}</p>
                <p className="m-0 text-[11px] text-[var(--muted)]">Role: {roleLabel}</p>
              </div>
              <StatusBadge status={user?.accountState || 'ACTIVE'} />
            </div>

            <FormField label="Display name" htmlFor="set-name" required>
              <TextInput
                id="set-name"
                required
                value={displayName}
                onChange={(e) => setDisplayName(e.target.value)}
                placeholder="Priya Nair"
              />
            </FormField>

            <FormActions>
              <PrimaryButton type="submit" disabled={updateProfileMutation.isPending}>
                <User className="h-4 w-4" />
                {updateProfileMutation.isPending ? 'Saving…' : 'Update Profile'}
              </PrimaryButton>
            </FormActions>
          </form>
        </PanelCard>

        <PanelCard
          title="TOTP Multi-Factor Authentication"
          subtitle="Used for step-up authorization across identity verification, refunds, exports, and staff management."
        >
          <div className="space-y-4">
            <AlertBanner tone="info" title="Step-up MFA security">
              Rotating your TOTP authenticator requires a step-up code from your current factor
              under scope <code>MFA_MANAGE</code>.
            </AlertBanner>

            {!mfaEnrollment ? (
              <div className="flex flex-wrap gap-2">
                <SecondaryButton type="button" onClick={() => void startEnrollment()}>
                  <KeyRound className="h-4 w-4" />
                  Enroll / Rotate TOTP Factor
                </SecondaryButton>
              </div>
            ) : (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  verifyMutation.mutate();
                }}
                className="space-y-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4"
              >
                <p className="m-0 text-xs font-semibold text-[var(--ink)]">
                  Setup Secret (Base32):
                </p>
                <code className="block break-all rounded-lg bg-white px-3 py-2 font-mono text-xs select-all">
                  {mfaEnrollment.secretBase32}
                </code>
                <FormField label="Confirm 6-digit TOTP code" htmlFor="set-totp" required>
                  <TextInput
                    id="set-totp"
                    inputMode="numeric"
                    maxLength={6}
                    value={totpCode}
                    onChange={(e) => setTotpCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                    className="font-mono tracking-[0.25em]"
                  />
                </FormField>
                <FormActions>
                  <SecondaryButton type="button" onClick={() => setMfaEnrollment(null)}>
                    Cancel
                  </SecondaryButton>
                  <PrimaryButton type="submit" disabled={verifyMutation.isPending || totpCode.length !== 6}>
                    <ShieldCheck className="h-4 w-4" />
                    Verify New Factor
                  </PrimaryButton>
                </FormActions>
              </form>
            )}
          </div>
        </PanelCard>

        {selectedEdition && (
          <PanelCard
            title="Active edition configuration"
            subtitle={`Quick access to rules, registration fees, and lifecycle for ${selectedEdition.title}.`}
          >
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="text-xs">
                <p className="m-0 font-semibold text-[var(--ink)]">{selectedEdition.title}</p>
                <p className="mt-0.5 mb-0 text-[var(--muted)]">
                  State: {selectedEdition.state} · Timezone: {selectedEdition.timezone}
                </p>
              </div>
              <Link href={`/editions/${selectedEdition.id}`} className="no-underline">
                <PrimaryButton type="button">
                  <Crown className="h-4 w-4 text-[#D5AD6A]" />
                  Configure Edition →
                </PrimaryButton>
              </Link>
            </div>
          </PanelCard>
        )}
      </ResponsiveGrid>

      <StepUpDialog
        open={reenrollStepUpOpen}
        scope="MFA_MANAGE"
        title="Authorize MFA Factor Rotation"
        description="Enter a code from your current authenticator before generating a replacement secret."
        onClose={() => setReenrollStepUpOpen(false)}
        onVerified={async (token) => {
          await startEnrollment(token);
        }}
      />
    </OrganizerAppShell>
  );
}
