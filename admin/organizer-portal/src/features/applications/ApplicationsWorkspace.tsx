'use client';

import React, { Suspense, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import type { ColumnDef } from '@tanstack/react-table';
import { ExternalLink, FilterX, Images, ShieldCheck, SlidersHorizontal } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useAuth } from '../../providers/auth-provider';
import { applicationsService } from '../../services/applications.service';
import { editionsService } from '../../services/editions.service';
import { selectionService } from '../../services/selection.service';
import type {
  ApplicationListItem,
  ApplicationReviewState,
  ApplicationState,
  IdentityFilterValue,
  IdentityVerificationState,
  PaymentState,
} from '../../services/api/types';
import { formatIstDateTime, getInitials } from '../../lib/format';
import { DataTable, SearchInput } from '../../components/tables/DataTable';
import { KycStatusBadge, toCanonicalKycStatus } from '../../components/kyc/KycStatusBadge';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { EmptyState } from '../../components/feedback/States';
import {
  DateField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';
import {
  APPLICATION_STATE_OPTIONS,
  getContestantCodeSummary,
  IDENTITY_STATE_OPTIONS,
  PAYMENT_STATE_OPTIONS,
  REVIEW_STATE_OPTIONS,
} from '../contestants/contestant-labels';

type TriagePresetKey =
  | 'all'
  | 'kyc_missing'
  | 'kyc_incomplete'
  | 'kyc_pending'
  | 'kyc_under_review'
  | 'kyc_action_required'
  | 'kyc_verified'
  | 'kyc_rejected'
  | 'in_review'
  | 'action_required'
  | 'verified'
  | 'drafts';

const TRIAGE_PRESETS: Array<{
  key: TriagePresetKey;
  label: string;
  apply: () => {
    applicationState: ApplicationState | '';
    reviewState: ApplicationReviewState | '';
    identityVerificationState: IdentityFilterValue | '';
  };
}> = [
  {
    key: 'all',
    label: 'All Contestants',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: '',
    }),
  },
  {
    key: 'kyc_missing',
    label: 'KYC Missing',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'NOT_STARTED',
    }),
  },
  {
    key: 'kyc_incomplete',
    label: 'KYC Incomplete',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'INCOMPLETE',
    }),
  },
  {
    key: 'kyc_pending',
    label: 'KYC Pending',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'PENDING_REVIEW',
    }),
  },
  {
    key: 'kyc_under_review',
    label: 'KYC Under Review',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'UNDER_REVIEW',
    }),
  },
  {
    key: 'kyc_action_required',
    label: 'KYC Action Required',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'REUPLOAD_REQUESTED',
    }),
  },
  {
    key: 'kyc_verified',
    label: 'KYC Verified',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'VERIFIED',
    }),
  },
  {
    key: 'kyc_rejected',
    label: 'KYC Rejected',
    apply: () => ({
      applicationState: '',
      reviewState: '',
      identityVerificationState: 'REJECTED',
    }),
  },
  {
    key: 'in_review',
    label: 'App In Review',
    apply: () => ({
      applicationState: '',
      reviewState: 'IN_REVIEW',
      identityVerificationState: '',
    }),
  },
  {
    key: 'action_required',
    label: 'App Action Required',
    apply: () => ({
      applicationState: '',
      reviewState: 'ACTION_REQUIRED',
      identityVerificationState: '',
    }),
  },
  {
    key: 'verified',
    label: 'App Verified',
    apply: () => ({
      applicationState: '',
      reviewState: 'VERIFIED',
      identityVerificationState: '',
    }),
  },
  {
    key: 'drafts',
    label: 'Drafts',
    apply: () => ({
      applicationState: 'DRAFT',
      reviewState: '',
      identityVerificationState: '',
    }),
  },
];

function ApplicationsListInner({ mode }: { mode: 'contestants' | 'applications' }) {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();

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

  const districtsQuery = useQuery({
    queryKey: ['public', 'districts'],
    queryFn: () => editionsService.listDistricts(),
    staleTime: 60 * 60 * 1000,
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && hasCapability('SELECTION_READ'),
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

  const activeTriageKey: TriagePresetKey | null = useMemo(() => {
    if (!appState && !reviewState && !identityState) return 'all';
    if (!appState && !reviewState && identityState === 'NOT_STARTED') return 'kyc_missing';
    if (!appState && !reviewState && identityState === 'INCOMPLETE') return 'kyc_incomplete';
    if (!appState && !reviewState && identityState === 'PENDING_REVIEW') return 'kyc_pending';
    if (!appState && !reviewState && identityState === 'UNDER_REVIEW') return 'kyc_under_review';
    if (!appState && !reviewState && identityState === 'REUPLOAD_REQUESTED') {
      return 'kyc_action_required';
    }
    if (!appState && !reviewState && identityState === 'VERIFIED') return 'kyc_verified';
    if (!appState && !reviewState && identityState === 'REJECTED') return 'kyc_rejected';
    if (!appState && reviewState === 'IN_REVIEW' && !identityState) return 'in_review';
    if (!appState && reviewState === 'ACTION_REQUIRED' && !identityState) return 'action_required';
    if (!appState && reviewState === 'VERIFIED' && !identityState) return 'verified';
    if (appState === 'DRAFT' && !reviewState && !identityState) return 'drafts';
    return null;
  }, [appState, reviewState, identityState]);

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

  const columns = useMemo<ColumnDef<ApplicationListItem, unknown>[]>(
    () => [
      {
        id: 'contestant',
        header: 'Contestant',
        accessorFn: (row) => row.fullName || row.contestantCode || row.id,
        cell: ({ row }) => {
          const item = row.original;
          const codeSummary = getContestantCodeSummary(item);
          return (
            <div className="flex items-center gap-3">
              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-xs font-bold text-[#F2DFB8]">
                {getInitials(item.fullName, 'MK')}
              </span>
              <div className="min-w-0">
                <p className="m-0 truncate font-semibold text-[var(--ink)]">
                  {item.fullName || 'Unnamed Applicant'}
                </p>
                <p className="m-0 truncate text-[11px] text-[var(--muted)]">
                  <span
                    className={codeSummary.isCode ? 'font-mono font-semibold text-[#5E3E82]' : ''}
                  >
                    {codeSummary.label}
                  </span>
                  {item.currentDistrict?.name ? ` · ${item.currentDistrict.name}` : ''}
                </p>
              </div>
            </div>
          );
        },
      },
      {
        id: 'applicationState',
        header: 'Application',
        accessorKey: 'applicationState',
        cell: ({ row }) => <StatusBadge status={row.original.applicationState} />,
      },
      {
        id: 'identityVerificationState',
        header: 'KYC Status',
        accessorKey: 'identityVerificationState',
        cell: ({ row }) => (
          <KycStatusBadge
            status={
              row.original.kycStatus ?? toCanonicalKycStatus(row.original.identityVerificationState)
            }
          />
        ),
      },
      {
        id: 'reviewState',
        header: 'Overall Review',
        accessorKey: 'reviewState',
        cell: ({ row }) => <StatusBadge status={row.original.reviewState} />,
      },
      {
        id: 'paymentState',
        header: 'Payment',
        accessorFn: (row) => row.latestPaymentState ?? 'NOT_STARTED',
        cell: ({ row }) => {
          const item = row.original;
          if (
            item.applicationState === 'SUBMITTED' &&
            (!item.latestPaymentState || item.latestPaymentState === 'NOT_STARTED')
          ) {
            return <StatusBadge status="SUBMITTED" label="Submitted (₹0)" tone="green" />;
          }
          return <StatusBadge status={item.latestPaymentState ?? 'NOT_STARTED'} />;
        },
      },
      {
        id: 'selection',
        header: 'Selection',
        accessorFn: (row) => row.finalOutcome || row.currentSelectionResult || 'PENDING',
        cell: ({ row }) => {
          const outcome = row.original.finalOutcome;
          const stageRes = row.original.currentSelectionResult;
          if (outcome && outcome !== 'NONE') {
            return <StatusBadge status={outcome} />;
          }
          if (stageRes) {
            return <StatusBadge status={stageRes} />;
          }
          return <span className="text-[11px] text-[var(--muted)]">Not evaluated</span>;
        },
      },
      {
        id: 'submittedAt',
        header: 'Activity (IST)',
        accessorFn: (row) => row.submittedAt || row.createdAt || '',
        cell: ({ row }) => (
          <span className="tabular-nums text-[11px] text-[var(--muted)]">
            {formatIstDateTime(row.original.submittedAt || row.original.createdAt)}
          </span>
        ),
      },
      {
        id: 'actions',
        header: '',
        enableHiding: false,
        enableSorting: false,
        cell: ({ row }) => (
          <div className="flex items-center justify-end gap-2">
            <Link
              href={`/contestants/${row.original.id}`}
              onClick={(e) => e.stopPropagation()}
              className="inline-flex items-center gap-1.5 rounded-lg border border-[#E0D4EE] bg-[#FAF6FE] px-3 py-1.5 text-[11px] font-semibold text-[#5E3E82] no-underline transition-colors hover:bg-[#EFE7FA]"
            >
              Open Profile
              <ExternalLink className="h-3 w-3" />
            </Link>
          </div>
        ),
      },
    ],
    [],
  );

  const sectionLabel = mode === 'contestants' ? 'Contestants' : 'Applications';

  return (
    <OrganizerAppShell section={sectionLabel}>
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · ROSTER` : 'CONTESTANT ROSTER'}
        title={mode === 'contestants' ? 'Contestants Directory' : 'Applications Queue'}
        description={
          mode === 'contestants'
            ? 'Find contestants, inspect profile details, review KYC (identity document verification) & 4-slot portfolios, and record application decisions.'
            : 'Filter submitted and in-progress applications, inspect KYC status and review readiness, and open contestant files.'
        }
        actions={
          <>
            <Link href="/portfolio-review" className="no-underline">
              <SecondaryButton type="button">
                <Images className="h-3.5 w-3.5" />
                Portfolio Queue
              </SecondaryButton>
            </Link>
            <Link href="/identity-verification" className="no-underline">
              <PrimaryButton type="button">
                <ShieldCheck className="h-3.5 w-3.5" />
                KYC Queue
              </PrimaryButton>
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
          {/* Quick Triage Chip Strip */}
          <div
            role="group"
            aria-label="Quick contestant triage filters"
            className="flex flex-wrap items-center gap-2"
          >
            {TRIAGE_PRESETS.map((preset) => {
              const isActive = activeTriageKey === preset.key;
              return (
                <button
                  key={preset.key}
                  type="button"
                  onClick={() => {
                    const next = preset.apply();
                    setAppState(next.applicationState);
                    setReviewState(next.reviewState);
                    setIdentityState(next.identityVerificationState);
                    setCursorStack([]);
                  }}
                  aria-pressed={isActive}
                  className={`rounded-full border px-3.5 py-1.5 text-xs font-semibold transition-colors ${
                    isActive
                      ? 'border-[#28192F] bg-[#28192F] text-[#FFF7E8]'
                      : 'border-[var(--line)] bg-white text-[#5E4A68] hover:border-[#CBB8D9] hover:bg-[#FAF7FB]'
                  }`}
                >
                  {preset.label}
                </button>
              );
            })}
          </div>

          <DataTable
            data={query.data?.items ?? []}
            columns={columns}
            isLoading={query.isLoading}
            error={query.error}
            onRetry={() => void query.refetch()}
            showPalaceInEmpty
            emptyTitle="No matching contestant applications"
            emptyDescription="No contestant records matched your active search or state filters in this edition."
            onRowClick={(row) => router.push(`/contestants/${row.id}`)}
            toolbar={
              <div className="w-full space-y-2.5">
                {/* Primary Filter Row */}
                <div className="flex flex-wrap items-center gap-2.5">
                  <SearchInput
                    value={search}
                    onChange={setSearch}
                    placeholder="Search contestant code or full name…"
                    ariaLabel="Search contestants by code or name"
                  />
                  <SelectField
                    aria-label="Filter by application state"
                    value={appState}
                    onChange={(e) => {
                      setAppState(e.target.value as ApplicationState | '');
                      setCursorStack([]);
                    }}
                    className="h-10 w-full py-1.5 text-xs sm:w-44"
                  >
                    <option value="">Application: All</option>
                    {APPLICATION_STATE_OPTIONS.map((opt) => (
                      <option key={opt.value} value={opt.value}>
                        {opt.label}
                      </option>
                    ))}
                  </SelectField>
                  <SelectField
                    aria-label="Filter by review state"
                    value={reviewState}
                    onChange={(e) => {
                      setReviewState(e.target.value as ApplicationReviewState | '');
                      setCursorStack([]);
                    }}
                    className="h-10 w-full py-1.5 text-xs sm:w-44"
                  >
                    <option value="">Review: All</option>
                    {REVIEW_STATE_OPTIONS.map((opt) => (
                      <option key={opt.value} value={opt.value}>
                        {opt.label}
                      </option>
                    ))}
                  </SelectField>
                  <SelectField
                    aria-label="Filter by KYC verification state"
                    value={identityState}
                    onChange={(e) => {
                      setIdentityState(e.target.value as IdentityFilterValue | '');
                      setCursorStack([]);
                    }}
                    className="h-10 w-full py-1.5 text-xs sm:w-44"
                  >
                    <option value="">KYC Status: All</option>
                    {IDENTITY_STATE_OPTIONS.map((opt) => (
                      <option key={opt.value} value={opt.value}>
                        {opt.label}
                      </option>
                    ))}
                  </SelectField>

                  <SecondaryButton
                    type="button"
                    aria-expanded={filtersExpanded}
                    onClick={() => setFiltersExpanded((v) => !v)}
                    className="h-10 px-3 text-xs"
                  >
                    <SlidersHorizontal className="h-3.5 w-3.5" />
                    More Filters{advancedFilterCount > 0 ? ` (${advancedFilterCount})` : ''}
                  </SecondaryButton>

                  {hasAnyFilter && (
                    <SecondaryButton
                      type="button"
                      onClick={clearAllFilters}
                      className="h-10 px-3 text-xs"
                    >
                      <FilterX className="h-3.5 w-3.5" />
                      Clear
                    </SecondaryButton>
                  )}
                </div>

                {/* Expandable Secondary Filter Drawer */}
                {filtersExpanded && (
                  <div className="grid grid-cols-1 gap-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3.5 sm:grid-cols-2 lg:grid-cols-5">
                    <div className="space-y-1">
                      <label
                        htmlFor="filter-district"
                        className="block text-[11px] font-semibold text-[#5E4A68]"
                      >
                        District
                      </label>
                      <SelectField
                        id="filter-district"
                        value={districtId}
                        onChange={(e) => {
                          setDistrictId(e.target.value);
                          setCursorStack([]);
                        }}
                        className="h-9 py-1 text-xs"
                      >
                        <option value="">All districts</option>
                        {(districtsQuery.data ?? []).map((d) => (
                          <option key={d.id} value={d.id}>
                            {d.name}
                          </option>
                        ))}
                      </SelectField>
                    </div>

                    <div className="space-y-1">
                      <label
                        htmlFor="filter-payment"
                        className="block text-[11px] font-semibold text-[#5E4A68]"
                      >
                        Payment state
                      </label>
                      <SelectField
                        id="filter-payment"
                        value={paymentState}
                        onChange={(e) => {
                          setPaymentState(e.target.value as PaymentState | '');
                          setCursorStack([]);
                        }}
                        className="h-9 py-1 text-xs"
                      >
                        <option value="">All payment states</option>
                        {PAYMENT_STATE_OPTIONS.map((opt) => (
                          <option key={opt.value} value={opt.value}>
                            {opt.label}
                          </option>
                        ))}
                      </SelectField>
                    </div>

                    <div className="space-y-1">
                      <label
                        htmlFor="filter-stage"
                        className="block text-[11px] font-semibold text-[#5E4A68]"
                      >
                        Selection stage
                      </label>
                      <SelectField
                        id="filter-stage"
                        value={selectionStageId}
                        onChange={(e) => {
                          setSelectionStageId(e.target.value);
                          setCursorStack([]);
                        }}
                        className="h-9 py-1 text-xs"
                      >
                        <option value="">All selection stages</option>
                        {(stagesQuery.data ?? []).map((st) => (
                          <option key={st.id} value={st.id}>
                            {st.name}
                          </option>
                        ))}
                      </SelectField>
                    </div>

                    <div className="space-y-1">
                      <label
                        htmlFor="filter-created-from"
                        className="block text-[11px] font-semibold text-[#5E4A68]"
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
                        className="h-9 py-1 text-xs"
                      />
                    </div>

                    <div className="space-y-1">
                      <label
                        htmlFor="filter-created-to"
                        className="block text-[11px] font-semibold text-[#5E4A68]"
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
                        className="h-9 py-1 text-xs"
                      />
                    </div>
                  </div>
                )}
              </div>
            }
            pagination={{
              hasNext: Boolean(query.data?.nextCursor),
              hasPrevious: cursorStack.length > 0,
              pageLabel: `Page ${cursorStack.length + 1} · ${query.data?.items.length ?? 0} rows`,
              onPrevious: () => setCursorStack((prev) => prev.slice(0, -1)),
              onNext: () => {
                if (query.data?.nextCursor) {
                  setCursorStack((prev) => [...prev, query.data!.nextCursor!]);
                }
              },
            }}
          />
        </div>
      )}
    </OrganizerAppShell>
  );
}

export function ApplicationsWorkspace({ mode }: { mode: 'contestants' | 'applications' }) {
  return (
    <Suspense fallback={<div className="p-8 text-xs text-[var(--muted)]">Loading roster…</div>}>
      <ApplicationsListInner mode={mode} />
    </Suspense>
  );
}
