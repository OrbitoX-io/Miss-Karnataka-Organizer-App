'use client';

import React, { Suspense, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertCircle,
  ArrowRight,
  ArrowUpRight,
  BadgeCheck,
  Check,
  Clock,
  MapPin,
  Ruler,
  Search,
  ShieldCheck,
  UserCheck,
  UserRound,
  Users,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { portfolioService } from '../../services/portfolio.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { ApplicationAssetSummary } from '../../services/api/types';
import { formatBytes, formatIstDateTime, getInitials } from '../../lib/format';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { toCanonicalKycStatus } from '../../components/kyc/KycStatusBadge';
import {
  DangerButton,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { PortfolioSlotCard } from '../../components/reviews/PortfolioSlotCard';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import {
  CircularProgressRing,
  GlassPanel,
  StudioPageHeader,
} from '../../components/studio/StudioPrimitives';
import {
  getContestantCodeSummary,
  humanizeEnum,
  PORTFOLIO_SLOT_LABELS,
  PORTFOLIO_SLOTS_ORDER,
} from '../contestants/contestant-labels';

type QueueFilterKey = 'all' | 'pending' | 'attention';

const AVATAR_TONES = [
  'bg-gradient-to-br from-[#e7dafb] to-[#f6e1f2] text-[#654b8d]',
  'bg-gradient-to-br from-[#f7e3ef] to-[#f8e8d7] text-[#a16a8b]',
  'bg-gradient-to-br from-[#dfeafb] to-[#eee7fb] text-[#637cae]',
  'bg-gradient-to-br from-[#e1f2ec] to-[#f1edff] text-[#5d927d]',
  'bg-gradient-to-br from-[#f8e7d8] to-[#f7e5f0] text-[#a07862]',
  'bg-gradient-to-br from-[#e4e2fa] to-[#e0effa] text-[#6b70a7]',
] as const;

function getChecklistMeta(reviewState?: string | null) {
  if (reviewState === 'APPROVED') {
    return {
      statusLabel: 'Approved',
      badge: 'Done',
      tone: 'done' as const,
    };
  }
  if (reviewState === 'REUPLOAD_REQUESTED' || reviewState === 'REJECTED') {
    return {
      statusLabel: humanizeEnum(reviewState),
      badge: 'Fix',
      tone: 'warn' as const,
    };
  }
  return {
    statusLabel: reviewState ? humanizeEnum(reviewState) : 'Not uploaded',
    badge: 'Open',
    tone: 'pending' as const,
  };
}

function PortfolioReviewInner() {
  const searchParams = useSearchParams();
  const initialAppId = searchParams.get('applicationId');
  const { user } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [onlyMine, setOnlyMine] = useState(false);
  const [queueSearch, setQueueSearch] = useState('');
  const [queueFilter, setQueueFilter] = useState<QueueFilterKey>('all');
  const [selectedAppId, setSelectedAppId] = useState<string | null>(initialAppId);

  const [feedbackModal, setFeedbackModal] = useState<{
    asset: ApplicationAssetSummary;
    outcome: 'REUPLOAD_REQUESTED' | 'REJECTED';
  } | null>(null);
  const [feedbackText, setFeedbackText] = useState('');
  const [reasonCode, setReasonCode] = useState('');

  const [versionsModalAsset, setVersionsModalAsset] = useState<ApplicationAssetSummary | null>(
    null,
  );

  const queueQuery = useQuery({
    queryKey: ['admin', 'review-queue', selectedEditionId, onlyMine ? user?.id : 'all'],
    queryFn: () =>
      portfolioService.getReviewQueue(selectedEditionId!, onlyMine ? user?.id : undefined),
    enabled: Boolean(selectedEditionId),
  });

  const fallbackAppsQuery = useQuery({
    queryKey: ['admin', 'applications', selectedEditionId, 'portfolio-fallback'],
    queryFn: () => applicationsService.listApplications(selectedEditionId!, { limit: 25 }),
    enabled: Boolean(selectedEditionId) && !onlyMine,
  });

  const candidateList = useMemo(() => {
    const portfolioQueueItems = (queueQuery.data ?? []).filter(
      (q) => q.assignmentType === 'PORTFOLIO_REVIEW' && q.application,
    );

    const candidateMap = new Map<
      string,
      {
        id: string;
        fullName: string | null;
        contestantCode: string | null;
        reviewState: string;
        districtName: string | null;
      }
    >();

    for (const q of portfolioQueueItems) {
      candidateMap.set(q.application!.id, {
        id: q.application!.id,
        fullName: q.application!.fullName,
        contestantCode: q.application!.contestantCode,
        reviewState: q.application!.reviewState,
        districtName: null,
      });
    }

    if (!onlyMine) {
      for (const a of fallbackAppsQuery.data?.items ?? []) {
        if (a.applicationState === 'WITHDRAWN') continue;
        const existing = candidateMap.get(a.id);
        if (existing) {
          if (!existing.districtName && a.currentDistrict?.name) {
            existing.districtName = a.currentDistrict.name;
          }
          continue;
        }
        if (
          a.applicationState === 'SUBMITTED' ||
          a.reviewState !== 'NOT_STARTED' ||
          a.identityVerificationState !== 'NOT_STARTED'
        ) {
          candidateMap.set(a.id, {
            id: a.id,
            fullName: a.fullName ?? null,
            contestantCode: a.contestantCode ?? null,
            reviewState: a.reviewState,
            districtName: a.currentDistrict?.name ?? null,
          });
        }
      }
    }

    return Array.from(candidateMap.values());
  }, [queueQuery.data, fallbackAppsQuery.data?.items, onlyMine]);

  const filteredCandidates = useMemo(() => {
    const term = queueSearch.trim().toLowerCase();
    return candidateList.filter((item) => {
      if (queueFilter === 'pending') {
        if (
          item.reviewState === 'VERIFIED' ||
          item.reviewState === 'ACTION_REQUIRED' ||
          item.reviewState === 'NOT_APPROVED'
        ) {
          return false;
        }
      } else if (queueFilter === 'attention') {
        if (item.reviewState !== 'ACTION_REQUIRED' && item.reviewState !== 'NOT_APPROVED') {
          return false;
        }
      }
      if (!term) return true;
      const haystack =
        `${item.fullName ?? ''} ${item.contestantCode ?? ''} ${item.id} ${item.districtName ?? ''}`.toLowerCase();
      return haystack.includes(term);
    });
  }, [candidateList, queueFilter, queueSearch]);

  useEffect(() => {
    setSelectedAppId(initialAppId);
  }, [selectedEditionId, initialAppId]);

  useEffect(() => {
    if (initialAppId) {
      setSelectedAppId(initialAppId);
      return;
    }
    if (
      filteredCandidates.length > 0 &&
      (!selectedAppId || !filteredCandidates.some((item) => item.id === selectedAppId))
    ) {
      setSelectedAppId(filteredCandidates[0].id);
    }
  }, [initialAppId, selectedAppId, filteredCandidates]);

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, selectedAppId!),
    enabled: Boolean(selectedEditionId && selectedAppId),
  });

  const versionsQuery = useQuery({
    queryKey: ['admin', 'asset-versions', versionsModalAsset?.id],
    queryFn: () => portfolioService.listAssetVersions(versionsModalAsset!.id),
    enabled: Boolean(versionsModalAsset?.id),
  });

  const slotDecisionMutation = useMutation({
    mutationFn: (payload: {
      assetId: string;
      outcome: 'APPROVED' | 'REUPLOAD_REQUESTED' | 'REJECTED';
      feedback?: string;
      reasonCode?: string;
      expectedVersionId?: string;
    }) =>
      portfolioService.decidePortfolioAsset(selectedEditionId!, payload.assetId, {
        outcome: payload.outcome,
        feedback: payload.feedback,
        reasonCode: payload.reasonCode,
        expectedVersionId: payload.expectedVersionId,
      }),
    onSuccess: async (_, vars) => {
      await Promise.all([
        queryClient.invalidateQueries({
          queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
        }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'applications', selectedEditionId] }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'review-queue', selectedEditionId] }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'dashboard', selectedEditionId] }),
      ]);
      setFeedbackModal(null);
      setFeedbackText('');
      setReasonCode('');
      notify({
        title: `Photograph marked ${humanizeEnum(vars.outcome)}`,
        description:
          vars.outcome === 'REUPLOAD_REQUESTED'
            ? 'Only the flagged slot was reopened for contestant replacement.'
            : undefined,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Decision failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const overallVerifyMutation = useMutation({
    mutationFn: () =>
      applicationsService.decideApplicationReview(selectedEditionId!, selectedAppId!, {
        outcome: 'VERIFIED',
        notes: 'Verified from Portfolio Review Workspace',
      }),
    onSuccess: async () => {
      await Promise.all([
        queryClient.invalidateQueries({
          queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
        }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'applications', selectedEditionId] }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'review-queue', selectedEditionId] }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'dashboard', selectedEditionId] }),
      ]);
      notify({ title: 'Application marked VERIFIED', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Cannot verify application',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const activeIndex = filteredCandidates.findIndex((c) => c.id === selectedAppId);
  const nextCandidate =
    activeIndex >= 0 && activeIndex < filteredCandidates.length - 1
      ? filteredCandidates[activeIndex + 1]
      : filteredCandidates.length > 1 && activeIndex === filteredCandidates.length - 1
        ? filteredCandidates[0]
        : null;

  const detail = detailQuery.data;

  const approvedSlotsCount = useMemo(() => {
    if (!detail) return 0;
    return PORTFOLIO_SLOTS_ORDER.filter(
      (slot) => detail.assets.find((a) => a.slot === slot)?.reviewState === 'APPROVED',
    ).length;
  }, [detail]);

  const approvalPct = Math.round((approvedSlotsCount / PORTFOLIO_SLOTS_ORDER.length) * 100);
  const kycCanonical = detail
    ? (detail.kycStatus ?? toCanonicalKycStatus(detail.identityVerificationState))
    : null;
  const isKycVerified = kycCanonical === 'VERIFIED';
  const isReadyForVerify = Boolean(detail?.readiness?.isReadyForApproval);

  const rightRail =
    !selectedEditionId || !detail ? undefined : (
      <>
        <div className="px-0.5">
          <h2 className="m-0 text-[14px] font-bold text-[#211b2b]">Review overview</h2>
          <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
            A quick view of this contestant&apos;s readiness.
          </p>
        </div>

        <GlassPanel
          title="Approval progress"
          action={
            <span className="text-[10px] font-bold text-[#8a69b8]">
              {approvedSlotsCount === PORTFOLIO_SLOTS_ORDER.length ? 'Complete' : 'In progress'}
            </span>
          }
        >
          <div className="flex items-center gap-3">
            <CircularProgressRing
              percentage={approvalPct}
              ariaLabel={`Portfolio approval ${approvalPct}%`}
            />
            <div className="min-w-0">
              <b className="block text-[12px] font-bold text-[#211b2b]">
                {approvedSlotsCount} of {PORTFOLIO_SLOTS_ORDER.length} approved
              </b>
              <span className="mt-0.5 block text-[10px] leading-snug text-[#8c849a]">
                Portfolio photos approved on current upload versions.
              </span>
            </div>
          </div>
        </GlassPanel>

        <GlassPanel
          title="Portfolio checklist"
          action={<span className="text-[10px] font-semibold text-[#9a8ea6]">4 slots</span>}
        >
          <div className="divide-y divide-[var(--lav-line)]">
            {PORTFOLIO_SLOTS_ORDER.map((slot) => {
              const asset = detail.assets.find((a) => a.slot === slot);
              const meta = getChecklistMeta(asset?.reviewState);
              return (
                <div key={slot} className="flex items-center gap-2.5 py-2 first:pt-0 last:pb-0">
                  <span
                    className={`flex h-6 w-6 shrink-0 items-center justify-center rounded-[8px] ${
                      meta.tone === 'done'
                        ? 'bg-[#e9f6f0] text-[#458a6d]'
                        : meta.tone === 'warn'
                          ? 'bg-[#fbf4e9] text-[#b47f3f]'
                          : 'bg-[#f3eef8] text-[#8f7da3]'
                    }`}
                  >
                    {meta.tone === 'done' ? (
                      <Check className="h-3.5 w-3.5" aria-hidden="true" />
                    ) : meta.tone === 'warn' ? (
                      <AlertCircle className="h-3.5 w-3.5" aria-hidden="true" />
                    ) : (
                      <Clock className="h-3.5 w-3.5" aria-hidden="true" />
                    )}
                  </span>
                  <div className="min-w-0 flex-1">
                    <b className="block truncate text-[11px] font-bold text-[#211b2b]">
                      {PORTFOLIO_SLOT_LABELS[slot]}
                    </b>
                    <small className="block truncate text-[9.5px] text-[#9b91a8]">
                      {meta.statusLabel}
                    </small>
                  </div>
                  <span
                    className={`text-[10px] font-bold ${
                      meta.tone === 'done'
                        ? 'text-[#458a6d]'
                        : meta.tone === 'warn'
                          ? 'text-[#b47f3f]'
                          : 'text-[#9a8ea6]'
                    }`}
                  >
                    {meta.badge}
                  </span>
                </div>
              );
            })}
          </div>
        </GlassPanel>

        <GlassPanel
          title="Applicant details"
          action={<span className="text-[10px] font-semibold text-[#9a8ea6]">Profile</span>}
        >
          <div className="divide-y divide-[var(--lav-line)] text-[11px]">
            <div className="flex items-center justify-between gap-2 py-1.5 first:pt-0">
              <span className="text-[#9b91a8]">Contestant ID</span>
              <b className="font-mono font-bold text-[#211b2b]">
                {getContestantCodeSummary(detail).label}
              </b>
            </div>
            <div className="flex items-center justify-between gap-2 py-1.5">
              <span className="text-[#9b91a8]">District</span>
              <b className="truncate font-bold text-[#211b2b]">
                {detail.currentDistrict?.name || detail.nativeDistrict?.name || 'Karnataka'}
              </b>
            </div>
            <div className="flex items-center justify-between gap-2 py-1.5">
              <span className="text-[#9b91a8]">Height</span>
              <b className="font-bold text-[#211b2b]">
                {detail.heightCm ? `${detail.heightCm} cm` : '—'}
              </b>
            </div>
            <div className="flex items-center justify-between gap-2 py-1.5">
              <span className="text-[#9b91a8]">KYC</span>
              <b
                className={isKycVerified ? 'font-bold text-[#458a6d]' : 'font-bold text-[#9a7340]'}
              >
                {detail.kycLabel || humanizeEnum(kycCanonical || detail.identityVerificationState)}
              </b>
            </div>
            <div className="flex items-center justify-between gap-2 py-1.5 last:pb-0">
              <span className="text-[#9b91a8]">Application</span>
              <b className="font-bold text-[#211b2b]">{humanizeEnum(detail.applicationState)}</b>
            </div>
          </div>
        </GlassPanel>

        <GlassPanel
          title="Application decision"
          action={
            <span
              className={`rounded-full px-2 py-0.5 text-[9.5px] font-bold ${
                detail.reviewState === 'VERIFIED' || isReadyForVerify
                  ? 'bg-[#e9f6f0] text-[#458a6d]'
                  : 'bg-[#f4effb] text-[#7c5cb3]'
              }`}
            >
              {detail.reviewState === 'VERIFIED'
                ? 'Verified'
                : isReadyForVerify
                  ? 'Ready'
                  : 'Not ready'}
            </span>
          }
        >
          {detail.reviewState === 'VERIFIED' ? (
            <div className="flex items-center justify-center gap-1.5 rounded-[11px] border border-[#cfe7da] bg-[#e9f6f0] px-3 py-2 text-[11px] font-bold text-[#3f7f64]">
              <Check className="h-3.5 w-3.5" aria-hidden="true" />
              <span>Application Verified</span>
            </div>
          ) : (
            <PermissionGate capability="APPLICATION_DECIDE">
              <button
                type="button"
                disabled={overallVerifyMutation.isPending || !isReadyForVerify}
                onClick={() => overallVerifyMutation.mutate()}
                className="inline-flex h-9 w-full items-center justify-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845] disabled:cursor-not-allowed disabled:opacity-40"
              >
                <BadgeCheck className="h-4 w-4" aria-hidden="true" />
                <span>Verify Application</span>
              </button>
            </PermissionGate>
          )}
          <p className="mt-2 mb-0 text-[10px] leading-relaxed text-[#988ea2]">
            {detail.readiness?.blockers?.length
              ? detail.readiness.blockers[0]
              : isReadyForVerify
                ? 'All portfolio slots and verification checks are complete.'
                : 'Approve all required photo slots and confirm KYC before verifying the application.'}
          </p>
        </GlassPanel>

        <Link
          href={`/contestants/${detail.id}`}
          className="flex h-9 w-full items-center justify-center gap-1.5 rounded-[12px] border border-white/95 bg-white/85 px-3 text-[11px] font-bold text-[#6f49b7] no-underline shadow-[0_5px_14px_rgba(92,72,130,0.05)] transition-colors hover:bg-white"
        >
          <UserRound className="h-3.5 w-3.5" aria-hidden="true" />
          <span>Open full contestant profile</span>
          <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
        </Link>
      </>
    );

  return (
    <OrganizerAppShell section="Portfolio Review" rightRail={rightRail}>
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={
            selectedEdition ? `${selectedEdition.editionLabel} · PHOTO STUDIO` : 'PHOTO STUDIO'
          }
          title="Portfolio Review Workspace"
          description="Review each required photo carefully. Decisions update only the selected photograph slot."
          actions={
            <>
              <button
                type="button"
                onClick={() => setOnlyMine((v) => !v)}
                className={`inline-flex h-9 items-center gap-1.5 rounded-[11px] border px-3 text-[11px] font-bold shadow-[0_5px_14px_rgba(92,72,130,0.04)] transition-colors ${
                  onlyMine
                    ? 'border-[#d6c2ef] bg-[#f4effb] text-[#6f49b7]'
                    : 'border-white/95 bg-white/85 text-[#6f5d85] hover:bg-white'
                }`}
              >
                {onlyMine ? (
                  <UserCheck className="h-3.5 w-3.5 text-[#7c56c7]" aria-hidden="true" />
                ) : (
                  <Users className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                )}
                <span>{onlyMine ? 'Assigned to me' : 'All assigned'}</span>
              </button>
              {nextCandidate && (
                <button
                  type="button"
                  onClick={() => setSelectedAppId(nextCandidate.id)}
                  className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
                >
                  <span>Next Applicant</span>
                  <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
                </button>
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
          <div className="grid grid-cols-1 gap-3.5 lg:grid-cols-[232px_minmax(0,1fr)] lg:items-start">
            {/* Left Review Queue Panel */}
            <aside
              aria-label="Review queue"
              className="mk-glass-panel flex min-w-0 flex-col rounded-[21px] p-3.5"
            >
              <div className="border-b border-[var(--lav-line)] pb-3">
                <h2 className="m-0 text-[14px] font-bold text-[#211b2b]">Review queue</h2>
                <p className="mt-0.5 mb-0 text-[10px] text-[#a098a8]">
                  Contestants with portfolio activity
                </p>
                <div className="mt-2.5 flex items-baseline justify-between">
                  <strong className="text-[22px] font-extrabold tracking-[-0.03em] text-[#211b2b] tabular-nums">
                    {String(filteredCandidates.length).padStart(2, '0')}
                  </strong>
                  <span className="text-[10px] text-[#9b91a8]">applicants in queue</span>
                </div>
              </div>

              <div className="relative mt-3">
                <Search
                  className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-[#9d92aa]"
                  aria-hidden="true"
                />
                <input
                  type="search"
                  value={queueSearch}
                  onChange={(e) => setQueueSearch(e.target.value)}
                  placeholder="Find a contestant…"
                  aria-label="Search review queue"
                  className="h-8 w-full rounded-[10px] border border-[#eee8f3] bg-[#f8f5fb] pr-2.5 pl-8 text-[11px] text-[#241d30] placeholder-[#a89eb4] outline-none focus:border-[#d6c2ef] focus:bg-white"
                />
              </div>

              <div
                role="group"
                aria-label="Queue filters"
                className="mt-2.5 flex flex-wrap gap-1.5"
              >
                {(
                  [
                    { key: 'all', label: 'All' },
                    { key: 'pending', label: 'Pending' },
                    { key: 'attention', label: 'Needs changes' },
                  ] as const
                ).map((chip) => {
                  const active = queueFilter === chip.key;
                  return (
                    <button
                      key={chip.key}
                      type="button"
                      aria-pressed={active}
                      onClick={() => setQueueFilter(chip.key)}
                      className={`rounded-full border px-2.5 py-1 text-[10px] font-bold transition-colors ${
                        active
                          ? 'border-[#30253e] bg-[#30253e] text-white'
                          : 'border-[#84709f]/15 bg-white/80 text-[#7d728a] hover:bg-white'
                      }`}
                    >
                      {chip.label}
                    </button>
                  );
                })}
              </div>

              {queueQuery.isLoading && fallbackAppsQuery.isLoading ? (
                <div className="mt-3 space-y-2">
                  <LoadingSkeleton className="h-12" />
                  <LoadingSkeleton className="h-12" />
                  <LoadingSkeleton className="h-12" />
                </div>
              ) : filteredCandidates.length === 0 ? (
                <div className="py-6 text-center text-[11px] text-[#9b91a8]">
                  No applicants match this queue.
                </div>
              ) : (
                <div className="mt-3 flex gap-2 overflow-x-auto pb-1 lg:grid lg:max-h-[540px] lg:gap-1.5 lg:overflow-x-visible lg:overflow-y-auto lg:pr-0.5">
                  {filteredCandidates.map((item, idx) => {
                    const active = item.id === selectedAppId;
                    const toneClass = AVATAR_TONES[idx % AVATAR_TONES.length];
                    const dotTone =
                      item.reviewState === 'VERIFIED'
                        ? 'bg-[#5c9c84]'
                        : item.reviewState === 'ACTION_REQUIRED' ||
                            item.reviewState === 'NOT_APPROVED'
                          ? 'bg-[#c56f97]'
                          : 'bg-[#bd945b]';
                    return (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => setSelectedAppId(item.id)}
                        className={`flex min-w-[180px] shrink-0 items-center gap-2.5 rounded-[14px] border px-2.5 py-2 text-left transition-all lg:w-full lg:min-w-0 ${
                          active
                            ? 'border-[#e4d8f1] bg-white shadow-[0_6px_18px_rgba(102,77,145,0.09)]'
                            : 'border-transparent bg-white/55 hover:border-[#eee6f5] hover:bg-white'
                        }`}
                      >
                        <span
                          className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-[11px] text-[10px] font-extrabold ${toneClass}`}
                        >
                          {getInitials(item.fullName, 'MK')}
                        </span>
                        <div className="min-w-0 flex-1">
                          <b className="block truncate text-[11px] font-bold text-[#241d30]">
                            {item.fullName || 'Unnamed Applicant'}
                          </b>
                          <small className="mt-0.5 block truncate font-mono text-[9.5px] text-[#9b91a8]">
                            {item.contestantCode || item.id.slice(0, 8)}
                          </small>
                        </div>
                        <span
                          aria-label={humanizeEnum(item.reviewState)}
                          className={`h-2 w-2 shrink-0 rounded-full ${dotTone}`}
                        />
                      </button>
                    );
                  })}
                </div>
              )}

              <div className="mt-3 flex items-center justify-between gap-2 border-t border-[var(--lav-line)] pt-2.5 text-[10.5px] text-[#9b91a8]">
                <span className="truncate">Queue live</span>
                <label className="inline-flex cursor-pointer items-center gap-1.5 font-semibold text-[#6e5f80]">
                  <input
                    type="checkbox"
                    checked={onlyMine}
                    onChange={(e) => setOnlyMine(e.target.checked)}
                    className="h-3.5 w-3.5 accent-[#8460bd]"
                  />
                  <span>Assigned to me</span>
                </label>
              </div>
            </aside>

            {/* Center Photo Studio */}
            <div className="min-w-0 space-y-3.5">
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
                  {/* Contestant Summary Strip */}
                  <section className="mk-glass-panel flex flex-wrap items-center gap-3 rounded-[18px] p-3.5">
                    <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-[14px] bg-gradient-to-br from-[#e8d9fc] to-[#f8e3f3] text-[12px] font-extrabold text-[#6e5094]">
                      {getInitials(detail.fullName, 'MK')}
                    </span>

                    <div className="min-w-[140px] flex-1">
                      <h2 className="m-0 truncate text-[15px] font-extrabold tracking-[-0.02em] text-[#211b2b]">
                        {detail.fullName || 'Unnamed Applicant'}
                      </h2>
                      <p className="mt-0.5 mb-0 truncate text-[10.5px] text-[#9b91a8]">
                        <span className="font-mono font-bold text-[#6f49b7]">
                          {getContestantCodeSummary(detail).label}
                        </span>
                        {` · ${detail.currentDistrict?.name || detail.nativeDistrict?.name || 'Karnataka'}`}
                      </p>
                    </div>

                    <div className="flex flex-wrap items-center gap-1.5">
                      <span className="inline-flex items-center gap-1 rounded-full bg-[#f7f3fa] px-2.5 py-1 text-[10px] font-bold text-[#746782]">
                        <MapPin className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                        {detail.currentDistrict?.name || detail.nativeDistrict?.name || 'Karnataka'}
                      </span>
                      <span className="inline-flex items-center gap-1 rounded-full bg-[#f7f3fa] px-2.5 py-1 text-[10px] font-bold text-[#746782]">
                        <Ruler className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                        {detail.heightCm ? `${detail.heightCm} cm` : '—'}
                      </span>
                      <span
                        className={`inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[10px] font-bold ${
                          isKycVerified
                            ? 'bg-[#e9f6f0] text-[#458a6d]'
                            : 'bg-[#fbf4e9] text-[#a7824d]'
                        }`}
                      >
                        <ShieldCheck className="h-3 w-3" aria-hidden="true" />
                        KYC{' '}
                        {isKycVerified
                          ? 'verified'
                          : humanizeEnum(
                              kycCanonical || detail.identityVerificationState,
                            ).toLowerCase()}
                      </span>
                      <StatusBadge status={detail.reviewState} />
                    </div>

                    <div className="hidden h-7 w-px bg-[var(--lav-line)] sm:block" />

                    <div className="flex items-center gap-2">
                      <CircularProgressRing
                        percentage={approvalPct}
                        ariaLabel={`${approvalPct}% portfolio approved`}
                      />
                      <div>
                        <small className="block text-[9.5px] text-[#9b91a8]">
                          Portfolio progress
                        </small>
                        <b className="block text-[11px] font-bold text-[#211b2b]">
                          {approvedSlotsCount} of {PORTFOLIO_SLOTS_ORDER.length} approved
                        </b>
                      </div>
                    </div>
                  </section>

                  {/* 2x2 Portfolio Photo Studio */}
                  <section className="space-y-2.5">
                    <div className="flex flex-wrap items-center justify-between gap-2 px-0.5">
                      <div>
                        <h3 className="m-0 text-[13px] font-bold text-[#211b2b]">
                          Required portfolio photos
                        </h3>
                        <p className="mt-0.5 mb-0 text-[10.5px] text-[#9b91a8]">
                          Four photo slots · inspect, zoom or record a slot decision
                        </p>
                      </div>
                      <div className="hidden items-center gap-3 text-[10px] font-medium text-[#8b8196] sm:flex">
                        <span className="inline-flex items-center gap-1.5">
                          <i className="h-2 w-2 rounded-full bg-[#5c9c84]" aria-hidden="true" />
                          Approved
                        </span>
                        <span className="inline-flex items-center gap-1.5">
                          <i className="h-2 w-2 rounded-full bg-[#bd945b]" aria-hidden="true" />
                          Pending
                        </span>
                        <span className="inline-flex items-center gap-1.5">
                          <i className="h-2 w-2 rounded-full bg-[#c56f97]" aria-hidden="true" />
                          Re-upload
                        </span>
                      </div>
                    </div>

                    <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                      {PORTFOLIO_SLOTS_ORDER.map((slot) => {
                        const asset = detail.assets.find((a) => a.slot === slot);
                        return (
                          <PortfolioSlotCard
                            key={slot}
                            slot={slot}
                            asset={asset}
                            contestantName={detail.fullName || 'Contestant'}
                            purpose="PORTFOLIO_REVIEW_STUDIO"
                            isMutating={slotDecisionMutation.isPending}
                            onApprove={(target) =>
                              slotDecisionMutation.mutate({
                                assetId: target.id,
                                outcome: 'APPROVED',
                                expectedVersionId: target.currentVersionId ?? undefined,
                              })
                            }
                            onRequestReupload={(target) => {
                              setFeedbackModal({ asset: target, outcome: 'REUPLOAD_REQUESTED' });
                              setFeedbackText(target.reviewFeedback || '');
                              setReasonCode('');
                            }}
                            onReject={(target) => {
                              setFeedbackModal({ asset: target, outcome: 'REJECTED' });
                              setFeedbackText('');
                              setReasonCode('');
                            }}
                            onViewVersions={(target) => setVersionsModalAsset(target)}
                          />
                        );
                      })}
                    </div>

                    <div className="flex flex-wrap items-center justify-between gap-2 px-0.5 pt-0.5 text-[10px] text-[#9b91a8]">
                      <span>
                        {approvedSlotsCount} of {PORTFOLIO_SLOTS_ORDER.length} photo slots approved
                      </span>
                      <span>Protected preview · Ephemeral signed ticket stream</span>
                    </div>
                  </section>
                </>
              )}
            </div>
          </div>
        )}
      </div>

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
        eyebrow={feedbackModal ? PORTFOLIO_SLOT_LABELS[feedbackModal.asset.slot] : undefined}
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
              reasonCode: reasonCode.trim() || undefined,
              expectedVersionId: feedbackModal.asset.currentVersionId ?? undefined,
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
        eyebrow={versionsModalAsset ? PORTFOLIO_SLOT_LABELS[versionsModalAsset.slot] : undefined}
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
                  {v.validationState === 'FAILED' && v.validationFailureMessage && (
                    <p className="mt-1 mb-0 text-[11px] text-[#A24B47]">
                      {v.validationFailureCode ? `[${v.validationFailureCode}] ` : ''}
                      {v.validationFailureMessage}
                    </p>
                  )}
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
