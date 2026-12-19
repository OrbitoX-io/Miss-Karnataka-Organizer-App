'use client';

import React, { Suspense, useCallback, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import { ArrowRight, ArrowUpRight, Check, Lock, Search, UserCheck, Users } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { applicationsService } from '../../services/applications.service';
import { portfolioService } from '../../services/portfolio.service';
import { formatIstDate, formatIstDateTime, getInitials } from '../../lib/format';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import {
  KycProgressCard,
  KycStatusBadge,
  KycStatusTimeline,
  toCanonicalKycStatus,
} from '../../components/kyc/KycStatusBadge';
import { IdentityDecisionPanel } from '../../components/reviews/IdentityDecisionPanel';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { GlassPanel, StudioPageHeader } from '../../components/studio/StudioPrimitives';
import { getContestantCodeSummary, humanizeEnum } from '../contestants/contestant-labels';

type IdentityQueueFilter = 'all' | 'pending' | 'action';

const AVATAR_TONES = [
  'bg-gradient-to-br from-[#e7dafb] to-[#f6e1f2] text-[#654b8d]',
  'bg-gradient-to-br from-[#f7e3ef] to-[#f8e8d7] text-[#a16a8b]',
  'bg-gradient-to-br from-[#dfeafb] to-[#eee7fb] text-[#637cae]',
  'bg-gradient-to-br from-[#e1f2ec] to-[#f1edff] text-[#5d927d]',
  'bg-gradient-to-br from-[#f8e7d8] to-[#f7e5f0] text-[#a07862]',
  'bg-gradient-to-br from-[#e4e2fa] to-[#e0effa] text-[#6b70a7]',
] as const;

function IdentityVerificationInner() {
  const searchParams = useSearchParams();
  const initialAppId = searchParams.get('applicationId');
  const { user } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();

  const [onlyMine, setOnlyMine] = useState(false);
  const [queueSearch, setQueueSearch] = useState('');
  const [queueFilter, setQueueFilter] = useState<IdentityQueueFilter>('all');
  const [selectedAppId, setSelectedAppId] = useState<string | null>(initialAppId);
  const [docUnlocked, setDocUnlocked] = useState(false);

  const handleAccessChange = useCallback((granted: boolean) => {
    setDocUnlocked(granted);
  }, []);

  const queueQuery = useQuery({
    queryKey: ['admin', 'review-queue', selectedEditionId, 'identity', onlyMine ? user?.id : 'all'],
    queryFn: () =>
      portfolioService.getReviewQueue(selectedEditionId!, onlyMine ? user?.id : undefined),
    enabled: Boolean(selectedEditionId),
  });

  const fallbackAppsQuery = useQuery({
    queryKey: ['admin', 'applications', selectedEditionId, 'identity-fallback'],
    queryFn: () => applicationsService.listApplications(selectedEditionId!, { limit: 25 }),
    enabled: Boolean(selectedEditionId) && !onlyMine,
  });

  const queueList = useMemo(() => {
    const idQueue = (queueQuery.data ?? []).filter(
      (q) => q.assignmentType === 'IDENTITY_VERIFICATION' && q.application,
    );

    const queueMap = new Map<
      string,
      {
        id: string;
        fullName: string | null;
        contestantCode: string | null;
        applicationState?: string;
        identityVerificationState: string;
      }
    >();

    for (const q of idQueue) {
      queueMap.set(q.application!.id, {
        id: q.application!.id,
        fullName: q.application!.fullName,
        contestantCode: q.application!.contestantCode,
        identityVerificationState: q.application!.identityVerificationState,
      });
    }

    if (!onlyMine) {
      for (const a of fallbackAppsQuery.data?.items ?? []) {
        if (queueMap.has(a.id) || a.applicationState === 'WITHDRAWN') continue;
        if (a.applicationState === 'SUBMITTED' || a.identityVerificationState !== 'NOT_STARTED') {
          queueMap.set(a.id, {
            id: a.id,
            fullName: a.fullName ?? null,
            contestantCode: a.contestantCode ?? null,
            applicationState: a.applicationState,
            identityVerificationState: a.identityVerificationState,
          });
        }
      }
    }

    return Array.from(queueMap.values());
  }, [queueQuery.data, fallbackAppsQuery.data?.items, onlyMine]);

  const filteredQueue = useMemo(() => {
    const term = queueSearch.trim().toLowerCase();
    return queueList.filter((item) => {
      if (queueFilter === 'pending') {
        if (
          item.identityVerificationState !== 'PENDING_REVIEW' &&
          item.identityVerificationState !== 'UNDER_REVIEW'
        ) {
          return false;
        }
      } else if (queueFilter === 'action') {
        if (
          item.identityVerificationState !== 'REUPLOAD_REQUESTED' &&
          item.identityVerificationState !== 'REJECTED'
        ) {
          return false;
        }
      }
      if (!term) return true;
      return `${item.fullName ?? ''} ${item.contestantCode ?? ''} ${item.id}`
        .toLowerCase()
        .includes(term);
    });
  }, [queueList, queueFilter, queueSearch]);

  const waitingCount = useMemo(
    () =>
      queueList.filter(
        (item) =>
          item.identityVerificationState === 'PENDING_REVIEW' ||
          item.identityVerificationState === 'UNDER_REVIEW',
      ).length,
    [queueList],
  );

  useEffect(() => {
    setSelectedAppId(initialAppId);
  }, [selectedEditionId, initialAppId]);

  useEffect(() => {
    if (initialAppId) {
      setSelectedAppId(initialAppId);
      return;
    }
    if (
      filteredQueue.length > 0 &&
      (!selectedAppId || !filteredQueue.some((item) => item.id === selectedAppId))
    ) {
      setSelectedAppId(filteredQueue[0].id);
    }
  }, [initialAppId, selectedAppId, filteredQueue]);

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, selectedAppId!),
    enabled: Boolean(selectedEditionId && selectedAppId),
  });

  const detail = detailQuery.data;
  const idAsset = detail?.assets.find((a) => a.slot === 'IDENTITY_DOCUMENT');

  const activeIndex = filteredQueue.findIndex((item) => item.id === selectedAppId);
  const nextApplicant =
    activeIndex >= 0 && activeIndex < filteredQueue.length - 1
      ? filteredQueue[activeIndex + 1]
      : filteredQueue.length > 1 && activeIndex === filteredQueue.length - 1
        ? filteredQueue[0]
        : null;

  const isDecisionRecorded = Boolean(
    detail &&
    (detail.identityVerificationState === 'VERIFIED' ||
      detail.identityVerificationState === 'REJECTED' ||
      detail.identityVerificationState === 'REUPLOAD_REQUESTED'),
  );
  const currentStep = isDecisionRecorded ? 3 : docUnlocked ? 2 : 1;

  const kycReviews = useMemo(
    () => (detail?.reviews ?? []).filter((r) => r.scope === 'IDENTITY'),
    [detail?.reviews],
  );

  const rightRail =
    !selectedEditionId || !detail ? undefined : (
      <>
        <GlassPanel
          title="Applicant record"
          action={
            <Link
              href={`/contestants/${detail.id}`}
              className="inline-flex items-center gap-0.5 text-[10.5px] font-bold text-[#7c56c7] no-underline hover:underline"
            >
              <span>Full profile</span>
              <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
            </Link>
          }
        >
          <div className="divide-y divide-[var(--lav-line)]">
            {[
              {
                label: 'Legal full name',
                value: detail.fullName || '—',
                set: Boolean(detail.fullName),
              },
              {
                label: 'Date of birth',
                value: formatIstDate(detail.dateOfBirth),
                set: Boolean(detail.dateOfBirth),
              },
              {
                label: 'Birth district',
                value: detail.birthDistrict?.name || '—',
                set: Boolean(detail.birthDistrict?.name),
              },
              {
                label: 'Native district',
                value: detail.nativeDistrict?.name || '—',
                set: Boolean(detail.nativeDistrict?.name),
              },
            ].map((row) => (
              <div
                key={row.label}
                className="flex items-center justify-between gap-2 py-2 first:pt-0 last:pb-0"
              >
                <div className="min-w-0">
                  <span className="block text-[9.5px] text-[#9b91a8]">{row.label}</span>
                  <strong className="mt-0.5 block truncate text-[11px] font-bold text-[#241d30]">
                    {row.value}
                  </strong>
                </div>
                <span
                  className={`shrink-0 rounded-full px-2 py-0.5 text-[9px] font-extrabold tracking-[0.05em] uppercase ${
                    row.set ? 'bg-[#edf6ef] text-[#458a6d]' : 'bg-[#fbf3e5] text-[#a17a3d]'
                  }`}
                >
                  {row.set ? 'Recorded' : 'Missing'}
                </span>
              </div>
            ))}
          </div>

          <div className="mt-3 grid grid-cols-2 gap-2">
            <div className="rounded-[11px] border border-[var(--lav-line)] bg-[#faf8fc] p-2.5">
              <small className="block text-[9px] text-[#a29aaa]">Document type</small>
              <b className="mt-0.5 block truncate text-[10.5px] font-bold text-[#241d30]">
                {detail.privateDetails?.idDocumentType ||
                  detail.profileKyc?.documentType ||
                  'Pending'}
              </b>
            </div>
            <div className="rounded-[11px] border border-[var(--lav-line)] bg-[#faf8fc] p-2.5">
              <small className="block text-[9px] text-[#a29aaa]">Masked number</small>
              <b className="mt-0.5 block truncate font-mono text-[10.5px] font-bold text-[#241d30]">
                {detail.privateDetails?.maskedIdNumber || detail.profileKyc?.maskedIdNumber || '—'}
              </b>
            </div>
          </div>

          <p className="mt-3 mb-0 rounded-[11px] border border-[var(--lav-line)] bg-[#faf8fc] p-2.5 text-[10px] leading-relaxed text-[#8d849a]">
            <strong className="text-[#5e4d73]">Reviewer guidance:</strong> Compare only the
            submitted document and application details. This review does not perform an external
            government database lookup.
          </p>
        </GlassPanel>

        {detail.profileKyc && (
          <GlassPanel title="Profile vs. application KYC">
            <div className="space-y-2">
              <KycProgressCard
                title="Contestant Profile KYC"
                status={detail.profileKyc.kycStatus}
                documentType={detail.profileKyc.documentType}
                maskedIdNumber={detail.profileKyc.maskedIdNumber}
                versionNumber={detail.profileKyc.currentVersionNumber}
                timestampLabel={
                  detail.profileKyc.verifiedAt
                    ? `Verified ${formatIstDateTime(detail.profileKyc.verifiedAt)}`
                    : detail.profileKyc.updatedAt
                      ? `Updated ${formatIstDateTime(detail.profileKyc.updatedAt)}`
                      : undefined
                }
                feedback={detail.profileKyc.reviewNotes}
              />
              <KycProgressCard
                title="Application Evidence"
                status={detail.kycStatus ?? detail.identityVerificationState}
                documentType={detail.privateDetails?.idDocumentType}
                maskedIdNumber={detail.privateDetails?.maskedIdNumber}
                versionNumber={idAsset?.currentVersionNumber}
                timestampLabel={
                  detail.privateDetails?.idVerifiedAt
                    ? `Verified ${formatIstDateTime(detail.privateDetails.idVerifiedAt)}`
                    : idAsset?.updatedAt
                      ? `Updated ${formatIstDateTime(idAsset.updatedAt)}`
                      : undefined
                }
                feedback={detail.privateDetails?.idVerificationNotes}
              />
            </div>
          </GlassPanel>
        )}

        <GlassPanel
          title="Verification history"
          action={
            <span className="rounded-full bg-[#f3edff] px-2 py-0.5 text-[9.5px] font-bold text-[#7553ad] tabular-nums">
              {kycReviews.length} {kycReviews.length === 1 ? 'event' : 'events'}
            </span>
          }
        >
          <KycStatusTimeline
            items={kycReviews.map((r) => ({
              id: r.id,
              title: humanizeEnum(r.outcome),
              detail: r.notes,
              status: r.outcome,
              createdAt: r.createdAt,
            }))}
          />
          <div className="mt-3 border-t border-[var(--lav-line)] pt-2.5">
            <Link
              href="/audit-logs"
              className="inline-flex items-center gap-1 text-[10.5px] font-bold text-[#7c56c7] no-underline hover:underline"
            >
              <span>View full audit history</span>
              <ArrowRight className="h-3 w-3" aria-hidden="true" />
            </Link>
          </div>
        </GlassPanel>
      </>
    );

  return (
    <OrganizerAppShell section="KYC Verification" rightRail={rightRail}>
      <div className="space-y-3.5">
        <StudioPageHeader
          eyebrow={
            selectedEdition
              ? `${selectedEdition.editionLabel} · PRIVATE DOCUMENT REVIEW`
              : 'PRIVATE DOCUMENT REVIEW · ACCESS IS AUDIT LOGGED'
          }
          title="KYC Verification"
          description="Verify submitted identity evidence against the contestant record. Review one applicant at a time."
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
                <span>{onlyMine ? 'Assigned to me' : 'All assigned reviews'}</span>
              </button>
              {nextApplicant && (
                <button
                  type="button"
                  onClick={() => setSelectedAppId(nextApplicant.id)}
                  className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
                >
                  <span>Next applicant</span>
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
            description="Choose a Miss Karnataka edition from the top bar to view pending identity verifications."
          />
        ) : (
          <>
            {/* Restricted Vault Banner */}
            <div className="flex flex-wrap items-center gap-3 rounded-[17px] border border-white/95 bg-gradient-to-r from-white/85 to-[#f9f5ff]/80 px-3.5 py-2.5 shadow-[0_8px_24px_rgba(118,97,165,0.06)]">
              <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-[11px] bg-[#eee7fb] text-[#7c56c7]">
                <Lock className="h-4 w-4" aria-hidden="true" />
              </span>
              <div className="min-w-0 flex-1">
                <b className="block text-[11px] font-bold text-[#4e3e63]">
                  Restricted identity vault
                </b>
                <span className="mt-0.5 block text-[10px] leading-snug text-[#8f859b]">
                  Document previews open through short-lived decryption tickets recorded in{' '}
                  <code>AssetAccessLog</code>. No document is cached in browser storage.
                </span>
              </div>
              <span className="hidden rounded-full border border-[#e6dcf0] bg-[#f0eaf8] px-2.5 py-1 text-[9px] font-extrabold tracking-[0.08em] text-[#7c5cb3] uppercase sm:inline-block">
                PRIVATE · AUDITED
              </span>
            </div>

            {/* 3-Step Review Stepper */}
            <div
              aria-label="Review process"
              className="flex flex-wrap items-center justify-between gap-2 rounded-[16px] border border-white/95 bg-white/60 px-3 py-2.5 sm:flex-nowrap sm:px-3.5"
            >
              {[
                { num: 1, label: 'Authorize access' },
                { num: 2, label: 'Inspect evidence' },
                { num: 3, label: 'Record decision' },
              ].map((step, i) => {
                const done = currentStep > step.num;
                const active = currentStep === step.num;
                return (
                  <React.Fragment key={step.num}>
                    {i > 0 && (
                      <span className="hidden h-px min-w-[12px] flex-1 bg-[#e9e2f1] sm:block" />
                    )}
                    <div
                      className={`flex items-center gap-1.5 text-[10.5px] font-bold whitespace-nowrap ${
                        done ? 'text-[#458a6d]' : active ? 'text-[#6f49b7]' : 'text-[#a49bad]'
                      }`}
                    >
                      <span
                        className={`flex h-5 w-5 items-center justify-center rounded-full text-[9.5px] font-extrabold ${
                          done
                            ? 'bg-[#e6f4eb] text-[#458a6d]'
                            : active
                              ? 'bg-[#eee6fc] text-[#6f49b7]'
                              : 'bg-[#f0edf5] text-[#93889e]'
                        }`}
                      >
                        {done ? <Check className="h-3 w-3" aria-hidden="true" /> : step.num}
                      </span>
                      <span>{step.label}</span>
                    </div>
                  </React.Fragment>
                );
              })}
            </div>

            {/* Queue + Inspection Workspace */}
            <div className="grid grid-cols-1 gap-3.5 lg:grid-cols-[232px_minmax(0,1fr)] lg:items-start">
              {/* Left Identity Queue */}
              <aside
                aria-label="Identity queue"
                className="mk-glass-panel flex min-w-0 flex-col rounded-[21px] p-3.5"
              >
                <div className="flex items-start justify-between gap-2 border-b border-[var(--lav-line)] pb-3">
                  <div className="min-w-0">
                    <h2 className="m-0 text-[13.5px] font-bold text-[#211b2b]">Identity queue</h2>
                    <p className="mt-0.5 mb-0 text-[10px] text-[#a098a8]">
                      Applicants needing KYC review
                    </p>
                  </div>
                  <span className="shrink-0 rounded-full bg-[#f3edff] px-2 py-0.5 text-[9.5px] font-bold text-[#6f49b7] tabular-nums">
                    {waitingCount} waiting
                  </span>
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
                    placeholder="Search name or code…"
                    aria-label="Search identity queue"
                    className="h-8 w-full rounded-[10px] border border-[#eee8f3] bg-[#f8f5fb] pr-2.5 pl-8 text-[11px] text-[#241d30] placeholder-[#a89eb4] outline-none focus:border-[#d6c2ef] focus:bg-white"
                  />
                </div>

                <div
                  role="group"
                  aria-label="Identity queue filters"
                  className="mt-2.5 flex flex-wrap gap-1.5"
                >
                  {(
                    [
                      { key: 'all', label: 'All' },
                      { key: 'pending', label: 'Pending' },
                      { key: 'action', label: 'Action needed' },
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
                  </div>
                ) : filteredQueue.length === 0 ? (
                  <div className="py-6 text-center text-[11px] text-[#9b91a8]">
                    No identity verification records match this filter.
                  </div>
                ) : (
                  <div className="mt-3 flex gap-2 overflow-x-auto pb-1 lg:grid lg:max-h-[540px] lg:gap-1.5 lg:overflow-x-visible lg:overflow-y-auto lg:pr-0.5">
                    {filteredQueue.map((item, idx) => {
                      const active = item.id === selectedAppId;
                      const toneClass = AVATAR_TONES[idx % AVATAR_TONES.length];
                      const dotClass =
                        item.identityVerificationState === 'VERIFIED'
                          ? 'bg-[#5c9c84]'
                          : item.identityVerificationState === 'REUPLOAD_REQUESTED' ||
                              item.identityVerificationState === 'REJECTED'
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
                              {getContestantCodeSummary(item).label}
                            </small>
                          </div>
                          <span
                            aria-label={humanizeEnum(item.identityVerificationState)}
                            className={`h-2 w-2 shrink-0 rounded-full ${dotClass}`}
                          />
                        </button>
                      );
                    })}
                  </div>
                )}

                <div className="mt-3 flex items-center justify-between gap-2 border-t border-[var(--lav-line)] pt-2.5 text-[10.5px] text-[#9b91a8]">
                  <span>{filteredQueue.length} applicants</span>
                  <span className="font-semibold text-[#6e5f80]">Queue live</span>
                </div>
              </aside>

              {/* Center Inspection & Decision Column */}
              <div className="min-w-0 space-y-3.5">
                {!selectedAppId ? (
                  <EmptyState
                    showPalace
                    title="No applicant selected"
                    description="Choose an applicant from the queue to inspect their encrypted identity document."
                  />
                ) : detailQuery.isLoading ? (
                  <LoadingSkeleton className="h-80" />
                ) : detailQuery.error ? (
                  <ErrorState
                    error={detailQuery.error}
                    onRetry={() => void detailQuery.refetch()}
                  />
                ) : !detail ? null : (
                  <>
                    {/* Applicant Summary Strip */}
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
                          {detail.dateOfBirth ? ` · DOB ${formatIstDate(detail.dateOfBirth)}` : ''}
                        </p>
                      </div>
                      <KycStatusBadge
                        status={
                          detail.kycStatus ??
                          toCanonicalKycStatus(detail.identityVerificationState, {
                            hasAsset: Boolean(idAsset),
                            assetState: idAsset?.state,
                            hasMaskedNumber: Boolean(detail.privateDetails?.maskedIdNumber),
                          })
                        }
                      />
                    </section>

                    <IdentityDecisionPanel
                      editionId={selectedEditionId!}
                      app={detail}
                      identityAsset={idAsset}
                      defaultPurpose="Official KYC verification check"
                      title="Identity document"
                      onAccessStateChange={handleAccessChange}
                    />
                  </>
                )}
              </div>
            </div>
          </>
        )}
      </div>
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
