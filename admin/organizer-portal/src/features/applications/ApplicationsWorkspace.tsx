'use client';

import React, { Suspense, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import type { ColumnDef } from '@tanstack/react-table';
import { ExternalLink, FilterX, Images, ShieldCheck } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useAuth } from '../../providers/auth-provider';
import { applicationsService } from '../../services/applications.service';
import { editionsService } from '../../services/editions.service';
import { selectionService } from '../../services/selection.service';
import type {
  ApplicationListItem,
  ApplicationReviewState,
  ApplicationState,
  IdentityVerificationState,
  PaymentState
} from '../../services/api/types';
import { formatIstDateTime, getInitials } from '../../lib/format';
import { DataTable, SearchInput } from '../../components/tables/DataTable';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { EmptyState } from '../../components/feedback/States';
import {
  DateField,
  PrimaryButton,
  SecondaryButton,
  SelectField
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

const APPLICATION_STATES: ApplicationState[] = [
  'DRAFT',
  'ELIGIBILITY_REVIEW_REQUIRED',
  'PAYMENT_REQUIRED',
  'SUBMITTED',
  'WITHDRAWAL_REQUESTED',
  'WITHDRAWN'
];

const REVIEW_STATES: ApplicationReviewState[] = [
  'NOT_STARTED',
  'IN_REVIEW',
  'ACTION_REQUIRED',
  'RESUBMITTED',
  'VERIFIED',
  'NOT_APPROVED'
];

const IDENTITY_STATES: IdentityVerificationState[] = [
  'NOT_STARTED',
  'PENDING_REVIEW',
  'VERIFIED',
  'REUPLOAD_REQUESTED',
  'REJECTED'
];

const PAYMENT_STATES: PaymentState[] = [
  'NOT_STARTED',
  'ORDER_CREATED',
  'PENDING',
  'AUTHORIZED',
  'CAPTURED',
  'FAILED',
  'REFUND_PENDING',
  'PARTIALLY_REFUNDED',
  'REFUNDED',
  'EXCEPTION'
];

function ApplicationsListInner({ mode }: { mode: 'contestants' | 'applications' }) {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();

  const [search, setSearch] = useState(searchParams.get('search') ?? '');
  const [debouncedSearch, setDebouncedSearch] = useState(searchParams.get('search') ?? '');
  const [appState, setAppState] = useState<ApplicationState | ''>(
    (searchParams.get('applicationState') as ApplicationState) || ''
  );
  const [reviewState, setReviewState] = useState<ApplicationReviewState | ''>(
    (searchParams.get('reviewState') as ApplicationReviewState) || ''
  );
  const [districtId, setDistrictId] = useState(searchParams.get('districtId') ?? '');
  const [paymentState, setPaymentState] = useState<PaymentState | ''>(
    (searchParams.get('paymentState') as PaymentState) || ''
  );
  const [identityState, setIdentityState] = useState<IdentityVerificationState | ''>(
    (searchParams.get('identityVerificationState') as IdentityVerificationState) || ''
  );
  const [selectionStageId, setSelectionStageId] = useState(
    searchParams.get('selectionStageId') ?? ''
  );
  const [createdFrom, setCreatedFrom] = useState(searchParams.get('createdFrom') ?? '');
  const [createdTo, setCreatedTo] = useState(searchParams.get('createdTo') ?? '');
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const currentCursor = cursorStack[cursorStack.length - 1];

  const districtsQuery = useQuery({
    queryKey: ['public', 'districts'],
    queryFn: () => editionsService.listDistricts(),
    staleTime: 60 * 60 * 1000
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && hasCapability('SELECTION_READ')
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
    router
  ]);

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
      currentCursor
    ],
    queryFn: () =>
      applicationsService.listApplications(selectedEditionId!, {
        search: debouncedSearch || undefined,
        applicationState: appState || undefined,
        reviewState: reviewState || undefined,
        districtId: districtId || undefined,
        paymentState: paymentState || undefined,
        identityVerificationState: identityState || undefined,
        selectionStageId: selectionStageId || undefined,
        createdFrom: createdFrom ? new Date(`${createdFrom}T00:00:00+05:30`).toISOString() : undefined,
        createdTo: createdTo ? new Date(`${createdTo}T23:59:59+05:30`).toISOString() : undefined,
        cursor: currentCursor,
        limit: 20
      }),
    enabled: Boolean(selectedEditionId)
  });

  const columns = useMemo<ColumnDef<ApplicationListItem, unknown>[]>(
    () => [
      {
        id: 'contestant',
        header: 'Contestant',
        accessorFn: (row) => row.fullName || row.contestantCode || row.id,
        cell: ({ row }) => {
          const item = row.original;
          return (
            <div className="flex items-center gap-3">
              <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#F1EBF7] text-[11px] font-bold text-[#6E4A97]">
                {getInitials(item.fullName, 'MK')}
              </span>
              <div className="min-w-0">
                <p className="m-0 font-semibold text-[var(--ink)]">
                  {item.fullName || 'Unnamed Applicant'}
                </p>
                <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
                  {item.contestantCode || `ID ${item.id.slice(0, 8)}`}
                </p>
              </div>
            </div>
          );
        }
      },
      {
        id: 'applicationState',
        header: 'Application State',
        accessorKey: 'applicationState',
        cell: ({ row }) => <StatusBadge status={row.original.applicationState} />
      },
      {
        id: 'reviewState',
        header: 'Portfolio & Review',
        accessorKey: 'reviewState',
        cell: ({ row }) => <StatusBadge status={row.original.reviewState} />
      },
      {
        id: 'identityVerificationState',
        header: 'Identity Check',
        accessorKey: 'identityVerificationState',
        cell: ({ row }) => <StatusBadge status={row.original.identityVerificationState} />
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
        }
      },
      {
        id: 'submittedAt',
        header: 'Submitted / Created (IST)',
        accessorFn: (row) => row.submittedAt || row.createdAt || '',
        cell: ({ row }) => (
          <span className="tabular-nums text-[11px] text-[var(--muted)]">
            {formatIstDateTime(row.original.submittedAt || row.original.createdAt)}
          </span>
        )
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
              className="inline-flex items-center gap-1 rounded-lg border border-[#E5DCE8] bg-white px-2.5 py-1.5 text-[11px] font-semibold text-[#5E4A68] no-underline hover:bg-[#F7F3F9]"
            >
              Profile
              <ExternalLink className="h-3 w-3" />
            </Link>
          </div>
        )
      }
    ],
    []
  );

  const sectionLabel = mode === 'contestants' ? 'Contestants' : 'Applications';

  return (
    <OrganizerAppShell section={sectionLabel}>
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · ROSTER` : 'CONTESTANT ROSTER'}
        title={mode === 'contestants' ? 'Contestants Directory' : 'Applications Queue'}
        description={
          mode === 'contestants'
            ? 'Server-paginated directory of contestants with verification, eligibility, and selection status.'
            : 'Filter submitted and in-progress applications, inspect review readiness, and open applicant files.'
        }
        actions={
          <>
            <Link href="/portfolio-review" className="no-underline">
              <SecondaryButton type="button">
                <Images className="h-3.5 w-3.5" />
                Portfolio Review
              </SecondaryButton>
            </Link>
            <Link href="/identity-verification" className="no-underline">
              <PrimaryButton type="button">
                <ShieldCheck className="h-3.5 w-3.5" />
                Identity Queue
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
            <>
              <SearchInput
                value={search}
                onChange={setSearch}
                placeholder="Search contestant ID or full name…"
                ariaLabel="Search contestants by code or name"
              />
              <SelectField
                aria-label="Filter by application state"
                value={appState}
                onChange={(e) => {
                  setAppState(e.target.value as ApplicationState | '');
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-48"
              >
                <option value="">All application states</option>
                {APPLICATION_STATES.map((st) => (
                  <option key={st} value={st}>
                    {st}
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
                <option value="">All review states</option>
                {REVIEW_STATES.map((st) => (
                  <option key={st} value={st}>
                    {st}
                  </option>
                ))}
              </SelectField>
              <SelectField
                aria-label="Filter by identity verification state"
                value={identityState}
                onChange={(e) => {
                  setIdentityState(e.target.value as IdentityVerificationState | '');
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-44"
              >
                <option value="">All identity states</option>
                {IDENTITY_STATES.map((st) => (
                  <option key={st} value={st}>
                    {st}
                  </option>
                ))}
              </SelectField>
              <SelectField
                aria-label="Filter by payment state"
                value={paymentState}
                onChange={(e) => {
                  setPaymentState(e.target.value as PaymentState | '');
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-44"
              >
                <option value="">All payment states</option>
                {PAYMENT_STATES.map((st) => (
                  <option key={st} value={st}>
                    {st}
                  </option>
                ))}
              </SelectField>
              <SelectField
                aria-label="Filter by district"
                value={districtId}
                onChange={(e) => {
                  setDistrictId(e.target.value);
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-44"
              >
                <option value="">All districts</option>
                {(districtsQuery.data ?? []).map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.name}
                  </option>
                ))}
              </SelectField>
              <SelectField
                aria-label="Filter by selection stage"
                value={selectionStageId}
                onChange={(e) => {
                  setSelectionStageId(e.target.value);
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-44"
              >
                <option value="">All selection stages</option>
                {(stagesQuery.data ?? []).map((st) => (
                  <option key={st.id} value={st.id}>
                    {st.name}
                  </option>
                ))}
              </SelectField>
              <DateField
                type="date"
                aria-label="Filter created from"
                value={createdFrom}
                onChange={(e) => {
                  setCreatedFrom(e.target.value);
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-40"
              />
              <DateField
                type="date"
                aria-label="Filter created to"
                value={createdTo}
                onChange={(e) => {
                  setCreatedTo(e.target.value);
                  setCursorStack([]);
                }}
                className="h-10 w-full py-1.5 text-xs sm:w-40"
              />
              {(search ||
                appState ||
                reviewState ||
                districtId ||
                paymentState ||
                identityState ||
                selectionStageId ||
                createdFrom ||
                createdTo) && (
                <SecondaryButton
                  type="button"
                  onClick={() => {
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
                  }}
                  className="h-10 px-3 text-xs"
                >
                  <FilterX className="h-3.5 w-3.5" />
                  Clear
                </SecondaryButton>
              )}
            </>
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
            }
          }}
        />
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
