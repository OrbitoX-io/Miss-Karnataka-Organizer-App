'use client';

import React, { Suspense, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import {
  ArrowUpRight,
  Award,
  BadgeCheck,
  Clock,
  FilterX,
  Images,
  Search,
  ShieldCheck,
  SlidersHorizontal,
  Users,
} from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useAuth } from '../../providers/auth-provider';
import { applicationsService } from '../../services/applications.service';
import { editionsService } from '../../services/editions.service';
import { reportsService } from '../../services/reports.service';
import { selectionService } from '../../services/selection.service';
import type {
  ApplicationReviewState,
  ApplicationState,
  IdentityFilterValue,
  IdentityVerificationState,
  PaymentState,
} from '../../services/api/types';
import { formatRelativeTime, getInitials } from '../../lib/format';
import { KycStatusBadge, toCanonicalKycStatus } from '../../components/kyc/KycStatusBadge';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  EmptyState,
  ErrorState,
  LoadingSkeleton,
  TableSkeleton,
} from '../../components/feedback/States';
import { DateField } from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import {
  CircularProgressRing,
  DirectoryPagination,
  DistrictBreakdownList,
  GlassPanel,
  StudioDropdown,
  StudioPageHeader,
  StudioStatCard,
} from '../../components/studio/StudioPrimitives';
import {
  APPLICATION_STATE_OPTIONS,
  getContestantCodeSummary,
  IDENTITY_STATE_OPTIONS,
  PAYMENT_STATE_OPTIONS,
  REVIEW_STATE_OPTIONS,
} from '../contestants/contestant-labels';

const AVATAR_TONES = [
  'bg-gradient-to-br from-[#e7dafb] to-[#f6e1f2] text-[#654b8d]',
  'bg-gradient-to-br from-[#f7e3ef] to-[#f8e8d7] text-[#a16a8b]',
  'bg-gradient-to-br from-[#dfeafb] to-[#eee7fb] text-[#637cae]',
  'bg-gradient-to-br from-[#e1f2ec] to-[#f1edff] text-[#5d927d]',
  'bg-gradient-to-br from-[#f8e7d8] to-[#f7e5f0] text-[#a07862]',
  'bg-gradient-to-br from-[#e4e2fa] to-[#e0effa] text-[#6b70a7]',
] as const;

function ApplicationsListInner({ mode }: { mode: 'contestants' | 'applications' }) {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();

  const canReadDashboard = hasCapability('DASHBOARD_READ');
  const canReadAnalytics = hasCapability('REPORT_READ');
  const canReadStages = hasCapability('SELECTION_READ');
  const canReviewPortfolio =
    hasCapability('PORTFOLIO_REVIEW') || hasCapability('REVIEW_QUEUE_READ');
  const canVerifyKyc = hasCapability('IDENTITY_DOCUMENT_READ') || hasCapability('IDENTITY_VERIFY');

  const [search, setSearch] = useState(searchParams.get('search') ?? '');
  const [debouncedSearch, setDebouncedSearch] = useState(searchParams.get('search') ?? '');
  const [appState, setAppState] = useState<ApplicationState | ''>(
    (searchParams.get('applicationState') as ApplicationState) || '',
  );
  const [reviewState, setReviewState] = useState<ApplicationReviewState | ''>(
    (searchParams.get('reviewState') as ApplicationReviewState) || '',
  );
  const [districtId, setDistrictId] = useState(searchParams.get('districtId') ?? '');
  const [paymentState, setPaymentState] = useState<PaymentState | ''>(
    (searchParams.get('paymentState') as PaymentState) || '',
  );
  const [identityState, setIdentityState] = useState<IdentityFilterValue | ''>(
    (searchParams.get('identityVerificationState') as IdentityFilterValue) || '',
  );
  const [selectionStageId, setSelectionStageId] = useState(
    searchParams.get('selectionStageId') ?? '',
  );
  const [createdFrom, setCreatedFrom] = useState(searchParams.get('createdFrom') ?? '');
  const [createdTo, setCreatedTo] = useState(searchParams.get('createdTo') ?? '');
  const [cursorStack, setCursorStack] = useState<string[]>([]);

  const advancedFilterCount = [
    districtId,
    paymentState,
    selectionStageId,
    createdFrom,
    createdTo,
  ].filter(Boolean).length;

  const [filtersExpanded, setFiltersExpanded] = useState(advancedFilterCount > 0);
  const currentCursor = cursorStack[cursorStack.length - 1];

  const dashboardQuery = useQuery({
    queryKey: ['admin', 'dashboard', selectedEditionId],
    queryFn: () => applicationsService.getDashboard(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadDashboard,
    staleTime: 30_000,
  });

  const analyticsOverviewQuery = useQuery({
    queryKey: ['admin', 'analytics', 'overview', selectedEditionId],
    queryFn: () => reportsService.getAnalyticsOverview(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
    staleTime: 30_000,
  });

  const analyticsDistrictsQuery = useQuery({
    queryKey: ['admin', 'analytics', 'districts', selectedEditionId],
    queryFn: () => reportsService.getDistrictAnalytics(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
    staleTime: 60_000,
  });

  const districtsQuery = useQuery({
    queryKey: ['public', 'districts'],
    queryFn: () => editionsService.listDistricts(),
    staleTime: 60 * 60 * 1000,
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadStages,
  });

  useEffect(() => {
    const t = window.setTimeout(() => {
      setDebouncedSearch(search);
      setCursorStack([]);
    }, 300);
    return () => window.clearTimeout(t);
  }, [search]);

  const urlSearch = searchParams.get('search') ?? '';
  useEffect(() => {
    setSearch((prev) => (prev === urlSearch ? prev : urlSearch));
    setDebouncedSearch((prev) => (prev === urlSearch ? prev : urlSearch));
  }, [urlSearch]);

  useEffect(() => {
    setCursorStack([]);
  }, [selectedEditionId]);

  useEffect(() => {
    const params = new URLSearchParams();
    if (debouncedSearch.trim()) params.set('search', debouncedSearch.trim());
    if (appState) params.set('applicationState', appState);
    if (reviewState) params.set('reviewState', reviewState);
    if (districtId) params.set('districtId', districtId);
    if (paymentState) params.set('paymentState', paymentState);
    if (identityState) params.set('identityVerificationState', identityState);
    if (selectionStageId) params.set('selectionStageId', selectionStageId);
    if (createdFrom) params.set('createdFrom', createdFrom);
    if (createdTo) params.set('createdTo', createdTo);
    const qs = params.toString();
    const targetBase = mode === 'contestants' ? '/contestants' : '/applications';
    router.replace(`${targetBase}${qs ? `?${qs}` : ''}`, { scroll: false });
  }, [
    debouncedSearch,
    appState,
    reviewState,
    districtId,
    paymentState,
    identityState,
    selectionStageId,
    createdFrom,
    createdTo,
    mode,
    router,
  ]);

  const hasAnyFilter = Boolean(
    search ||
    appState ||
    reviewState ||
    districtId ||
    paymentState ||
    identityState ||
    selectionStageId ||
    createdFrom ||
    createdTo,
  );

  function clearAllFilters() {
    setSearch('');
    setDebouncedSearch('');
    setAppState('');
    setReviewState('');
    setDistrictId('');
    setPaymentState('');
    setIdentityState('');
    setSelectionStageId('');
    setCreatedFrom('');
    setCreatedTo('');
    setCursorStack([]);
  }

  const query = useQuery({
    queryKey: [
      'admin',
      'applications',
      selectedEditionId,
      debouncedSearch,
      appState,
      reviewState,
      districtId,
      paymentState,
      identityState,
      selectionStageId,
      createdFrom,
      createdTo,
      currentCursor,
    ],
    queryFn: () =>
      applicationsService.listApplications(selectedEditionId!, {
        search: debouncedSearch || undefined,
        applicationState: appState || undefined,
        reviewState: reviewState || undefined,
        districtId: districtId || undefined,
        paymentState: paymentState || undefined,
        identityVerificationState:
          (identityState as IdentityVerificationState | undefined) || undefined,
        selectionStageId: selectionStageId || undefined,
        createdFrom: createdFrom
          ? new Date(`${createdFrom}T00:00:00+05:30`).toISOString()
          : undefined,
        createdTo: createdTo ? new Date(`${createdTo}T23:59:59+05:30`).toISOString() : undefined,
        cursor: currentCursor,
        limit: 20,
      }),
    enabled: Boolean(selectedEditionId),
  });

  const dashboard = dashboardQuery.data;
  const overview = analyticsOverviewQuery.data;

  const totalContestants = overview?.totalApplications ?? dashboard?.totalApplications ?? 0;
  const submittedCount = overview?.submittedCount ?? dashboard?.submittedCount ?? 0;
  const pendingReviewCount = dashboard?.pendingReviewCount ?? overview?.pendingReviewCount ?? 0;
  const pendingIdCount = dashboard?.pendingIdCount ?? overview?.pendingIdentityCount ?? 0;
  const actionRequiredCount =
    dashboard?.actionRequiredCount ?? overview?.byReviewState?.ACTION_REQUIRED ?? 0;
  const needAttentionCount = pendingReviewCount + actionRequiredCount;
  const verifiedCount = overview?.verifiedCount ?? dashboard?.verifiedCount ?? 0;
  const pendingSelectionCount = dashboard?.pendingSelectionCount ?? 0;
  const statsLoading = dashboardQuery.isLoading || analyticsOverviewQuery.isLoading;

  const reviewProgressPct = useMemo(() => {
    if (submittedCount <= 0) return 0;
    const processed = Math.max(0, submittedCount - pendingReviewCount);
    return Math.min(100, Math.round((processed / submittedCount) * 100));
  }, [submittedCount, pendingReviewCount]);

  const items = query.data?.items ?? [];
  const sectionLabel = mode === 'contestants' ? 'Contestants' : 'Applications';

  const rightRail = !selectedEditionId ? undefined : (
    <>
      <div className="px-0.5">
        <h2 className="m-0 text-[14px] font-bold text-[#211b2b]">Review overview</h2>
        <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">Active queues for this edition.</p>
      </div>

      <GlassPanel
        title="Review progress"
        action={
          <Link
            href="/contestants?applicationState=SUBMITTED"
            className="text-[10px] font-bold text-[#8a69b8] no-underline hover:underline"
          >
            View roster
          </Link>
        }
      >
        <div className="flex items-center gap-3 pb-3 border-b border-[var(--lav-line)]">
          <CircularProgressRing
            percentage={reviewProgressPct}
            ariaLabel={`Submitted review progress ${reviewProgressPct}%`}
          />
          <div className="min-w-0">
            <b className="block text-[12px] font-bold text-[#211b2b]">Applications reviewed</b>
            <span className="mt-0.5 block text-[10.5px] leading-snug text-[#8c849a]">
              {submittedCount > 0
                ? `${Math.max(0, submittedCount - pendingReviewCount)} of ${submittedCount} submitted profiles reviewed.`
                : 'No submitted applications yet.'}
            </span>
          </div>
        </div>

        <div className="mt-1 divide-y divide-[var(--lav-line)]">
          {canReviewPortfolio && (
            <Link
              href="/portfolio-review"
              className="flex items-center gap-2.5 py-2.5 no-underline transition-opacity hover:opacity-80"
            >
              <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] bg-[#f1eaff] text-[#8b67bd]">
                <Images className="h-3.5 w-3.5" aria-hidden="true" />
              </span>
              <div className="min-w-0 flex-1">
                <b className="block text-[11px] font-bold text-[#211b2b]">Portfolio review</b>
                <small className="block text-[9.5px] text-[#8c849a]">
                  Awaiting photo decisions
                </small>
              </div>
              <strong className="text-[13px] font-extrabold text-[#5b4b70] tabular-nums">
                {statsLoading ? '—' : pendingReviewCount}
              </strong>
            </Link>
          )}
          {canVerifyKyc && (
            <Link
              href="/identity-verification"
              className="flex items-center gap-2.5 py-2.5 no-underline transition-opacity hover:opacity-80"
            >
              <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] bg-[#faeafa] text-[#be78b4]">
                <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
              </span>
              <div className="min-w-0 flex-1">
                <b className="block text-[11px] font-bold text-[#211b2b]">KYC verification</b>
                <small className="block text-[9.5px] text-[#8c849a]">
                  Awaiting identity review
                </small>
              </div>
              <strong className="text-[13px] font-extrabold text-[#5b4b70] tabular-nums">
                {statsLoading ? '—' : pendingIdCount}
              </strong>
            </Link>
          )}
          {canReadStages && (
            <Link
              href="/selection"
              className="flex items-center gap-2.5 py-2.5 no-underline transition-opacity hover:opacity-80"
            >
              <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] bg-[#e9f6f0] text-[#5b9b83]">
                <Award className="h-3.5 w-3.5" aria-hidden="true" />
              </span>
              <div className="min-w-0 flex-1">
                <b className="block text-[11px] font-bold text-[#211b2b]">Selection placement</b>
                <small className="block text-[9.5px] text-[#8c849a]">Verified awaiting stage</small>
              </div>
              <strong className="text-[13px] font-extrabold text-[#5b4b70] tabular-nums">
                {statsLoading ? '—' : pendingSelectionCount}
              </strong>
            </Link>
          )}
        </div>
      </GlassPanel>

      {canReadAnalytics && (
        <GlassPanel
          title="Top districts"
          action={
            <Link
              href="/reports"
              className="text-[10px] font-bold text-[#8a69b8] no-underline hover:underline"
            >
              Explore
            </Link>
          }
        >
          {analyticsDistrictsQuery.isLoading ? (
            <LoadingSkeleton className="h-24" />
          ) : analyticsDistrictsQuery.error ? (
            <ErrorState
              title="Unable to load districts"
              error={analyticsDistrictsQuery.error}
              onRetry={() => void analyticsDistrictsQuery.refetch()}
            />
          ) : (
            <DistrictBreakdownList
              districts={analyticsDistrictsQuery.data?.districts ?? []}
              totalApplications={analyticsDistrictsQuery.data?.totalApplications ?? 0}
              maxItems={5}
            />
          )}
        </GlassPanel>
      )}

      {(canReviewPortfolio || canVerifyKyc) && (
        <GlassPanel title="Quick access">
          <div className="space-y-2">
            {canReviewPortfolio && (
              <Link
                href="/portfolio-review"
                className="flex items-center gap-2.5 rounded-[12px] bg-[#f8f5fb]/90 p-2.5 no-underline transition-colors hover:bg-[#f1eaff]"
              >
                <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] bg-white text-[#8b68bc]">
                  <Images className="h-3.5 w-3.5" aria-hidden="true" />
                </span>
                <div className="min-w-0 flex-1">
                  <b className="block text-[11px] font-bold text-[#211b2b]">Portfolio queue</b>
                  <small className="block text-[9.5px] text-[#8c849a]">
                    Review contestant photos
                  </small>
                </div>
                <em className="not-italic text-[12px] font-extrabold text-[#75549f] tabular-nums">
                  {statsLoading ? '—' : pendingReviewCount}
                </em>
              </Link>
            )}
            {canVerifyKyc && (
              <Link
                href="/identity-verification"
                className="flex items-center gap-2.5 rounded-[12px] bg-[#f8f5fb]/90 p-2.5 no-underline transition-colors hover:bg-[#f1eaff]"
              >
                <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] bg-white text-[#8b68bc]">
                  <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
                </span>
                <div className="min-w-0 flex-1">
                  <b className="block text-[11px] font-bold text-[#211b2b]">KYC queue</b>
                  <small className="block text-[9.5px] text-[#8c849a]">
                    Verify identity documents
                  </small>
                </div>
                <em className="not-italic text-[12px] font-extrabold text-[#75549f] tabular-nums">
                  {statsLoading ? '—' : pendingIdCount}
                </em>
              </Link>
            )}
          </div>
        </GlassPanel>
      )}
    </>
  );

  return (
    <OrganizerAppShell section={sectionLabel} rightRail={rightRail}>
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={
            selectedEdition
              ? `${selectedEdition.editionLabel} · CONTESTANT ROSTER`
              : 'CONTESTANT ROSTER'
          }
          title={mode === 'contestants' ? 'Contestants Directory' : 'Applications Queue'}
          description={
            mode === 'contestants'
              ? 'Find profiles, track application progress, review KYC & 4-slot portfolios, and record application decisions.'
              : 'Filter submitted and in-progress applications, inspect KYC status and review readiness, and open contestant files.'
          }
          actions={
            <>
              <Link
                href="/portfolio-review"
                className="inline-flex h-9 items-center gap-1.5 rounded-[11px] border border-white/95 bg-white/85 px-3 text-[11px] font-bold text-[#6f5d85] no-underline shadow-[0_5px_14px_rgba(92,72,130,0.04)] transition-colors hover:bg-white hover:text-[#211b2b]"
              >
                <Images className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                <span>Portfolio Queue</span>
              </Link>
              <Link
                href="/identity-verification"
                className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white no-underline shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
              >
                <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
                <span>KYC Queue</span>
                <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
              </Link>
            </>
          }
        />

        {!selectedEditionId ? (
          <EmptyState
            showPalace
            title="Select an edition"
            description="Choose a Miss Karnataka edition from the top bar to view contestant applications."
          />
        ) : (
          <div className="space-y-4">
            {/* 3 Summary Cards */}
            <section
              aria-label="Contestant overview"
              className="grid grid-cols-1 gap-2.5 sm:grid-cols-3"
            >
              <StudioStatCard
                label="Total contestants"
                value={totalContestants.toLocaleString('en-IN')}
                note="Across this edition"
                icon={<Users className="h-4 w-4" />}
                tone="violet"
                loading={statsLoading}
              />
              <StudioStatCard
                label="Need attention"
                value={needAttentionCount.toLocaleString('en-IN')}
                note="Pending review or action"
                icon={<Clock className="h-4 w-4" />}
                tone="rose"
                loading={statsLoading}
              />
              <StudioStatCard
                label="Application verified"
                value={verifiedCount.toLocaleString('en-IN')}
                note="Ready for next stage"
                icon={<BadgeCheck className="h-4 w-4" />}
                tone="green"
                loading={statsLoading}
              />
            </section>

            {/* Unified Lavender Contestant Directory */}
            <GlassPanel noPadding className="overflow-visible pb-0">
              <div className="flex flex-wrap items-start justify-between gap-3 rounded-t-[21px] border-b border-[var(--lav-line)] px-4 py-3.5">
                <div className="min-w-0">
                  <h2 className="m-0 text-[14px] font-bold tracking-[-0.015em] text-[#211b2b]">
                    Contestant directory
                  </h2>
                  <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                    {query.isLoading
                      ? 'Loading contestant profiles…'
                      : `Showing ${items.length} profile${items.length === 1 ? '' : 's'} · ${selectedEdition?.title ?? 'Selected edition'}`}
                  </p>
                </div>

                <div className="flex w-full flex-wrap items-center gap-1.5 lg:w-auto lg:justify-end">
                  <div className="relative w-full sm:w-44">
                    <Search
                      className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-[#9d92aa]"
                      aria-hidden="true"
                    />
                    <input
                      type="search"
                      value={search}
                      onChange={(e) => setSearch(e.target.value)}
                      placeholder="Search code or name…"
                      aria-label="Search contestants by code or name"
                      className="h-8 w-full rounded-[10px] border border-[#eee8f3] bg-[#f8f5fb] pr-2.5 pl-8 text-[11px] font-medium text-[#3b304c] placeholder-[#a89eb4] outline-none transition-colors focus:border-[#d6c2ef] focus:bg-white"
                    />
                  </div>

                  <StudioDropdown
                    ariaLabel="Filter by application state"
                    value={appState}
                    onChange={(nextVal) => {
                      setAppState(nextVal as ApplicationState | '');
                      setCursorStack([]);
                    }}
                    options={[
                      { value: '', label: 'Application · All' },
                      ...APPLICATION_STATE_OPTIONS,
                    ]}
                    className="w-full sm:w-[152px]"
                  />

                  <StudioDropdown
                    ariaLabel="Filter by review state"
                    value={reviewState}
                    onChange={(nextVal) => {
                      setReviewState(nextVal as ApplicationReviewState | '');
                      setCursorStack([]);
                    }}
                    options={[{ value: '', label: 'Review · All' }, ...REVIEW_STATE_OPTIONS]}
                    className="w-full sm:w-[144px]"
                    menuAlign="right"
                  />

                  <StudioDropdown
                    ariaLabel="Filter by KYC verification state"
                    value={identityState}
                    onChange={(nextVal) => {
                      setIdentityState(nextVal as IdentityFilterValue | '');
                      setCursorStack([]);
                    }}
                    options={[{ value: '', label: 'KYC · All' }, ...IDENTITY_STATE_OPTIONS]}
                    className="w-full sm:w-[140px]"
                    menuAlign="right"
                  />

                  <button
                    type="button"
                    aria-expanded={filtersExpanded}
                    onClick={() => setFiltersExpanded((v) => !v)}
                    className={`inline-flex h-8 items-center gap-1.5 rounded-[10px] border px-2.5 text-[11px] font-bold transition-colors ${filtersExpanded || advancedFilterCount > 0
                      ? 'border-[#d6c2ef] bg-[#f4effb] text-[#6f49b7]'
                      : 'border-[#eae3f0] bg-white text-[#6e5f80] hover:bg-[#faf7fd]'
                      }`}
                  >
                    <SlidersHorizontal className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                    More Filters{advancedFilterCount > 0 ? ` (${advancedFilterCount})` : ''}
                  </button>

                  {hasAnyFilter && (
                    <button
                      type="button"
                      onClick={clearAllFilters}
                      className="inline-flex h-8 items-center gap-1 rounded-[10px] border border-[#eae3f0] bg-white px-2.5 text-[11px] font-semibold text-[#6e5f80] transition-colors hover:bg-[#faf7fd]"
                    >
                      <FilterX className="h-3 w-3" aria-hidden="true" />
                      Clear
                    </button>
                  )}
                </div>
              </div>

              {filtersExpanded && (
                <div className="grid grid-cols-1 gap-2.5 border-b border-[var(--lav-line)] bg-[#f8f5fc]/85 p-3.5 sm:grid-cols-2 lg:grid-cols-5">
                  <div className="space-y-1">
                    <label
                      htmlFor="filter-district"
                      className="block text-[10px] font-bold text-[#7c708a]"
                    >
                      District
                    </label>
                    <StudioDropdown
                      id="filter-district"
                      ariaLabel="District"
                      value={districtId}
                      onChange={(nextVal) => {
                        setDistrictId(nextVal);
                        setCursorStack([]);
                      }}
                      options={[
                        { value: '', label: 'All districts' },
                        ...(districtsQuery.data ?? []).map((d) => ({
                          value: d.id,
                          label: d.name,
                        })),
                      ]}
                    />
                  </div>

                  <div className="space-y-1">
                    <label
                      htmlFor="filter-payment"
                      className="block text-[10px] font-bold text-[#7c708a]"
                    >
                      Payment state
                    </label>
                    <StudioDropdown
                      id="filter-payment"
                      ariaLabel="Payment state"
                      value={paymentState}
                      onChange={(nextVal) => {
                        setPaymentState(nextVal as PaymentState | '');
                        setCursorStack([]);
                      }}
                      options={[
                        { value: '', label: 'All payment states' },
                        ...PAYMENT_STATE_OPTIONS,
                      ]}
                    />
                  </div>

                  <div className="space-y-1">
                    <label
                      htmlFor="filter-stage"
                      className="block text-[10px] font-bold text-[#7c708a]"
                    >
                      Selection stage
                    </label>
                    <StudioDropdown
                      id="filter-stage"
                      ariaLabel="Selection stage"
                      value={selectionStageId}
                      onChange={(nextVal) => {
                        setSelectionStageId(nextVal);
                        setCursorStack([]);
                      }}
                      options={[
                        { value: '', label: 'All selection stages' },
                        ...(stagesQuery.data ?? []).map((st) => ({
                          value: st.id,
                          label: st.name,
                        })),
                      ]}
                    />
                  </div>

                  <div className="space-y-1">
                    <label
                      htmlFor="filter-created-from"
                      className="block text-[10px] font-bold text-[#7c708a]"
                    >
                      Created from
                    </label>
                    <DateField
                      id="filter-created-from"
                      type="date"
                      value={createdFrom}
                      onChange={(e) => {
                        setCreatedFrom(e.target.value);
                        setCursorStack([]);
                      }}
                      className="h-8 rounded-[10px] border-[#eae3f0] px-2.5 py-0.5 text-[11px]"
                    />
                  </div>

                  <div className="space-y-1">
                    <label
                      htmlFor="filter-created-to"
                      className="block text-[10px] font-bold text-[#7c708a]"
                    >
                      Created to
                    </label>
                    <DateField
                      id="filter-created-to"
                      type="date"
                      value={createdTo}
                      onChange={(e) => {
                        setCreatedTo(e.target.value);
                        setCursorStack([]);
                      }}
                      className="h-8 rounded-[10px] border-[#eae3f0] px-2.5 py-0.5 text-[11px]"
                    />
                  </div>
                </div>
              )}

              {query.isLoading ? (
                <TableSkeleton rows={6} columns={6} />
              ) : query.error ? (
                <div className="p-4">
                  <ErrorState
                    title="Unable to load contestants"
                    error={query.error}
                    onRetry={() => void query.refetch()}
                  />
                </div>
              ) : items.length === 0 ? (
                <div className="p-4">
                  <EmptyState
                    showPalace
                    title="No matching contestant applications"
                    description="No contestant records matched your active search or state filters in this edition."
                  />
                </div>
              ) : (
                <div>
                  <div className="hidden md:grid md:grid-cols-[minmax(160px,1.4fr)_minmax(150px,1.15fr)_minmax(96px,0.8fr)_minmax(108px,0.85fr)_minmax(104px,0.8fr)_98px] items-center gap-2 px-4 py-2 text-[9px] font-bold tracking-[0.1em] text-[#a69cab] uppercase">
                    <span>Contestant</span>
                    <span>Activity &amp; Device</span>
                    <span>Application</span>
                    <span>KYC Status</span>
                    <span>Overall Review</span>
                    <span className="text-right">Profile</span>
                  </div>

                  <div>
                    {items.map((item, idx) => {
                      const codeSummary = getContestantCodeSummary(item);
                      const toneClass = AVATAR_TONES[idx % AVATAR_TONES.length];
                      const kycStatus =
                        item.kycStatus ?? toCanonicalKycStatus(item.identityVerificationState);
                      const telemetry = item.ownerTelemetry;
                      const origin = item.applicationOrigin;
                      const locationOrIp =
                        telemetry?.lastLocation ||
                        origin?.submittedLocation ||
                        origin?.appliedLocation ||
                        telemetry?.lastIpAddress ||
                        origin?.appliedIpAddress ||
                        '—';
                      const deviceLabel =
                        telemetry?.lastDeviceSummary ||
                        origin?.submittedDeviceSummary ||
                        origin?.appliedDeviceSummary ||
                        telemetry?.lastPlatform ||
                        null;
                      return (
                        <div
                          key={item.id}
                          onClick={() => router.push(`/contestants/${item.id}`)}
                          className="grid cursor-pointer grid-cols-2 items-center gap-2.5 border-t border-[var(--lav-line)] px-4 py-2.5 transition-colors hover:bg-[#f7f3fc]/90 md:grid-cols-[minmax(160px,1.4fr)_minmax(150px,1.15fr)_minmax(96px,0.8fr)_minmax(108px,0.85fr)_minmax(104px,0.8fr)_98px] md:gap-2"
                        >
                          <div className="col-span-2 flex min-w-0 items-center gap-2.5 md:col-span-1">
                            <span
                              className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-[13px] text-[11px] font-extrabold shadow-[inset_0_1px_0_rgba(255,255,255,0.85)] ${toneClass}`}
                            >
                              {getInitials(item.fullName, 'MK')}
                            </span>
                            <div className="min-w-0 flex-1">
                              <p className="m-0 truncate text-[12px] font-bold text-[#241d30]">
                                {item.fullName || 'Unnamed Applicant'}
                              </p>
                              <p className="m-0 mt-0.5 truncate text-[10.5px] text-[#91889d]">
                                <span
                                  className={
                                    codeSummary.isCode
                                      ? 'font-mono font-bold text-[#6f49b7]'
                                      : 'font-medium'
                                  }
                                >
                                  {codeSummary.label}
                                </span>
                                {item.currentDistrict?.name
                                  ? ` · ${item.currentDistrict.name}`
                                  : ''}
                              </p>
                            </div>
                          </div>

                          <div className="col-span-2 min-w-0 md:col-span-1">
                            <p className="m-0 truncate text-[11px] font-semibold text-[#2e243d]">
                              {telemetry?.lastSeenAt
                                ? `Online ${formatRelativeTime(telemetry.lastSeenAt)}`
                                : 'No activity yet'}
                            </p>
                            <p className="m-0 mt-0.5 truncate text-[10.5px] text-[#7c708a]">
                              {locationOrIp}
                              {deviceLabel ? ` · ${deviceLabel}` : ''}
                            </p>
                          </div>

                          <div className="min-w-0">
                            <StatusBadge status={item.applicationState} />
                          </div>

                          <div className="min-w-0">
                            <KycStatusBadge status={kycStatus} />
                          </div>

                          <div className="min-w-0">
                            <StatusBadge status={item.reviewState} />
                          </div>

                          <div className="flex justify-end">
                            <Link
                              href={`/contestants/${item.id}`}
                              onClick={(e) => e.stopPropagation()}
                              className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#e7dff1] bg-white px-2.5 text-[10.5px] font-bold whitespace-nowrap text-[#6f49b7] no-underline transition-colors hover:border-[#d5c3ee] hover:bg-[#f4effb]"
                            >
                              <span>Open Profile</span>
                              <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
                            </Link>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}

              <DirectoryPagination
                pageLabel={`Page ${cursorStack.length + 1} · Showing ${items.length} profile${items.length === 1 ? '' : 's'}`}
                hasPrevious={cursorStack.length > 0}
                hasNext={Boolean(query.data?.nextCursor)}
                onPrevious={() => setCursorStack((prev) => prev.slice(0, -1))}
                onNext={() => {
                  if (query.data?.nextCursor) {
                    setCursorStack((prev) => [...prev, query.data!.nextCursor!]);
                  }
                }}
              />
            </GlassPanel>
          </div>
        )}
      </div>
    </OrganizerAppShell>
  );
}

export function ApplicationsWorkspace({
  mode = 'contestants',
}: {
  mode?: 'contestants' | 'applications';
}) {
  return (
    <Suspense fallback={<div className="p-8 text-xs text-[var(--muted)]">Loading roster…</div>}>
      <ApplicationsListInner mode={mode} />
    </Suspense>
  );
}
