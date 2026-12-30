'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useMutation } from '@tanstack/react-query';
import { Crown, LogOut, ShieldCheck, User } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { authService } from '../../services/auth.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { PanelCard } from '../../components/cards/Cards';
import { AlertBanner } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';
import { AppVersionSettingsCard } from './AppVersionSettingsCard';
import { SmsMfaSettingsCard } from './SmsMfaSettingsCard';

export function SettingsWorkspace() {
  const { user, roleLabel, session, grantedCapabilities, refreshProfile, signOut } = useAuth();
  const { selectedEdition } = useEdition();
  const { notify } = useToast();

  const [displayName, setDisplayName] = useState(user?.displayName || '');

  useEffect(() => {
    if (user?.displayName) setDisplayName(user.displayName);
  }, [user?.displayName]);

  const updateProfileMutation = useMutation({
    mutationFn: () => authService.updateMe({ displayName: displayName.trim() }),
    onSuccess: async () => {
      await refreshProfile();
      notify({ title: 'Organizer profile updated', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' }),
  });

  return (
    <OrganizerAppShell section="Settings">
      <PageHeader
        eyebrow="ACCOUNT, ACCESS & EDITION CONFIG"
        title="Organizer Settings"
        description="Manage your organizer display identity, active session security, and edition configuration."
      />

      <ResponsiveGrid cols={2}>
        <PanelCard
          title="Organizer profile"
          subtitle="Bound to your authenticated Firebase identity."
        >
          <form
            onSubmit={(e) => {
              e.preventDefault();
              updateProfileMutation.mutate();
            }}
            className="space-y-4"
          >
            <div className="flex items-center justify-between rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs">
              <div>
                <p className="m-0 font-semibold text-[var(--ink)]">
                  {user?.email || user?.phoneNumber || 'Organizer'}
                </p>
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
          title="Session & Access Control"
          subtitle="Permissions are enforced server-side via Firebase identity tokens, RBAC roles, and Redis-tracked sessions."
        >
          <div className="space-y-4">
            <AlertBanner tone="info" title="Authenticated organizer session">
              All sensitive actions validate your administrator role capabilities and record an
              immutable entry in the platform audit log.
            </AlertBanner>

            <div className="grid grid-cols-2 gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4 text-xs">
              <div>
                <div className="text-[var(--muted)]">Staff identity</div>
                <div className="mt-1 font-semibold text-[var(--ink)]">
                  {session?.admin.staffEmail || user?.email || 'Verified Admin'}
                </div>
              </div>
              <div>
                <div className="text-[var(--muted)]">Active capabilities</div>
                <div className="mt-1 inline-flex items-center gap-1.5 font-semibold text-[#2D6A4F]">
                  <ShieldCheck className="h-3.5 w-3.5" />
                  {grantedCapabilities?.size ?? 0} granted
                </div>
              </div>
            </div>

            <div className="flex flex-wrap gap-2">
              <SecondaryButton type="button" onClick={() => void signOut()}>
                <LogOut className="h-4 w-4" />
                Sign out &amp; revoke session
              </SecondaryButton>
            </div>
          </div>
        </PanelCard>

        <SmsMfaSettingsCard />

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

        <AppVersionSettingsCard />
      </ResponsiveGrid>
    </OrganizerAppShell>
  );
}
