'use client';

import React, { Suspense, useEffect, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { CheckCircle2, Eye, Lock, ShieldCheck } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { applicationsService } from '../../services/applications.service';
import { identityService } from '../../services/identity.service';
import { portfolioService } from '../../services/portfolio.service';
import type { IdentityVerificationDto } from '../../services/api/types';
import { formatIstDate, formatIstDateTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { StepUpDialog, type StepUpScope } from '../../components/dialogs/StepUpDialog';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton
} from '../../components/feedback/States';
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
import { PageHeader } from '../../components/shell/PageLayout';

function IdentityVerificationInner() {
  const searchParams = useSearchParams();
  const initialAppId = searchParams.get('applicationId');
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [selectedAppId, setSelectedAppId] = useState<string | null>(initialAppId);
  const [accessPurpose, setAccessPurpose] = useState('Official identity verification check');
  const [issuedTicket, setIssuedTicket] = useState<{
    applicationId: string;
    assetId: string;
    ticket: string;
  } | null>(null);

  const [outcome, setOutcome] = useState<IdentityVerificationDto['outcome']>('VERIFIED');
  const [idDocumentType, setIdDocumentType] = useState('AADHAAR');
  const [maskedIdNumber, setMaskedIdNumber] = useState('');
  const [notes, setNotes] = useState('');

  const [stepUpState, setStepUpState] = useState<{
    open: boolean;
    scope: StepUpScope;
    description: string;
    onVerified: (token: string) => Promise<void>;
  } | null>(null);

  const queueQuery = useQuery({
    queryKey: ['admin', 'review-queue', selectedEditionId, 'identity'],
    queryFn: () => portfolioService.getReviewQueue(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  const fallbackAppsQuery = useQuery({
    queryKey: ['admin', 'applications', selectedEditionId, 'identity-fallback'],
    queryFn: () => applicationsService.listApplications(selectedEditionId!, { limit: 25 }),
    enabled: Boolean(selectedEditionId)
  });

  const idQueue = (queueQuery.data ?? []).filter(
    (q) => q.assignmentType === 'IDENTITY_VERIFICATION' && q.application
  );

  const queueList =
    idQueue.length > 0
      ? idQueue.map((q) => ({
          id: q.application!.id,
          fullName: q.application!.fullName,
          contestantCode: q.application!.contestantCode,
          identityVerificationState: q.application!.identityVerificationState
        }))
      : (fallbackAppsQuery.data?.items ?? [])
          .filter((a) => a.applicationState === 'SUBMITTED')
          .map((a) => ({
            id: a.id,
            fullName: a.fullName,
            contestantCode: a.contestantCode,
            identityVerificationState: a.identityVerificationState
          }));

  useEffect(() => {
    if (initialAppId) {
      setSelectedAppId(initialAppId);
      return;
    }
    if (!selectedAppId && queueList.length > 0) {
      setSelectedAppId(queueList[0].id);
    }
  }, [initialAppId, selectedAppId, queueList]);

  useEffect(() => {
    // Clear ephemeral ticket whenever switching contestant
    setIssuedTicket(null);
  }, [selectedAppId]);

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, selectedAppId!),
    enabled: Boolean(selectedEditionId && selectedAppId)
  });

  const detail = detailQuery.data;
  const activeTicket =
    issuedTicket && issuedTicket.applicationId === selectedAppId ? issuedTicket : null;

  return (
    <OrganizerAppShell section="Identity Verification">
      <PageHeader
        eyebrow="RESTRICTED PII VAULT · STEP-UP PROTECTED"
        title="Identity Verification"
        description={
          selectedEdition
            ? `Audited identity verification queue for ${selectedEdition.title}. Accessing or deciding ID proof requires TOTP step-up verification.`
            : 'Select an edition to review contestant identity verification.'
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to view pending identity verifications."
        />
      ) : (
        <div className="grid grid-cols-1 gap-5 xl:grid-cols-[290px_minmax(0,1fr)]">
          {/* Queue */}
          <PanelCard
            title="Identity queue"
            subtitle={`${queueList.length} applicants`}
            noPadding
          >
            {queueQuery.isLoading && fallbackAppsQuery.isLoading ? (
              <div className="space-y-2 p-4">
                <LoadingSkeleton className="h-12" />
                <LoadingSkeleton className="h-12" />
              </div>
            ) : queueList.length === 0 ? (
              <div className="p-5 text-xs text-[var(--muted)]">
                No identity verification records in this edition.
              </div>
            ) : (
              <div className="max-h-[680px] divide-y divide-[#F0ECF1] overflow-y-auto">
                {queueList.map((item) => {
                  const active = item.id === selectedAppId;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => setSelectedAppId(item.id)}
                      className={`flex w-full items-center justify-between gap-2.5 px-4 py-3 text-left transition-colors ${
                        active ? 'bg-[#F1EBF7]' : 'bg-white hover:bg-[#FAF7FB]'
                      }`}
                    >
                      <div className="flex min-w-0 items-center gap-2.5">
                        <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-[10px] font-bold text-[#F2DFB8]">
                          {getInitials(item.fullName, 'MK')}
                        </span>
                        <div className="min-w-0">
                          <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">
                            {item.fullName || 'Unnamed'}
                          </p>
                          <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
                            {item.contestantCode || item.id.slice(0, 8)}
                          </p>
                        </div>
                      </div>
                      <StatusBadge status={item.identityVerificationState} />
                    </button>
                  );
                })}
              </div>
            )}
          </PanelCard>

          {/* Identity Inspection & Verification */}
          <div className="space-y-5">
            {!selectedAppId ? (
              <EmptyState
                showPalace
                title="No applicant selected"
                description="Choose an applicant from the queue to inspect their encrypted identity document."
              />
            ) : detailQuery.isLoading ? (
              <LoadingSkeleton className="h-80" />
            ) : detailQuery.error ? (
              <ErrorState error={detailQuery.error} onRetry={() => void detailQuery.refetch()} />
            ) : !detail ? null : (
              <>
                <AlertBanner tone="warning" title="Audited Identity Document Access">
                  Every document decryption ticket is recorded in <code>AssetAccessLog</code> with
                  your staff ID, purpose, and request ID. Identity documents are never cached in
                  browser storage.
                </AlertBanner>

                <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1.1fr_1fr]">
                  {/* Left: Document Decryption Viewer */}
                  <PanelCard
                    title="Encrypted identity document"
                    subtitle="Streamed using a single-use signed ticket after IDENTITY_ACCESS step-up."
                    action={<StatusBadge status={detail.identityVerificationState} />}
                  >
                    {activeTicket ? (
                      <div className="space-y-3">
                        <SecureImageViewer
                          assetId={activeTicket.assetId}
                          alt="Decrypted identity document"
                          variant="original"
                          preIssuedTicket={activeTicket.ticket}
                          className="aspect-[4/3] w-full"
                        />
                        <div className="flex items-center justify-between text-[11px] text-[var(--muted)]">
                          <span>Single-use access ticket consumed.</span>
                          <button
                            type="button"
                            onClick={() => setIssuedTicket(null)}
                            className="font-semibold text-[#7955A5] hover:underline"
                          >
                            Clear preview
                          </button>
                        </div>
                      </div>
                    ) : (
                      <div className="space-y-4 rounded-xl border border-dashed border-[#DFD2E6] bg-[#FAF7F2] p-5">
                        <div className="flex items-center gap-3">
                          <div className="flex h-10 w-10 items-center justify-center rounded-full bg-[#28192F] text-[#F2DFB8]">
                            <Lock className="h-4 w-4" />
                          </div>
                          <div>
                            <p className="m-0 text-sm font-semibold text-[var(--ink)]">
                              Document locked by AES-256-GCM envelope encryption
                            </p>
                            <p className="m-0 text-xs text-[var(--muted)]">
                              Enter an audit purpose and complete TOTP step-up to view.
                            </p>
                          </div>
                        </div>

                        <FormField label="Audit access purpose" htmlFor="id-access-purpose" required>
                          <TextInput
                            id="id-access-purpose"
                            value={accessPurpose}
                            onChange={(e) => setAccessPurpose(e.target.value)}
                            placeholder="Verify name and DOB against Aadhaar/Passport"
                          />
                        </FormField>

                        <PrimaryButton
                          type="button"
                          disabled={accessPurpose.trim().length < 5}
                          onClick={() =>
                            setStepUpState({
                              open: true,
                              scope: 'IDENTITY_ACCESS',
                              description: `Authorize decrypted identity document access for ${
                                detail.contestantCode || detail.id.slice(0, 8)
                              }.`,
                              onVerified: async (token) => {
                                const res = await identityService.issueIdentityDocumentAccessTicket(
                                  selectedEditionId!,
                                  detail.id,
                                  accessPurpose.trim(),
                                  token
                                );
                                setIssuedTicket({
                                  applicationId: detail.id,
                                  assetId: res.assetId,
                                  ticket: res.ticket
                                });
                              }
                            })
                          }
                        >
                          <Eye className="h-4 w-4" />
                          Authorize & View Document
                        </PrimaryButton>
                      </div>
                    )}
                  </PanelCard>

                  {/* Right: Applicant comparison & decision */}
                  <div className="space-y-5">
                    <PanelCard
                      title="Applicant comparison record"
                      action={
                        <Link href={`/contestants/${detail.id}`} className="text-xs font-semibold text-[#7955A5] no-underline hover:underline">
                          Full profile →
                        </Link>
                      }
                    >
                      <dl className="grid grid-cols-2 gap-3 text-xs">
                        <div>
                          <dt className="text-[var(--muted)]">Legal full name</dt>
                          <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                            {detail.fullName || '—'}
                          </dd>
                        </div>
                        <div>
                          <dt className="text-[var(--muted)]">Date of birth</dt>
                          <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                            {formatIstDate(detail.dateOfBirth)}
                          </dd>
                        </div>
                        <div>
                          <dt className="text-[var(--muted)]">Birth district</dt>
                          <dd className="m-0 mt-1 font-semibold">
                            {detail.birthDistrict?.name || '—'}
                          </dd>
                        </div>
                        <div>
                          <dt className="text-[var(--muted)]">Native district</dt>
                          <dd className="m-0 mt-1 font-semibold">
                            {detail.nativeDistrict?.name || '—'}
                          </dd>
                        </div>
                      </dl>
                    </PanelCard>

                    <PanelCard
                      title="Record verification decision"
                      subtitle="Requires step-up verification under IDENTITY_VERIFY."
                    >
                      <form
                        onSubmit={(e) => {
                          e.preventDefault();
                          setStepUpState({
                            open: true,
                            scope: 'IDENTITY_VERIFY',
                            description: `Authorize recording identity verification outcome (${outcome}) for ${
                              detail.fullName || detail.contestantCode
                            }.`,
                            onVerified: async (token) => {
                              await identityService.verifyIdentity(
                                selectedEditionId!,
                                detail.id,
                                {
                                  outcome,
                                  idDocumentType: idDocumentType.trim() || undefined,
                                  maskedIdNumber: maskedIdNumber.trim() || undefined,
                                  notes: notes.trim() || undefined
                                },
                                token
                              );
                              await Promise.all([
                                queryClient.invalidateQueries({
                                  queryKey: ['admin', 'application-detail', selectedEditionId, detail.id]
                                }),
                                queryClient.invalidateQueries({
                                  queryKey: ['admin', 'dashboard', selectedEditionId]
                                })
                              ]);
                              notify({
                                title: `Identity verification marked ${outcome}`,
                                tone: 'success'
                              });
                            }
                          });
                        }}
                        className="space-y-3.5"
                      >
                        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                          <FormField label="Verification outcome" htmlFor="id-outcome" required>
                            <SelectField
                              id="id-outcome"
                              value={outcome}
                              onChange={(e) =>
                                setOutcome(e.target.value as IdentityVerificationDto['outcome'])
                              }
                            >
                              <option value="VERIFIED">VERIFIED</option>
                              <option value="REUPLOAD_REQUESTED">REUPLOAD_REQUESTED</option>
                              <option value="REJECTED">REJECTED</option>
                            </SelectField>
                          </FormField>
                          <FormField label="Document type" htmlFor="id-doc-type">
                            <SelectField
                              id="id-doc-type"
                              value={idDocumentType}
                              onChange={(e) => setIdDocumentType(e.target.value)}
                            >
                              <option value="AADHAAR">Aadhaar</option>
                              <option value="PASSPORT">Passport</option>
                              <option value="VOTER_ID">Voter ID</option>
                              <option value="DRIVING_LICENSE">Driving License</option>
                            </SelectField>
                          </FormField>
                        </div>

                        <FormField
                          label="Masked document number (last 4 digits only)"
                          htmlFor="id-masked"
                        >
                          <TextInput
                            id="id-masked"
                            placeholder="XXXX-XXXX-4321"
                            value={maskedIdNumber}
                            onChange={(e) => setMaskedIdNumber(e.target.value)}
                          />
                        </FormField>

                        <FormField
                          label="Verification / correction notes"
                          htmlFor="id-notes"
                          required={outcome !== 'VERIFIED'}
                        >
                          <TextAreaField
                            id="id-notes"
                            required={outcome !== 'VERIFIED'}
                            placeholder="DOB and full name match official document…"
                            value={notes}
                            onChange={(e) => setNotes(e.target.value)}
                          />
                        </FormField>

                        <FormActions>
                          <PrimaryButton type="submit">
                            <ShieldCheck className="h-4 w-4" />
                            Submit Verification
                          </PrimaryButton>
                        </FormActions>
                      </form>
                    </PanelCard>

                    {/* Verification History */}
                    <PanelCard title="Identity verification history">
                      {detail.reviews.filter((r) => r.scope === 'IDENTITY').length === 0 ? (
                        <p className="m-0 text-xs text-[var(--muted)]">
                          No prior identity verification decisions recorded.
                        </p>
                      ) : (
                        <div className="divide-y divide-[#F0ECF1]">
                          {detail.reviews
                            .filter((r) => r.scope === 'IDENTITY')
                            .map((r) => (
                              <div key={r.id} className="flex items-start justify-between py-2.5 text-xs">
                                <div>
                                  <p className="m-0 font-semibold text-[var(--ink)]">{r.outcome}</p>
                                  {r.notes && (
                                    <p className="mt-0.5 mb-0 text-[var(--muted)]">{r.notes}</p>
                                  )}
                                </div>
                                <span className="text-[11px] text-[var(--muted)]">
                                  {formatIstDateTime(r.createdAt)}
                                </span>
                              </div>
                            ))}
                        </div>
                      )}
                    </PanelCard>
                  </div>
                </div>
              </>
            )}
          </div>
        </div>
      )}

      {stepUpState && (
        <StepUpDialog
          open={stepUpState.open}
          scope={stepUpState.scope}
          description={stepUpState.description}
          onClose={() => setStepUpState(null)}
          onVerified={stepUpState.onVerified}
        />
      )}
    </OrganizerAppShell>
  );
}

export function IdentityVerificationWorkspace() {
  return (
    <Suspense fallback={<div className="p-8 text-xs text-[var(--muted)]">Loading workspace…</div>}>
      <IdentityVerificationInner />
    </Suspense>
  );
}
