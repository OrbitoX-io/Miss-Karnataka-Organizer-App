'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useMutation, useQuery } from '@tanstack/react-query';
import {
  ArrowUpRight,
  LifeBuoy,
  Mail,
  Phone,
  PlusCircle,
  Search,
  ShieldCheck,
  UserCheck,
} from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { editionsService } from '../../services/editions.service';
import {
  helpCentreService,
  type HelpCentreContestantItem,
} from '../../services/help-centre.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { formatIstDateTime, formatRelativeTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, TableSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { KycStatusBadge } from '../../components/kyc/KycStatusBadge';
import {
  DateField,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

export function HelpCentreWorkspace() {
  const router = useRouter();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();

  const [search, setSearch] = useState('');
  const [debouncedSearch, setDebouncedSearch] = useState('');
  const [startTarget, setStartTarget] = useState<HelpCentreContestantItem | null>(null);
  const [dob, setDob] = useState('2002-05-15');
  const [heightCm, setHeightCm] = useState('168');
  const [karnatakaConnection, setKarnatakaConnection] = useState<
    'BIRTH' | 'NATIVE' | 'RESIDENCE' | 'DOMICILE_EVIDENCE' | 'NONE'
  >('RESIDENCE');
  const [selectedDeclarations, setSelectedDeclarations] = useState<string[]>([]);
  const [startReason, setStartReason] = useState('');

  useEffect(() => {
    const timer = window.setTimeout(() => setDebouncedSearch(search), 300);
    return () => window.clearTimeout(timer);
  }, [search]);

  const contestantsQuery = useQuery({
    queryKey: ['admin', 'help-centre', 'contestants', selectedEditionId, debouncedSearch],
    queryFn: () => helpCentreService.searchContestants(selectedEditionId!, debouncedSearch, 30),
    enabled: Boolean(selectedEditionId),
    staleTime: 15_000,
  });

  const rulesQuery = useQuery({
    queryKey: ['public', 'eligibility-rules', selectedEditionId],
    queryFn: () => editionsService.getPublishedEligibilityRules(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
    staleTime: 60_000,
  });

  useEffect(() => {
    if (!startTarget) return;
    const reqDecls = rulesQuery.data?.requiredDeclarations ?? [];
    setSelectedDeclarations(reqDecls);
    setStartReason('');
  }, [startTarget, rulesQuery.data]);

  const startAppMutation = useMutation({
    mutationFn: () =>
      helpCentreService.startOrResumeApplication(selectedEditionId!, startTarget!.userId, {
        dateOfBirth: dob,
        heightCm: Number(heightCm),
        karnatakaConnection,
        declarations: selectedDeclarations,
        reason: startReason.trim(),
      }),
    onSuccess: (created) => {
      setStartTarget(null);
      notify({
        title: 'Application draft ready',
        description: 'Opening contestant profile so you can upload photos, KYC, and fill forms.',
        tone: 'success',
      });
      router.push(`/contestants/${created.id}`);
    },
    onError: (err) => {
      notify({
        title: 'Could not start application',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const items = contestantsQuery.data?.items ?? [];

  return (
    <OrganizerAppShell section="Help Centre" detail={selectedEdition?.title}>
      <PageHeader
        eyebrow="CONTESTANT SUPPORT & ASSISTED ONBOARDING"
        title="Help Centre"
        description="Look up any registered contestant (including users who have not started an application yet) to help fill their form, upload portfolio photos, update KYC, and submit."
      />

      {!selectedEditionId ? (
        <EmptyState
          title="Select a pageant edition"
          description="Choose an edition from the top bar to assist contestants."
        />
      ) : (
        <PanelCard
          title="Find Contestant to Assist"
          subtitle="Search by full name, contestant code, email address, or phone number."
          action={
            <div className="relative w-full sm:w-80">
              <Search
                className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-[var(--muted)]"
                aria-hidden="true"
              />
              <TextInput
                aria-label="Search contestants by name, email, phone, or code"
                placeholder="Search name, phone, email, or MK code…"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="pl-9"
              />
            </div>
          }
        >
          {contestantsQuery.isLoading ? (
            <TableSkeleton rows={5} columns={4} />
          ) : contestantsQuery.error ? (
            <ErrorState
              title="Unable to load contestants"
              error={contestantsQuery.error}
              onRetry={() => void contestantsQuery.refetch()}
            />
          ) : items.length === 0 ? (
            <EmptyState
              title="No matching contestants found"
              description="Try searching with a different phone number, email, name, or contestant code."
            />
          ) : (
            <div className="divide-y divide-[var(--line)]">
              {items.map((item) => {
                const app = item.application;
                const displayName =
                  app?.fullName || item.displayName || item.email || item.phoneNumber || 'Contestant';
                return (
                  <div
                    key={item.userId}
                    className="flex flex-col justify-between gap-4 py-4 sm:flex-row sm:items-center"
                  >
                    <div className="flex min-w-0 items-start gap-3">
                      <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-[#EFE7FA] text-xs font-bold text-[#5E3E82]">
                        {getInitials(displayName, 'MK')}
                      </span>
                      <div className="min-w-0 space-y-1 text-xs">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="font-semibold text-[var(--ink)]">{displayName}</span>
                          {app?.contestantCode && (
                            <span className="rounded-md bg-[#F4EFFB] px-1.5 py-0.5 font-mono text-[11px] font-bold text-[#6F49B7]">
                              {app.contestantCode}
                            </span>
                          )}
                          {app ? (
                            <StatusBadge status={app.applicationState} />
                          ) : (
                            <span className="rounded-full border border-[#ECDABA] bg-[#FFF8EB] px-2.5 py-0.5 text-[10.5px] font-semibold text-[#7A5923]">
                              Account only · No application
                            </span>
                          )}
                        </div>

                        <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] text-[var(--muted)]">
                          {item.phoneNumber && (
                            <span className="inline-flex items-center gap-1">
                              <Phone className="h-3 w-3" />
                              {item.phoneNumber}
                            </span>
                          )}
                          {item.email && (
                            <span className="inline-flex items-center gap-1">
                              <Mail className="h-3 w-3" />
                              {item.email}
                            </span>
                          )}
                          {item.telemetry.lastSeenAt && (
                            <span>
                              Last online {formatRelativeTime(item.telemetry.lastSeenAt)}
                              {item.telemetry.lastLocation
                                ? ` · ${item.telemetry.lastLocation}`
                                : item.telemetry.lastIpAddress
                                  ? ` · ${item.telemetry.lastIpAddress}`
                                  : ''}
                            </span>
                          )}
                        </div>

                        <div className="flex flex-wrap items-center gap-2 pt-0.5 text-[11px]">
                          <span className="inline-flex items-center gap-1 text-[var(--muted)]">
                            <ShieldCheck className="h-3 w-3 text-[#6E4A97]" />
                            Profile KYC:
                          </span>
                          <KycStatusBadge
                            status={
                              (app?.kycStatus || item.profileKyc.kycStatus || 'NOT_STARTED') as
                                | 'NOT_STARTED'
                                | 'INCOMPLETE'
                                | 'PENDING_REVIEW'
                                | 'UNDER_REVIEW'
                                | 'VERIFIED'
                                | 'REUPLOAD_REQUESTED'
                                | 'REJECTED'
                            }
                          />
                          {app && (
                            <span className="text-[var(--muted)]">
                              · Photos: <strong>{app.uploadedPortfolioCount}/4</strong> · Form:{' '}
                              <strong>{app.profileComplete ? 'Complete' : 'Incomplete'}</strong>
                            </span>
                          )}
                        </div>
                      </div>
                    </div>

                    <div className="flex shrink-0 flex-wrap items-center gap-2">
                      {app ? (
                        <Link href={`/contestants/${app.id}`} className="no-underline">
                          <PrimaryButton type="button">
                            <LifeBuoy className="h-4 w-4" />
                            Assist Contestant
                            <ArrowUpRight className="h-3.5 w-3.5" />
                          </PrimaryButton>
                        </Link>
                      ) : (
                        <PermissionGate
                          capability="APPLICATION_DECIDE"
                          fallback={
                            <span className="text-[11px] text-[var(--muted)]">
                              Needs APPLICATION_DECIDE to start draft
                            </span>
                          }
                        >
                          <PrimaryButton
                            type="button"
                            onClick={() => setStartTarget(item)}
                          >
                            <PlusCircle className="h-4 w-4" />
                            Start Application
                          </PrimaryButton>
                        </PermissionGate>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </PanelCard>
      )}

      <ModalDialog
        open={Boolean(startTarget)}
        onClose={() => setStartTarget(null)}
        title="Start Application on Behalf of Contestant"
        eyebrow="HELP CENTRE ASSIST"
        description={
          startTarget
            ? `Creates or resumes an application draft for ${startTarget.displayName || startTarget.email || startTarget.phoneNumber || 'this contestant'} in ${selectedEdition?.title || 'the active edition'}.`
            : undefined
        }
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            startAppMutation.mutate();
          }}
          className="space-y-4"
        >
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Date of birth" htmlFor="hc-start-dob" required>
              <DateField
                id="hc-start-dob"
                type="date"
                required
                value={dob}
                onChange={(e) => setDob(e.target.value)}
              />
            </FormField>
            <FormField label="Height (cm)" htmlFor="hc-start-height" required>
              <TextInput
                id="hc-start-height"
                type="number"
                min={120}
                max={230}
                required
                value={heightCm}
                onChange={(e) => setHeightCm(e.target.value)}
              />
            </FormField>
          </div>

          <FormField label="Karnataka connection" htmlFor="hc-start-ka" required>
            <SelectField
              id="hc-start-ka"
              value={karnatakaConnection}
              onChange={(e) =>
                setKarnatakaConnection(
                  e.target.value as
                    | 'BIRTH'
                    | 'NATIVE'
                    | 'RESIDENCE'
                    | 'DOMICILE_EVIDENCE'
                    | 'NONE',
                )
              }
            >
              <option value="BIRTH">Born in Karnataka</option>
              <option value="NATIVE">Native of Karnataka</option>
              <option value="RESIDENCE">Resident in Karnataka</option>
              <option value="DOMICILE_EVIDENCE">Domicile evidence</option>
              <option value="NONE">Outside Karnataka (manual review)</option>
            </SelectField>
          </FormField>

          {(rulesQuery.data?.requiredDeclarations ?? []).length > 0 && (
            <div className="space-y-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3 text-xs">
              <p className="m-0 flex items-center gap-1.5 font-semibold text-[var(--ink)]">
                <UserCheck className="h-3.5 w-3.5 text-[#6E4A97]" />
                Confirmed declarations
              </p>
              {(rulesQuery.data?.requiredDeclarations ?? []).map((code) => {
                const checked = selectedDeclarations.includes(code);
                return (
                  <label key={code} className="flex cursor-pointer items-center gap-2 text-[11px]">
                    <input
                      type="checkbox"
                      checked={checked}
                      onChange={(e) =>
                        setSelectedDeclarations((prev) =>
                          e.target.checked
                            ? Array.from(new Set([...prev, code]))
                            : prev.filter((item) => item !== code),
                        )
                      }
                      className="h-3.5 w-3.5 accent-[#6E4A97]"
                    />
                    <span className="font-mono">{code}</span>
                  </label>
                );
              })}
            </div>
          )}

          <FormField
            label="Help Centre support reason"
            htmlFor="hc-start-reason"
            hint="Recorded in the immutable audit log (minimum 5 characters)."
            required
          >
            <TextAreaField
              id="hc-start-reason"
              rows={2}
              required
              minLength={5}
              maxLength={300}
              placeholder="e.g. Support ticket #412: contestant unable to submit eligibility step on older device."
              value={startReason}
              onChange={(e) => setStartReason(e.target.value)}
            />
          </FormField>

          {startTarget?.createdAt && (
            <p className="m-0 text-[11px] text-[var(--muted)]">
              Account created {formatIstDateTime(startTarget.createdAt)}
            </p>
          )}

          <FormActions>
            <SecondaryButton type="button" onClick={() => setStartTarget(null)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton
              type="submit"
              disabled={
                startAppMutation.isPending ||
                startReason.trim().length < 5 ||
                selectedDeclarations.length === 0
              }
            >
              {startAppMutation.isPending ? 'Creating Draft…' : 'Create Draft & Open'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
