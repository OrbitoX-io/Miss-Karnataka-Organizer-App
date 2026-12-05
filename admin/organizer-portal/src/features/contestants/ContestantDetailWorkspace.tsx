'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ArrowLeft,
  CheckCircle2,
  Images,
  MapPin,
  ShieldCheck,
  UserPlus
} from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { staffService } from '../../services/staff.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { ApplicationDecisionDto, AssetSlot } from '../../services/api/types';
import { formatIstDate, formatIstDateTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { AlertBanner, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput
} from '../../components/forms/FormFields';
import { SecureImageViewer } from '../../components/media/SecureImageViewer';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

type ProfileTab = 'overview' | 'connections' | 'portfolio' | 'assignments' | 'history';

const PORTFOLIO_SLOT_LABELS: Record<AssetSlot, string> = {
  CLOSE_UP: 'Close-Up Portrait',
  MID_LENGTH: 'Mid-Length Shot',
  FULL_LENGTH: 'Full-Length Silhouette',
  NO_MAKEUP: 'No Make-Up Natural',
  IDENTITY_DOCUMENT: 'Identity Document'
};

export function ContestantDetailWorkspace({ applicationId }: { applicationId: string }) {
  const { selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [tab, setTab] = useState<ProfileTab>('overview');
  const [assignModalOpen, setAssignModalOpen] = useState(false);
  const [decisionModalOpen, setDecisionModalOpen] = useState(false);

  const [assigneeUserId, setAssigneeUserId] = useState('');
  const [showManualAssigneeId, setShowManualAssigneeId] = useState(false);
  const [assignmentType, setAssignmentType] = useState<'PORTFOLIO_REVIEW' | 'IDENTITY_VERIFICATION'>('PORTFOLIO_REVIEW');

  const [decisionOutcome, setDecisionOutcome] = useState<ApplicationDecisionDto['outcome']>('IN_REVIEW');
  const [decisionReason, setDecisionReason] = useState('');
  const [decisionNotes, setDecisionNotes] = useState('');

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, applicationId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, applicationId),
    enabled: Boolean(selectedEditionId && applicationId)
  });

  const staffQuery = useQuery({
    queryKey: ['admin', 'staff', selectedEditionId],
    queryFn: () => staffService.listStaff(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && (assignModalOpen || tab === 'assignments'),
    retry: false
  });

  const assignMutation = useMutation({
    mutationFn: () =>
      applicationsService.assignReviewer(selectedEditionId!, applicationId, {
        assigneeUserId: assigneeUserId.trim(),
        assignmentType
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({
        queryKey: ['admin', 'application-detail', selectedEditionId, applicationId]
      });
      setAssignModalOpen(false);
      notify({ title: 'Reviewer assigned', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Assignment failed', description: getErrorMessage(err), tone: 'error' })
  });

  const decisionMutation = useMutation({
    mutationFn: () =>
      applicationsService.decideApplicationReview(selectedEditionId!, applicationId, {
        outcome: decisionOutcome,
        reasonCode: decisionReason.trim() || undefined,
        notes: decisionNotes.trim() || undefined
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({
        queryKey: ['admin', 'application-detail', selectedEditionId, applicationId]
      });
      setDecisionModalOpen(false);
      notify({ title: `Application marked ${decisionOutcome}`, tone: 'success' });
    },
    onError: (err) => notify({ title: 'Decision failed', description: getErrorMessage(err), tone: 'error' })
  });

  const app = detailQuery.data;
  const portfolioAssets = app?.assets.filter((a) => a.slot !== 'IDENTITY_DOCUMENT') ?? [];

  return (
    <OrganizerAppShell
      section="Contestants"
      detail={app?.contestantCode || applicationId.slice(0, 8)}
    >
      <PageHeader
        eyebrow={`CONTESTANT PROFILE · ${app?.contestantCode || applicationId.slice(0, 8)}`}
        title={app?.fullName || 'Contestant Application'}
        description={
          app
            ? `Submitted ${formatIstDateTime(app.submittedAt || app.createdAt)} · Review state: ${app.reviewState}`
            : 'Loading applicant record…'
        }
        actions={
          <>
            <Link href="/applications" className="no-underline">
              <SecondaryButton type="button">
                <ArrowLeft className="h-3.5 w-3.5" />
                Back to Roster
              </SecondaryButton>
            </Link>
            <PermissionGate capability="REVIEW_ASSIGN">
              <SecondaryButton
                type="button"
                onClick={() => {
                  setShowManualAssigneeId(false);
                  setAssignModalOpen(true);
                }}
              >
                <UserPlus className="h-3.5 w-3.5" />
                Assign Reviewer
              </SecondaryButton>
            </PermissionGate>
            <PermissionGate capability="APPLICATION_DECIDE">
              <PrimaryButton type="button" onClick={() => setDecisionModalOpen(true)}>
                <CheckCircle2 className="h-3.5 w-3.5" />
                Overall Decision
              </PrimaryButton>
            </PermissionGate>
          </>
        }
      />

      {!selectedEditionId ? (
        <AlertBanner tone="warning" title="No edition selected">
          Select a pageant edition from the top bar to inspect this contestant.
        </AlertBanner>
      ) : detailQuery.isLoading ? (
        <LoadingSkeleton className="h-72" />
      ) : detailQuery.error ? (
        <ErrorState error={detailQuery.error} onRetry={() => void detailQuery.refetch()} />
      ) : !app ? null : (
        <div className="space-y-5">
          {app.legalHold && (
            <AlertBanner tone="danger" title="Active Legal Hold">
              Reason: {app.legalHoldReason || 'Compliance hold active'}. Erasure requests are blocked
              while legal hold remains enabled.
            </AlertBanner>
          )}

          {/* Profile header summary card */}
          <PanelCard>
            <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
              <div className="flex items-center gap-4">
                <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-base font-bold text-[#F2DFB8]">
                  {getInitials(app.fullName, 'MK')}
                </div>
                <div>
                  <h2 className="font-editorial m-0 text-2xl font-semibold text-[var(--ink)]">
                    {app.fullName || 'Unnamed Contestant'}
                  </h2>
                  <p className="mt-0.5 text-xs text-[var(--muted)]">
                    Code: <strong className="font-mono text-[var(--ink)]">{app.contestantCode || 'Pending payment'}</strong>
                    {app.preferredDisplayName ? ` · Stage name: ${app.preferredDisplayName}` : ''}
                    {app.instagramHandle ? ` · @${app.instagramHandle.replace(/^@/, '')}` : ''}
                  </p>
                </div>
              </div>
              <div className="flex flex-wrap gap-2">
                <StatusBadge status={app.applicationState} />
                <StatusBadge status={app.reviewState} />
                <StatusBadge status={app.identityVerificationState} />
                {app.currentSelectionResult && <StatusBadge status={app.currentSelectionResult} />}
              </div>
            </div>
          </PanelCard>

          {/* Structured profile tabs */}
          <div role="tablist" className="flex flex-wrap gap-2 border-b border-[var(--line)] pb-3">
            {(
              [
                ['overview', 'Personal Overview'],
                ['connections', 'Karnataka Connections'],
                ['portfolio', 'Portfolio (4 Slots)'],
                ['assignments', 'Review Assignments & ID'],
                ['history', 'Review & Decision History']
              ] as Array<[ProfileTab, string]>
            ).map(([key, label]) => (
              <button
                key={key}
                type="button"
                role="tab"
                aria-selected={tab === key}
                onClick={() => setTab(key)}
                className={`rounded-xl px-4 py-2 text-xs font-semibold transition-colors ${
                  tab === key
                    ? 'bg-[#28192F] text-[#FFF7E8]'
                    : 'border border-[var(--line)] bg-white text-[#5E4A68] hover:bg-[#FAF7FB]'
                }`}
              >
                {label}
              </button>
            ))}
          </div>

          {tab === 'overview' && (
            <ResponsiveGrid cols={2}>
              <PanelCard title="Applicant particulars">
                <dl className="grid grid-cols-2 gap-3 text-xs">
                  <div>
                    <dt className="text-[var(--muted)]">Date of birth</dt>
                    <dd className="m-0 mt-1 font-semibold">{formatIstDate(app.dateOfBirth)}</dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Height</dt>
                    <dd className="m-0 mt-1 font-semibold">
                      {app.heightCm ? `${app.heightCm} cm` : '—'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Eligibility check</dt>
                    <dd className="m-0 mt-1">
                      <StatusBadge status={app.eligibilityState} />
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Final outcome</dt>
                    <dd className="m-0 mt-1">
                      <StatusBadge status={app.finalOutcome || 'NONE'} />
                    </dd>
                  </div>
                </dl>
              </PanelCard>

              <PanelCard title="Operational shortcuts">
                <div className="space-y-2.5">
                  <Link href={`/portfolio-review?applicationId=${app.id}`} className="block no-underline">
                    <SecondaryButton type="button" className="w-full justify-between">
                      <span className="inline-flex items-center gap-2">
                        <Images className="h-4 w-4 text-[#7955A5]" />
                        Open in Portfolio Review Workspace
                      </span>
                      <span>→</span>
                    </SecondaryButton>
                  </Link>
                  <Link href={`/identity-verification?applicationId=${app.id}`} className="block no-underline">
                    <SecondaryButton type="button" className="w-full justify-between">
                      <span className="inline-flex items-center gap-2">
                        <ShieldCheck className="h-4 w-4 text-[#438A6C]" />
                        Open in Identity Verification Workspace
                      </span>
                      <span>→</span>
                    </SecondaryButton>
                  </Link>
                </div>
              </PanelCard>
            </ResponsiveGrid>
          )}

          {tab === 'connections' && (
            <PanelCard title="Karnataka domicile & district ties">
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
                {[
                  { label: 'Birth district', value: app.birthDistrict?.name || 'Not specified' },
                  { label: 'Native district', value: app.nativeDistrict?.name || 'Not specified' },
                  { label: 'Current district', value: app.currentDistrict?.name || 'Not specified' }
                ].map((d) => (
                  <div
                    key={d.label}
                    className="flex items-start gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4"
                  >
                    <MapPin className="mt-0.5 h-4 w-4 shrink-0 text-[#7955A5]" />
                    <div>
                      <p className="m-0 text-[11px] text-[var(--muted)]">{d.label}</p>
                      <p className="m-0 mt-1 text-sm font-semibold text-[var(--ink)]">{d.value}</p>
                    </div>
                  </div>
                ))}
              </div>
              {app.outsideKarnatakaNote && (
                <div className="mt-4 rounded-xl border border-[var(--line)] bg-white p-4 text-xs">
                  <strong className="text-[var(--ink)]">Outside Karnataka note:</strong>
                  <p className="mt-1 mb-0 text-[var(--muted)]">{app.outsideKarnatakaNote}</p>
                </div>
              )}
            </PanelCard>
          )}

          {tab === 'portfolio' && (
            <PanelCard
              title="Portfolio photographs"
              subtitle="Decrypted thumbnails streamed on demand with single-use authorized tickets."
              action={
                <Link href={`/portfolio-review?applicationId=${app.id}`} className="no-underline">
                  <PrimaryButton type="button">Review Photos →</PrimaryButton>
                </Link>
              }
            >
              {portfolioAssets.length === 0 ? (
                <p className="m-0 text-xs text-[var(--muted)]">
                  No portfolio assets uploaded yet.
                </p>
              ) : (
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
                  {portfolioAssets.map((asset) => (
                    <div
                      key={asset.id}
                      className="space-y-2.5 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3"
                    >
                      <SecureImageViewer
                        assetId={asset.id}
                        alt={PORTFOLIO_SLOT_LABELS[asset.slot]}
                        variant="preview"
                        purpose="CONTESTANT_PROFILE_PREVIEW"
                      />
                      <div className="flex items-center justify-between gap-2">
                        <span className="text-xs font-semibold text-[var(--ink)]">
                          {PORTFOLIO_SLOT_LABELS[asset.slot]}
                        </span>
                        <StatusBadge status={asset.reviewState} />
                      </div>
                      {asset.reviewFeedback && (
                        <p className="m-0 text-[11px] text-[#946A2C]">
                          Feedback: {asset.reviewFeedback}
                        </p>
                      )}
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          )}

          {tab === 'assignments' && (
            <ResponsiveGrid cols={2}>
              <PanelCard title="Active reviewer & verifier assignments">
                {app.reviewAssignments.length === 0 ? (
                  <p className="m-0 text-xs text-[var(--muted)]">
                    No reviewers assigned yet. Use &ldquo;Assign Reviewer&rdquo; above to assign
                    portfolio or identity officers.
                  </p>
                ) : (
                  <div className="space-y-2.5">
                    {app.reviewAssignments.map((a) => {
                      const matchedStaff = staffQuery.data?.find(
                        (s) => s.userId === a.assigneeUserId
                      );
                      const assigneeDisplay =
                        matchedStaff?.user.displayName ||
                        matchedStaff?.user.adminProfile?.staffEmail ||
                        `Officer ${a.assigneeUserId.slice(0, 8)}`;
                      return (
                        <div
                          key={a.id}
                          className="flex items-center justify-between rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs"
                        >
                          <div>
                            <p className="m-0 font-semibold text-[var(--ink)]">
                              {a.assignmentType.replace('_', ' ')}
                            </p>
                            <p
                              className="mt-0.5 text-[11px] text-[var(--muted)]"
                              title={a.assigneeUserId}
                            >
                              Assignee: <strong className="text-[var(--ink)]">{assigneeDisplay}</strong>
                              {matchedStaff ? ` · ${matchedStaff.role.name}` : ''}
                            </p>
                          </div>
                          <span className="text-[11px] text-[var(--muted)]">
                            {formatIstDateTime(a.assignedAt)}
                          </span>
                        </div>
                      );
                    })}
                  </div>
                )}
              </PanelCard>

              <PanelCard
                title="Identity document protection"
                subtitle="Identity proof is isolated from general portfolio previews."
              >
                <div className="space-y-3 text-xs">
                  <div className="flex items-center justify-between">
                    <span className="text-[var(--muted)]">Verification state</span>
                    <StatusBadge status={app.identityVerificationState} />
                  </div>
                  <p className="m-0 leading-relaxed text-[var(--muted)]">
                    Viewing or deciding identity documents requires explicit{' '}
                    <code>IDENTITY_DOCUMENT_READ</code> / <code>IDENTITY_VERIFY</code> capabilities
                    and a fresh TOTP step-up verification in the Identity Verification workspace.
                  </p>
                  <Link href={`/identity-verification?applicationId=${app.id}`} className="inline-block no-underline">
                    <PrimaryButton type="button">
                      <ShieldCheck className="h-3.5 w-3.5" />
                      Open Identity Workspace
                    </PrimaryButton>
                  </Link>
                </div>
              </PanelCard>
            </ResponsiveGrid>
          )}

          {tab === 'history' && (
            <PanelCard title="Review & decision audit log">
              {app.reviews.length === 0 ? (
                <p className="m-0 text-xs text-[var(--muted)]">No review decisions recorded yet.</p>
              ) : (
                <div className="divide-y divide-[#F0ECF1]">
                  {app.reviews.map((rev) => (
                    <div key={rev.id} className="flex flex-wrap items-start justify-between gap-2 py-3 text-xs">
                      <div>
                        <p className="m-0 font-semibold text-[var(--ink)]">
                          {rev.scope} → {rev.outcome}
                        </p>
                        {rev.notes && <p className="mt-0.5 mb-0 text-[var(--muted)]">{rev.notes}</p>}
                        {rev.reasonCode && (
                          <p className="mt-0.5 mb-0 font-mono text-[10px] text-[#8A6E3F]">
                            Reason code: {rev.reasonCode}
                          </p>
                        )}
                      </div>
                      <span className="text-[11px] text-[var(--muted)]">
                        {formatIstDateTime(rev.createdAt)}
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          )}
        </div>
      )}

      {/* Assign Reviewer Modal */}
      <ModalDialog
        open={assignModalOpen}
        onClose={() => setAssignModalOpen(false)}
        title="Assign Reviewer or Verifier"
        eyebrow="WORKLOAD ASSIGNMENT"
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            assignMutation.mutate();
          }}
          className="space-y-4"
        >
          <FormField label="Assignment type" htmlFor="assign-type">
            <SelectField
              id="assign-type"
              value={assignmentType}
              onChange={(e) =>
                setAssignmentType(e.target.value as 'PORTFOLIO_REVIEW' | 'IDENTITY_VERIFICATION')
              }
            >
              <option value="PORTFOLIO_REVIEW">Portfolio Review</option>
              <option value="IDENTITY_VERIFICATION">Identity Verification</option>
            </SelectField>
          </FormField>

          {staffQuery.data && staffQuery.data.some((s) => s.active) ? (
            <FormField label="Select staff member" htmlFor="assign-staff-select" required>
              <SelectField
                id="assign-staff-select"
                value={assigneeUserId}
                onChange={(e) => setAssigneeUserId(e.target.value)}
                required={!showManualAssigneeId}
              >
                <option value="">Choose staff member…</option>
                {staffQuery.data
                  .filter((s) => s.active)
                  .map((s) => (
                    <option key={s.id} value={s.userId}>
                      {s.user.displayName || s.user.adminProfile?.staffEmail || s.userId.slice(0, 8)} — {s.role.name}
                    </option>
                  ))}
              </SelectField>
            </FormField>
          ) : (
            <AlertBanner tone="info" title="No active staff members loaded for this edition">
              Add reviewers or verifiers in{' '}
              <Link href="/staff" className="font-semibold underline">
                Team &amp; Roles
              </Link>{' '}
              to assign them by name.
            </AlertBanner>
          )}

          <div>
            <button
              type="button"
              onClick={() => setShowManualAssigneeId((v) => !v)}
              className="text-[11px] font-semibold text-[#7955A5] underline-offset-2 hover:underline"
            >
              {showManualAssigneeId
                ? 'Hide manual staff ID override'
                : 'Or enter staff User ID manually'}
            </button>
            {showManualAssigneeId && (
              <div className="mt-2">
                <FormField label="Staff User ID (advanced)" htmlFor="assign-uuid" required>
                  <TextInput
                    id="assign-uuid"
                    required
                    placeholder="Staff user UUID"
                    value={assigneeUserId}
                    onChange={(e) => setAssigneeUserId(e.target.value)}
                  />
                </FormField>
              </div>
            )}
          </div>

          <FormActions>
            <SecondaryButton type="button" onClick={() => setAssignModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={assignMutation.isPending || !assigneeUserId.trim()}>
              {assignMutation.isPending ? 'Assigning…' : 'Assign Officer'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Overall Application Decision Modal */}
      <ModalDialog
        open={decisionModalOpen}
        onClose={() => setDecisionModalOpen(false)}
        title="Overall Application Review Decision"
        eyebrow="APPLICATION_DECIDE"
        description="Marking an application VERIFIED requires identity verification and all 4 portfolio slots to be approved first."
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            decisionMutation.mutate();
          }}
          className="space-y-4"
        >
          <FormField label="Decision outcome" htmlFor="dec-outcome">
            <SelectField
              id="dec-outcome"
              value={decisionOutcome}
              onChange={(e) =>
                setDecisionOutcome(e.target.value as ApplicationDecisionDto['outcome'])
              }
            >
              <option value="IN_REVIEW">IN_REVIEW</option>
              <option value="ACTION_REQUIRED">ACTION_REQUIRED</option>
              <option value="VERIFIED">VERIFIED</option>
              <option value="NOT_APPROVED">NOT_APPROVED</option>
            </SelectField>
          </FormField>
          <FormField label="Reason code (optional)" htmlFor="dec-reason">
            <TextInput
              id="dec-reason"
              placeholder="e.g. ALL_CHECKS_PASSED"
              value={decisionReason}
              onChange={(e) => setDecisionReason(e.target.value)}
            />
          </FormField>
          <FormField label="Review notes (optional)" htmlFor="dec-notes">
            <TextAreaField
              id="dec-notes"
              placeholder="Internal notes for audit trail…"
              value={decisionNotes}
              onChange={(e) => setDecisionNotes(e.target.value)}
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setDecisionModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={decisionMutation.isPending}>
              {decisionMutation.isPending ? 'Recording…' : 'Submit Decision'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
