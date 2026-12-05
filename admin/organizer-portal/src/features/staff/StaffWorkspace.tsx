'use client';

import React, { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { KeyRound, Plus, ShieldCheck, UserCheck, UserX } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { ROLE_CAPABILITY_MATRIX } from '../../permissions/capabilities';
import { staffService } from '../../services/staff.service';
import { getErrorMessage, isStepUpRequiredError } from '../../services/api/error-handler';
import type { StaffAssignmentRecord } from '../../services/api/types';
import { formatIstDateTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { StepUpDialog } from '../../components/dialogs/StepUpDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextInput
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

const assignStaffSchema = z.object({
  staffEmail: z.string().trim().email('Enter a valid staff email address'),
  externalAuthUid: z
    .string()
    .trim()
    .optional()
    .refine((val) => !val || val.length >= 3, 'Firebase UID must be at least 3 characters'),
  roleCode: z.string().trim().min(2),
  reason: z.string().trim().min(3, 'Audit reason is required')
});

type AssignStaffForm = z.infer<typeof assignStaffSchema>;

export function StaffWorkspace() {
  const { getCachedStepUpToken, clearCachedStepUpScope } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [tab, setTab] = useState<'directory' | 'matrix'>('directory');
  const [inviteOpen, setInviteOpen] = useState(false);
  const [pendingStepUpAction, setPendingStepUpAction] = useState<{
    description: string;
    run: (token: string) => Promise<void>;
  } | null>(null);

  const runWithStaffStepUp = async (
    description: string,
    run: (token: string) => Promise<void>
  ) => {
    const cached = getCachedStepUpToken('STAFF_MANAGE');
    if (cached) {
      try {
        await run(cached);
        return;
      } catch (err) {
        if (isStepUpRequiredError(err)) {
          clearCachedStepUpScope('STAFF_MANAGE');
        } else {
          notify({
            title: 'Staff governance action failed',
            description: getErrorMessage(err),
            tone: 'error'
          });
          return;
        }
      }
    }
    setPendingStepUpAction({ description, run });
  };

  const staffQuery = useQuery({
    queryKey: ['admin', 'staff', selectedEditionId],
    queryFn: () => staffService.listStaff(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  const form = useForm<AssignStaffForm>({
    resolver: zodResolver(assignStaffSchema),
    defaultValues: {
      staffEmail: '',
      externalAuthUid: '',
      roleCode: 'PORTFOLIO_REVIEWER',
      reason: ''
    }
  });

  const handleToggleActive = (member: StaffAssignmentRecord) => {
    const nextActive = !member.active;
    void runWithStaffStepUp(
      `${nextActive ? 'Activate' : 'Deactivate'} staff access for ${
        member.user.adminProfile?.staffEmail || member.user.email || member.userId
      }.`,
      async (token) => {
        await staffService.updateStaff(
          selectedEditionId!,
          member.userId,
          {
            active: nextActive,
            reason: `Staff ${nextActive ? 'activated' : 'deactivated'} from Organizer Portal`
          },
          token
        );
        await queryClient.invalidateQueries({ queryKey: ['admin', 'staff', selectedEditionId] });
        notify({
          title: `Staff access ${nextActive ? 'activated' : 'deactivated'}`,
          tone: 'success'
        });
      }
    );
  };

  const handleResetMfa = (member: StaffAssignmentRecord) => {
    void runWithStaffStepUp(
      `Revoke verified TOTP factors for ${
        member.user.adminProfile?.staffEmail || member.userId
      } so they can re-enroll.`,
      async (token) => {
        const res = await staffService.resetStaffMfa(
          selectedEditionId!,
          member.userId,
          'Controlled MFA re-enrollment requested by administrator',
          token
        );
        notify({
          title: 'Staff MFA reset completed',
          description: `${res.revokedFactors} factor(s) revoked.`,
          tone: 'success'
        });
      }
    );
  };

  return (
    <OrganizerAppShell section="Staff & Permissions">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · RBAC GOVERNANCE` : 'STAFF'}
        title="Staff & Permissions"
        description="Manage edition-scoped organizer roles, activation status, TOTP MFA resets, and capability assignments."
        actions={
          <PermissionGate capability="STAFF_MANAGE">
            <PrimaryButton type="button" onClick={() => setInviteOpen(true)}>
              <Plus className="h-4 w-4" />
              Assign Staff Role
            </PrimaryButton>
          </PermissionGate>
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to manage staff roles."
        />
      ) : (
        <div className="space-y-5">
          <div role="tablist" className="flex flex-wrap gap-2 border-b border-[var(--line)] pb-3">
            <button
              type="button"
              role="tab"
              aria-selected={tab === 'directory'}
              onClick={() => setTab('directory')}
              className={`rounded-xl px-4 py-2 text-xs font-semibold ${
                tab === 'directory'
                  ? 'bg-[#28192F] text-[#FFF7E8]'
                  : 'border border-[var(--line)] bg-white text-[#5E4A68]'
              }`}
            >
              Staff Directory ({staffQuery.data?.length ?? 0})
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={tab === 'matrix'}
              onClick={() => setTab('matrix')}
              className={`rounded-xl px-4 py-2 text-xs font-semibold ${
                tab === 'matrix'
                  ? 'bg-[#28192F] text-[#FFF7E8]'
                  : 'border border-[var(--line)] bg-white text-[#5E4A68]'
              }`}
            >
              Role Capability Matrix
            </button>
          </div>

          {tab === 'directory' && (
            <PanelCard title="Assigned edition staff" subtitle="All staff mutations require step-up MFA under STAFF_MANAGE.">
              {staffQuery.isLoading ? (
                <LoadingSkeleton className="h-44" />
              ) : staffQuery.error ? (
                <ErrorState error={staffQuery.error} onRetry={() => void staffQuery.refetch()} />
              ) : (staffQuery.data?.length ?? 0) === 0 ? (
                <EmptyState
                  showPalace
                  title="No edition-scoped staff assigned"
                  description="Assign reviewers, identity verifiers, finance officers, or event directors to this edition."
                />
              ) : (
                <div className="divide-y divide-[#F0ECF1]">
                  {staffQuery.data!.map((member) => {
                    const email =
                      member.user.adminProfile?.staffEmail || member.user.email || '—';
                    const name = member.user.displayName || email;
                    return (
                      <div
                        key={member.id}
                        className="flex flex-col justify-between gap-3 py-4 sm:flex-row sm:items-center"
                      >
                        <div className="flex items-center gap-3">
                          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-[#F1EBF7] text-xs font-bold text-[#6E4A97]">
                            {getInitials(name, 'ST')}
                          </span>
                          <div>
                            <div className="flex flex-wrap items-center gap-2">
                              <strong className="text-sm text-[var(--ink)]">{name}</strong>
                              <StatusBadge status={member.active ? 'ACTIVE' : 'DISABLED'} />
                              <span className="rounded-full bg-[#F7EFDF] px-2.5 py-0.5 text-[10px] font-bold text-[#8A6E3F]">
                                {member.role.name} ({member.role.code})
                              </span>
                            </div>
                            <p className="mt-0.5 mb-0 text-xs text-[var(--muted)]">
                              {email} · Scope: {member.scopeType} · Added{' '}
                              {formatIstDateTime(member.createdAt)}
                            </p>
                          </div>
                        </div>

                        <PermissionGate capability="STAFF_MANAGE">
                          <div className="flex flex-wrap gap-2">
                            <SecondaryButton
                              type="button"
                              onClick={() => handleResetMfa(member)}
                              className="px-3 py-1.5 text-[11px]"
                            >
                              <KeyRound className="h-3.5 w-3.5" />
                              Reset MFA
                            </SecondaryButton>
                            <SecondaryButton
                              type="button"
                              onClick={() => handleToggleActive(member)}
                              className="px-3 py-1.5 text-[11px]"
                            >
                              {member.active ? (
                                <>
                                  <UserX className="h-3.5 w-3.5 text-[#A24B47]" />
                                  Deactivate
                                </>
                              ) : (
                                <>
                                  <UserCheck className="h-3.5 w-3.5 text-[#438A6C]" />
                                  Activate
                                </>
                              )}
                            </SecondaryButton>
                          </div>
                        </PermissionGate>
                      </div>
                    );
                  })}
                </div>
              )}
            </PanelCard>
          )}

          {tab === 'matrix' && (
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {Object.entries(ROLE_CAPABILITY_MATRIX).map(([code, role]) => (
                <PanelCard
                  key={code}
                  title={role.label}
                  subtitle={role.description}
                  action={
                    <span className="font-mono text-[10px] font-bold text-[#7955A5]">{code}</span>
                  }
                >
                  <div className="flex flex-wrap gap-1.5">
                    {role.capabilities.map((cap) => (
                      <span
                        key={cap}
                        className="rounded-md border border-[var(--line)] bg-[#FAF7FB] px-2 py-0.5 font-mono text-[10px] text-[#4C3E54]"
                      >
                        {cap}
                      </span>
                    ))}
                  </div>
                </PanelCard>
              ))}
            </div>
          )}
        </div>
      )}

      {/* Assign Staff Modal */}
      <ModalDialog
        open={inviteOpen}
        onClose={() => setInviteOpen(false)}
        title="Assign Staff Role"
        eyebrow="STAFF_MANAGE"
        description="Creates or updates the staff profile and grants the specified role for this edition."
      >
        <form
          onSubmit={form.handleSubmit((values) => {
            setInviteOpen(false);
            void runWithStaffStepUp(
              `Assign role ${values.roleCode} to ${values.staffEmail}.`,
              async (token) => {
                await staffService.assignStaff(
                  selectedEditionId!,
                  {
                    staffEmail: values.staffEmail,
                    ...(values.externalAuthUid?.trim()
                      ? { externalAuthUid: values.externalAuthUid.trim() }
                      : {}),
                    roleCode: values.roleCode,
                    reason: values.reason
                  },
                  token
                );
                await queryClient.invalidateQueries({
                  queryKey: ['admin', 'staff', selectedEditionId]
                });
                form.reset();
                notify({ title: 'Staff role assigned', tone: 'success' });
              }
            );
          })}
          className="space-y-4"
        >
          <FormField
            label="Staff email"
            htmlFor="st-email"
            error={form.formState.errors.staffEmail?.message}
            required
          >
            <TextInput
              id="st-email"
              type="email"
              placeholder="reviewer@misskarnataka.in"
              {...form.register('staffEmail')}
            />
          </FormField>
          <FormField
            label="Firebase Auth UID (optional)"
            htmlFor="st-uid"
            hint="Leave blank to automatically look up or create the Firebase UID from the staff email."
            error={form.formState.errors.externalAuthUid?.message}
          >
            <TextInput
              id="st-uid"
              placeholder="Auto-generated if left blank"
              {...form.register('externalAuthUid')}
            />
          </FormField>
          <FormField label="Role code" htmlFor="st-role" required>
            <SelectField id="st-role" {...form.register('roleCode')}>
              {Object.entries(ROLE_CAPABILITY_MATRIX).map(([code, r]) => (
                <option key={code} value={code}>
                  {r.label} ({code})
                </option>
              ))}
            </SelectField>
          </FormField>
          <FormField
            label="Assignment reason (audited)"
            htmlFor="st-reason"
            error={form.formState.errors.reason?.message}
            required
          >
            <TextInput
              id="st-reason"
              placeholder="Assigned to Bengaluru audition portfolio panel"
              {...form.register('reason')}
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setInviteOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit">
              <ShieldCheck className="h-4 w-4" />
              Verify & Assign
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      <StepUpDialog
        open={Boolean(pendingStepUpAction)}
        scope="STAFF_MANAGE"
        title="Authorize Staff Governance Action"
        description={pendingStepUpAction?.description || ''}
        onClose={() => setPendingStepUpAction(null)}
        onVerified={async (token) => {
          if (pendingStepUpAction) {
            await pendingStepUpAction.run(token);
          }
        }}
      />
    </OrganizerAppShell>
  );
}
