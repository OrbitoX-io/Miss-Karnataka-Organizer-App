'use client';

import React, { Suspense, useEffect, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Check,
  ChevronRight,
  History,
  RotateCcw,
  XCircle
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { applicationsService } from '../../services/applications.service';
import { portfolioService } from '../../services/portfolio.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { ApplicationAssetSummary, AssetSlot } from '../../services/api/types';
import { formatBytes, formatIstDateTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DangerButton,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextAreaField,
  TextInput
} from '../../components/forms/FormFields';
import { SecureImageViewer } from '../../components/media/SecureImageViewer';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

const SLOT_ORDER: AssetSlot[] = ['CLOSE_UP', 'MID_LENGTH', 'FULL_LENGTH', 'NO_MAKEUP'];
const SLOT_TITLES: Record<AssetSlot, string> = {
  CLOSE_UP: '1. Close-Up',
  MID_LENGTH: '2. Mid-Length',
  FULL_LENGTH: '3. Full-Length',
  NO_MAKEUP: '4. No Make-Up',
  IDENTITY_DOCUMENT: 'Identity Document'
};

function PortfolioReviewInner() {
  const searchParams = useSearchParams();
  const initialAppId = searchParams.get('applicationId');
  const { user } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [onlyMine, setOnlyMine] = useState(false);
  const [selectedAppId, setSelectedAppId] = useState<string | null>(initialAppId);

  const [feedbackModal, setFeedbackModal] = useState<{
    asset: ApplicationAssetSummary;
    outcome: 'REUPLOAD_REQUESTED' | 'REJECTED';
  } | null>(null);
  const [feedbackText, setFeedbackText] = useState('');
  const [reasonCode, setReasonCode] = useState('');

  const [versionsModalAsset, setVersionsModalAsset] = useState<ApplicationAssetSummary | null>(null);

  const queueQuery = useQuery({
    queryKey: ['admin', 'review-queue', selectedEditionId, onlyMine ? user?.id : 'all'],
    queryFn: () =>
      portfolioService.getReviewQueue(
        selectedEditionId!,
        onlyMine ? user?.id : undefined
      ),
    enabled: Boolean(selectedEditionId)
  });

  const fallbackAppsQuery = useQuery({
    queryKey: ['admin', 'applications', selectedEditionId, 'portfolio-fallback'],
    queryFn: () => applicationsService.listApplications(selectedEditionId!, { limit: 25 }),
    enabled: Boolean(selectedEditionId)
  });

  const portfolioQueueItems = (queueQuery.data ?? []).filter(
    (q) => q.assignmentType === 'PORTFOLIO_REVIEW' && q.application
  );

  const candidateList =
    portfolioQueueItems.length > 0
      ? portfolioQueueItems.map((q) => ({
          id: q.application!.id,
          fullName: q.application!.fullName,
          contestantCode: q.application!.contestantCode,
          reviewState: q.application!.reviewState
        }))
      : (fallbackAppsQuery.data?.items ?? [])
          .filter((a) => a.applicationState === 'SUBMITTED')
          .map((a) => ({
            id: a.id,
            fullName: a.fullName,
            contestantCode: a.contestantCode,
            reviewState: a.reviewState
          }));

  useEffect(() => {
    if (initialAppId) {
      setSelectedAppId(initialAppId);
      return;
    }
    if (!selectedAppId && candidateList.length > 0) {
      setSelectedAppId(candidateList[0].id);
    }
  }, [initialAppId, selectedAppId, candidateList]);

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, selectedAppId!),
    enabled: Boolean(selectedEditionId && selectedAppId)
  });

  const versionsQuery = useQuery({
    queryKey: ['admin', 'asset-versions', versionsModalAsset?.id],
    queryFn: () => portfolioService.listAssetVersions(versionsModalAsset!.id),
    enabled: Boolean(versionsModalAsset?.id)
  });

  const slotDecisionMutation = useMutation({
    mutationFn: (payload: {
      assetId: string;
      outcome: 'APPROVED' | 'REUPLOAD_REQUESTED' | 'REJECTED';
      feedback?: string;
      reasonCode?: string;
    }) =>
      portfolioService.decidePortfolioAsset(selectedEditionId!, payload.assetId, {
        outcome: payload.outcome,
        feedback: payload.feedback,
        reasonCode: payload.reasonCode
      }),
    onSuccess: async (_, vars) => {
      await Promise.all([
        queryClient.invalidateQueries({
          queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId]
        }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'dashboard', selectedEditionId] })
      ]);
      setFeedbackModal(null);
      setFeedbackText('');
      setReasonCode('');
      notify({
        title: `Photograph marked ${vars.outcome}`,
        description:
          vars.outcome === 'REUPLOAD_REQUESTED'
            ? 'Only the flagged slot was reopened for contestant replacement.'
            : undefined,
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Decision failed', description: getErrorMessage(err), tone: 'error' })
  });

  const overallVerifyMutation = useMutation({
    mutationFn: () =>
      applicationsService.decideApplicationReview(selectedEditionId!, selectedAppId!, {
        outcome: 'VERIFIED',
        notes: 'Verified from Portfolio Review Workspace'
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({
        queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId]
      });
      notify({ title: 'Application marked VERIFIED', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Cannot verify application', description: getErrorMessage(err), tone: 'error' })
  });

  const activeIndex = candidateList.findIndex((c) => c.id === selectedAppId);
  const nextCandidate =
    activeIndex >= 0 && activeIndex < candidateList.length - 1
      ? candidateList[activeIndex + 1]
      : null;

  const detail = detailQuery.data;

  return (
    <OrganizerAppShell section="Portfolio Review">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · PHOTO STUDIO` : 'PORTFOLIO REVIEW'}
        title="Portfolio Review Workspace"
        description="Inspect the four required contestant photographs side by side. Requesting a replacement affects only the targeted slot."
        actions={
          <>
            <SecondaryButton
              type="button"
              onClick={() => setOnlyMine((v) => !v)}
              className={onlyMine ? 'border-[#7955A5] bg-[#F1EBF7] text-[#5B3D82]' : ''}
            >
              {onlyMine ? 'Showing: Assigned to me' : 'Showing: All queue'}
            </SecondaryButton>
            {nextCandidate && (
              <PrimaryButton
                type="button"
                onClick={() => setSelectedAppId(nextCandidate.id)}
              >
                Next Applicant
                <ChevronRight className="h-4 w-4" />
              </PrimaryButton>
            )}
          </>
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose an edition from the top bar to open the portfolio review workspace."
        />
      ) : (
        <div className="grid grid-cols-1 gap-5 xl:grid-cols-[290px_minmax(0,1fr)]">
          {/* Left applicant queue sidebar */}
          <PanelCard
            title="Review queue"
            subtitle={`${candidateList.length} applicants`}
            noPadding
          >
            {queueQuery.isLoading && fallbackAppsQuery.isLoading ? (
              <div className="space-y-2 p-4">
                <LoadingSkeleton className="h-12" />
                <LoadingSkeleton className="h-12" />
                <LoadingSkeleton className="h-12" />
              </div>
            ) : candidateList.length === 0 ? (
              <div className="p-5 text-xs text-[var(--muted)]">
                No pending portfolio reviews in this edition.
              </div>
            ) : (
              <div className="max-h-[680px] divide-y divide-[#F0ECF1] overflow-y-auto">
                {candidateList.map((item) => {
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
                      <StatusBadge status={item.reviewState} />
                    </button>
                  );
                })}
              </div>
            )}
          </PanelCard>

          {/* Main 4-photo studio */}
          <div className="space-y-5">
            {!selectedAppId ? (
              <EmptyState
                showPalace
                title="No applicant selected"
                description="Select an applicant from the review queue to begin inspecting portfolio photographs."
              />
            ) : detailQuery.isLoading ? (
              <LoadingSkeleton className="h-96" />
            ) : detailQuery.error ? (
              <ErrorState error={detailQuery.error} onRetry={() => void detailQuery.refetch()} />
            ) : !detail ? null : (
              <>
                <PanelCard>
                  <div className="flex flex-wrap items-center justify-between gap-4">
                    <div>
                      <p className="m-0 text-[10px] font-bold tracking-[0.14em] text-[#A2865A] uppercase">
                        CONTESTANT PORTFOLIO · {detail.contestantCode || detail.id.slice(0, 8)}
                      </p>
                      <h2 className="font-editorial mt-1 mb-0 text-2xl font-semibold text-[var(--ink)]">
                        {detail.fullName || 'Unnamed Applicant'}
                      </h2>
                      <p className="mt-1 mb-0 text-xs text-[var(--muted)]">
                        {detail.currentDistrict?.name || detail.nativeDistrict?.name || 'Karnataka'} ·
                        Height: {detail.heightCm ? `${detail.heightCm} cm` : '—'} · Submitted{' '}
                        {formatIstDateTime(detail.submittedAt || detail.createdAt)}
                      </p>
                    </div>
                    <div className="flex flex-wrap items-center gap-2">
                      <StatusBadge status={detail.reviewState} />
                      <StatusBadge status={detail.identityVerificationState} />
                      <Link href={`/contestants/${detail.id}`} className="no-underline">
                        <SecondaryButton type="button">Full Profile</SecondaryButton>
                      </Link>
                      <PrimaryButton
                        type="button"
                        disabled={overallVerifyMutation.isPending}
                        onClick={() => overallVerifyMutation.mutate()}
                      >
                        <Check className="h-4 w-4" />
                        Verify Application
                      </PrimaryButton>
                    </div>
                  </div>
                </PanelCard>

                {/* Four-photo gallery */}
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 2xl:grid-cols-4">
                  {SLOT_ORDER.map((slot) => {
                    const asset = detail.assets.find((a) => a.slot === slot);
                    return (
                      <PanelCard key={slot} className="flex flex-col justify-between">
                        <div className="space-y-3">
                          <div className="flex items-center justify-between gap-2">
                            <h3 className="m-0 text-sm font-semibold text-[var(--ink)]">
                              {SLOT_TITLES[slot]}
                            </h3>
                            <StatusBadge status={asset?.reviewState || 'NOT_UPLOADED'} />
                          </div>

                          {asset ? (
                            <SecureImageViewer
                              assetId={asset.id}
                              alt={`${detail.fullName || 'Contestant'} ${SLOT_TITLES[slot]}`}
                              variant="preview"
                              purpose="PORTFOLIO_REVIEW_STUDIO"
                            />
                          ) : (
                            <div className="flex aspect-[3/4] items-center justify-center rounded-xl border border-dashed border-[var(--line)] bg-[#FAF7FB] text-xs text-[var(--muted)]">
                              Slot not uploaded
                            </div>
                          )}

                          {asset && (
                            <div className="space-y-1 text-[11px] text-[var(--muted)]">
                              <p className="m-0">
                                Updated: {formatIstDateTime(asset.updatedAt)}
                              </p>
                              {asset.reviewFeedback && (
                                <p className="m-0 rounded-lg bg-[#F8EFDF] px-2.5 py-1.5 text-[#7A5923]">
                                  Note: {asset.reviewFeedback}
                                </p>
                              )}
                            </div>
                          )}
                        </div>

                        {asset && (
                          <div className="mt-4 space-y-2 border-t border-[var(--line)] pt-3">
                            <div className="grid grid-cols-2 gap-2">
                              <PrimaryButton
                                type="button"
                                disabled={slotDecisionMutation.isPending}
                                onClick={() =>
                                  slotDecisionMutation.mutate({
                                    assetId: asset.id,
                                    outcome: 'APPROVED'
                                  })
                                }
                                className="px-2.5 py-2 text-[11px]"
                              >
                                <Check className="h-3.5 w-3.5" />
                                Approve
                              </PrimaryButton>
                              <SecondaryButton
                                type="button"
                                onClick={() => {
                                  setFeedbackModal({ asset, outcome: 'REUPLOAD_REQUESTED' });
                                  setFeedbackText(asset.reviewFeedback || '');
                                  setReasonCode('');
                                }}
                                className="px-2.5 py-2 text-[11px]"
                              >
                                <RotateCcw className="h-3.5 w-3.5" />
                                Re-upload
                              </SecondaryButton>
                            </div>
                            <div className="flex items-center justify-between gap-2">
                              <button
                                type="button"
                                onClick={() => setVersionsModalAsset(asset)}
                                className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#7955A5] hover:underline"
                              >
                                <History className="h-3 w-3" />
                                Versions
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  setFeedbackModal({ asset, outcome: 'REJECTED' });
                                  setFeedbackText('');
                                  setReasonCode('');
                                }}
                                className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#A24B47] hover:underline"
                              >
                                <XCircle className="h-3 w-3" />
                                Reject
                              </button>
                            </div>
                          </div>
                        )}
                      </PanelCard>
                    );
                  })}
                </div>
              </>
            )}
          </div>
        </div>
      )}

      {/* Feedback / Re-upload Dialog */}
      <ModalDialog
        open={Boolean(feedbackModal)}
        onClose={() => {
          setFeedbackModal(null);
          setFeedbackText('');
          setReasonCode('');
        }}
        title={
          feedbackModal?.outcome === 'REUPLOAD_REQUESTED'
            ? 'Request Slot Re-upload'
            : 'Reject Portfolio Photograph'
        }
        eyebrow={feedbackModal ? SLOT_TITLES[feedbackModal.asset.slot] : undefined}
        description="Only this photograph slot will be updated; other approved slots and payment state remain untouched."
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!feedbackModal) return;
            slotDecisionMutation.mutate({
              assetId: feedbackModal.asset.id,
              outcome: feedbackModal.outcome,
              feedback: feedbackText.trim() || undefined,
              reasonCode: reasonCode.trim() || undefined
            });
          }}
          className="space-y-4"
        >
          <FormField label="Reason code (optional)" htmlFor="slot-reason">
            <TextInput
              id="slot-reason"
              placeholder="e.g. LOW_LIGHTING or FILTERED_IMAGE"
              value={reasonCode}
              onChange={(e) => setReasonCode(e.target.value)}
            />
          </FormField>
          <FormField
            label="Applicant-facing feedback"
            htmlFor="slot-feedback"
            required={feedbackModal?.outcome === 'REUPLOAD_REQUESTED'}
          >
            <TextAreaField
              id="slot-feedback"
              required={feedbackModal?.outcome === 'REUPLOAD_REQUESTED'}
              placeholder="Please upload a clear natural-light photo without heavy filters…"
              value={feedbackText}
              onChange={(e) => setFeedbackText(e.target.value)}
            />
          </FormField>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setFeedbackModal(null);
                setFeedbackText('');
                setReasonCode('');
              }}
            >
              Cancel
            </SecondaryButton>
            {feedbackModal?.outcome === 'REJECTED' ? (
              <DangerButton type="submit" disabled={slotDecisionMutation.isPending}>
                Confirm Rejection
              </DangerButton>
            ) : (
              <PrimaryButton type="submit" disabled={slotDecisionMutation.isPending}>
                Send Re-upload Request
              </PrimaryButton>
            )}
          </FormActions>
        </form>
      </ModalDialog>

      {/* Asset Version History Modal */}
      <ModalDialog
        open={Boolean(versionsModalAsset)}
        onClose={() => setVersionsModalAsset(null)}
        title="Uploaded Slot Versions"
        eyebrow={versionsModalAsset ? SLOT_TITLES[versionsModalAsset.slot] : undefined}
      >
        {versionsQuery.isLoading ? (
          <LoadingSkeleton className="h-32" />
        ) : versionsQuery.error ? (
          <ErrorState error={versionsQuery.error} />
        ) : (versionsQuery.data?.length ?? 0) === 0 ? (
          <p className="m-0 text-xs text-[var(--muted)]">No upload versions found.</p>
        ) : (
          <div className="divide-y divide-[#F0ECF1]">
            {versionsQuery.data!.map((v) => (
              <div key={v.id} className="flex items-center justify-between py-3 text-xs">
                <div>
                  <p className="m-0 font-semibold text-[var(--ink)]">
                    Version #{v.versionNumber} · {v.detectedMimeType}
                  </p>
                  <p className="mt-0.5 mb-0 font-mono text-[10px] text-[var(--muted)]">
                    {formatBytes(v.sizeBytes)} · SHA256 {v.sha256.slice(0, 12)}…
                  </p>
                </div>
                <div className="text-right">
                  <StatusBadge status={v.validationState} />
                  <p className="mt-1 mb-0 text-[10px] text-[var(--muted)]">
                    {formatIstDateTime(v.uploadedAt)}
                  </p>
                </div>
              </div>
            ))}
          </div>
        )}
      </ModalDialog>
    </OrganizerAppShell>
  );
}

export function PortfolioReviewWorkspace() {
  return (
    <Suspense fallback={<div className="p-8 text-xs text-[var(--muted)]">Loading workspace…</div>}>
      <PortfolioReviewInner />
    </Suspense>
  );
}
