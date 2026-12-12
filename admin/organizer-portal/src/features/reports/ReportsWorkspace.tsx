'use client';

import React, { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { BarChart3, Download, FileSpreadsheet, RefreshCw, ShieldCheck } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { reportsService } from '../../services/reports.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { ExportJobQueryParams, ExportJobRecord } from '../../services/api/types';
import { formatCompactInrFromPaise, formatIstDateTime } from '../../lib/format';
import { MetricCard, PanelCard } from '../../components/cards/Cards';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton,
} from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

export function ReportsWorkspace() {
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const canReadAnalytics = hasCapability('REPORT_READ');
  const canExport = hasCapability('REPORT_EXPORT');

  const [exportTypeFilter, setExportTypeFilter] = useState<
    NonNullable<ExportJobQueryParams['exportType']> | ''
  >('');
  const [stateFilter, setStateFilter] = useState<NonNullable<ExportJobQueryParams['state']> | ''>(
    '',
  );
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const currentCursor = cursorStack[cursorStack.length - 1];
  const [lookupJobId, setLookupJobId] = useState('');
  const [showJobLookup, setShowJobLookup] = useState(false);
  const [creatingExportType, setCreatingExportType] = useState<
    'APPLICATIONS_CSV' | 'PAYMENTS_CSV' | null
  >(null);

  const handleCreateExport = async (exportType: 'APPLICATIONS_CSV' | 'PAYMENTS_CSV') => {
    if (!selectedEditionId || creatingExportType) return;
    setCreatingExportType(exportType);
    try {
      const job = await reportsService.createExportJob(selectedEditionId, exportType);
      await queryClient.invalidateQueries({ queryKey: ['admin', 'exports', selectedEditionId] });
      notify({
        title: 'Export job queued',
        description: `Job ${job.id.slice(0, 8)} is processing in the background worker.`,
        tone: 'success',
      });
    } catch (err) {
      notify({ title: 'Export failed', description: getErrorMessage(err), tone: 'error' });
    } finally {
      setCreatingExportType(null);
    }
  };

  const overviewQuery = useQuery({
    queryKey: ['admin', 'analytics', 'overview', selectedEditionId],
    queryFn: () => reportsService.getAnalyticsOverview(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
  });

  const paymentSummaryQuery = useQuery({
    queryKey: ['admin', 'analytics', 'payment-summary', selectedEditionId],
    queryFn: () => reportsService.getPaymentSummaryAnalytics(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
  });

  const selectionQuery = useQuery({
    queryKey: ['admin', 'analytics', 'selection', selectedEditionId],
    queryFn: () => reportsService.getSelectionAnalytics(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
  });

  const exportsQuery = useQuery({
    queryKey: ['admin', 'exports', selectedEditionId, exportTypeFilter, stateFilter, currentCursor],
    queryFn: () =>
      reportsService.listExports(selectedEditionId!, {
        exportType: exportTypeFilter || undefined,
        state: stateFilter || undefined,
        cursor: currentCursor,
        limit: 10,
      }),
    enabled: Boolean(selectedEditionId) && canExport,
    refetchInterval: (query) => {
      const hasActive = query.state.data?.items?.some(
        (j) => j.state === 'PENDING' || j.state === 'PROCESSING',
      );
      return hasActive ? 3000 : false;
    },
  });

  const handleDownload = async (job: ExportJobRecord) => {
    if (!selectedEditionId) return;
    try {
      const res = await reportsService.downloadExportJob(selectedEditionId, job.id);
      const url = URL.createObjectURL(res.blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = res.filename || `${job.exportType.toLowerCase()}_${job.id.slice(0, 8)}.csv`;
      document.body.appendChild(link);
      link.click();
      link.remove();
      window.setTimeout(() => URL.revokeObjectURL(url), 1000);
    } catch (err) {
      notify({ title: 'Download failed', description: getErrorMessage(err), tone: 'error' });
    }
  };

  const handleRefreshJob = async (jobId: string) => {
    if (!selectedEditionId) return;
    try {
      const fresh = await reportsService.getExportJob(selectedEditionId, jobId);
      await queryClient.invalidateQueries({ queryKey: ['admin', 'exports', selectedEditionId] });
      setLookupJobId('');
      notify({
        title: `Export ${fresh.exportType}: ${fresh.state}`,
        tone: 'success',
      });
    } catch (err) {
      notify({
        title: 'Unable to load export job',
        description: getErrorMessage(err),
        tone: 'error',
      });
    }
  };

  const totalCapturedPaise =
    paymentSummaryQuery.data?.capturedAmountPaise ?? overviewQuery.data?.grossCollectedPaise ?? 0;
  const exportJobs = exportsQuery.data?.items ?? [];

  return (
    <OrganizerAppShell section="Reports & Exports">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · DATA EXPORTS` : 'REPORTS'}
        title="Reports & Controlled Exports"
        description="View aggregate zero-PII edition analytics and generate formula-sanitized, requester-bound CSV exports."
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to generate operational reports."
        />
      ) : (
        <div className="space-y-6">
          <ResponsiveGrid cols={4}>
            <MetricCard
              title="Total applications"
              value={overviewQuery.data?.totalApplications ?? 0}
              note="Available in Applications CSV"
              icon={<BarChart3 className="h-4 w-4" />}
              tone="violet"
              loading={overviewQuery.isLoading}
            />
            <MetricCard
              title="Submitted applications"
              value={overviewQuery.data?.submittedCount ?? 0}
              note="Paid & submitted records"
              icon={<FileSpreadsheet className="h-4 w-4" />}
              tone="green"
              loading={overviewQuery.isLoading}
            />
            <MetricCard
              title="Captured revenue"
              value={formatCompactInrFromPaise(totalCapturedPaise)}
              note="Available in Payments CSV"
              icon={<BarChart3 className="h-4 w-4" />}
              tone="gold"
              loading={paymentSummaryQuery.isLoading}
            />
            <MetricCard
              title="Payment exceptions"
              value={paymentSummaryQuery.data?.ordersByState?.EXCEPTION?.count ?? 0}
              note="Flagged for reconciliation"
              icon={<ShieldCheck className="h-4 w-4" />}
              tone="crimson"
              loading={paymentSummaryQuery.isLoading}
            />
          </ResponsiveGrid>

          {canReadAnalytics && selectionQuery.data && (
            <PanelCard
              title="Selection funnel summary"
              subtitle="Aggregate stage progression and final title allocations (zero PII)"
            >
              {selectionQuery.data.stages.length === 0 ? (
                <p className="m-0 text-xs text-[var(--muted)]">
                  No selection stages configured for this edition yet.
                </p>
              ) : (
                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
                  {selectionQuery.data.stages.map((st) => (
                    <div
                      key={st.id}
                      className="rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3 text-xs"
                    >
                      <p className="m-0 font-semibold text-[var(--ink)]">{st.name}</p>
                      <p className="mt-1 mb-0 text-[11px] text-[var(--muted)]">
                        Current applicants: <strong>{st.currentApplicationCount}</strong>
                      </p>
                      <p className="mt-0.5 mb-0 font-mono text-[10px] text-[#7955A5]">
                        Advanced: {st.countsByResult.ADVANCED} · Invited:{' '}
                        {st.countsByResult.INVITED}
                      </p>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          )}

          <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
            <PanelCard
              title="Generate sanitized CSV export"
              subtitle="Worker generates CSV asynchronously with formula-injection protection and 24-hour expiration."
            >
              <PermissionGate
                capability="REPORT_EXPORT"
                fallback={
                  <AlertBanner tone="warning" title="Export restricted">
                    Your role does not include <code>REPORT_EXPORT</code>.
                  </AlertBanner>
                }
              >
                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                  <div className="rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4">
                    <h3 className="font-editorial m-0 text-lg font-semibold text-[var(--ink)]">
                      Applications Roster CSV
                    </h3>
                    <p className="mt-1 text-xs text-[var(--muted)]">
                      Contestant codes, names, district ties, verification, and selection stages.
                    </p>
                    <PrimaryButton
                      type="button"
                      disabled={Boolean(creatingExportType)}
                      onClick={() => void handleCreateExport('APPLICATIONS_CSV')}
                      className="mt-3 w-full"
                    >
                      <FileSpreadsheet className="h-4 w-4" />
                      {creatingExportType === 'APPLICATIONS_CSV'
                        ? 'Queueing…'
                        : 'Export Applications'}
                    </PrimaryButton>
                  </div>

                  <div className="rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4">
                    <h3 className="font-editorial m-0 text-lg font-semibold text-[var(--ink)]">
                      Payments Ledger CSV
                    </h3>
                    <p className="mt-1 text-xs text-[var(--muted)]">
                      Razorpay order IDs, payment IDs, INR amounts, refunds, and receipt numbers.
                    </p>
                    <PrimaryButton
                      type="button"
                      disabled={Boolean(creatingExportType)}
                      onClick={() => void handleCreateExport('PAYMENTS_CSV')}
                      className="mt-3 w-full"
                    >
                      <FileSpreadsheet className="h-4 w-4" />
                      {creatingExportType === 'PAYMENTS_CSV' ? 'Queueing…' : 'Export Payments'}
                    </PrimaryButton>
                  </div>
                </div>
              </PermissionGate>
            </PanelCard>

            <PanelCard
              title="Historical export jobs & downloads"
              subtitle="Persisted across reloads; downloads are restricted strictly to the requesting organizer."
            >
              <div className="mb-4 flex flex-wrap gap-2">
                <SelectField
                  aria-label="Filter export type"
                  value={exportTypeFilter}
                  onChange={(e) => {
                    setExportTypeFilter(
                      e.target.value as NonNullable<ExportJobQueryParams['exportType']> | '',
                    );
                    setCursorStack([]);
                  }}
                  className="min-w-[140px] flex-1 py-2 text-xs"
                >
                  <option value="">All export types</option>
                  <option value="APPLICATIONS_CSV">APPLICATIONS_CSV</option>
                  <option value="PAYMENTS_CSV">PAYMENTS_CSV</option>
                </SelectField>
                <SelectField
                  aria-label="Filter export state"
                  value={stateFilter}
                  onChange={(e) => {
                    setStateFilter(
                      e.target.value as NonNullable<ExportJobQueryParams['state']> | '',
                    );
                    setCursorStack([]);
                  }}
                  className="min-w-[140px] flex-1 py-2 text-xs"
                >
                  <option value="">All statuses</option>
                  {['PENDING', 'PROCESSING', 'COMPLETED', 'FAILED', 'EXPIRED'].map((st) => (
                    <option key={st} value={st}>
                      {st}
                    </option>
                  ))}
                </SelectField>
              </div>

              <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
                <button
                  type="button"
                  onClick={() => setShowJobLookup((v) => !v)}
                  className="text-[11px] font-semibold text-[#7955A5] underline-offset-2 hover:underline"
                >
                  {showJobLookup ? 'Hide ID lookup' : 'Find export job by ID'}
                </button>
                {exportJobs.some((j) => j.state === 'PENDING' || j.state === 'PROCESSING') && (
                  <span className="text-[11px] text-[#7D5E29]">
                    Worker processing queue (~15s outbox poll)…
                  </span>
                )}
              </div>

              {showJobLookup && (
                <form
                  onSubmit={(e) => {
                    e.preventDefault();
                    if (lookupJobId.trim()) void handleRefreshJob(lookupJobId.trim());
                  }}
                  className="mb-4 flex gap-2"
                >
                  <div className="flex-1">
                    <FormField label="Export Job ID" htmlFor="exp-lookup">
                      <TextInput
                        id="exp-lookup"
                        placeholder="Paste export job ID…"
                        value={lookupJobId}
                        onChange={(e) => setLookupJobId(e.target.value)}
                      />
                    </FormField>
                  </div>
                  <div className="self-end">
                    <SecondaryButton type="submit" disabled={!lookupJobId.trim()}>
                      Check Status
                    </SecondaryButton>
                  </div>
                </form>
              )}

              {exportsQuery.isLoading ? (
                <LoadingSkeleton className="h-36" />
              ) : exportsQuery.error ? (
                <ErrorState
                  error={exportsQuery.error}
                  onRetry={() => void exportsQuery.refetch()}
                />
              ) : exportJobs.length === 0 ? (
                <p className="m-0 text-xs text-[var(--muted)]">
                  No export jobs found for this edition.
                </p>
              ) : (
                <div className="space-y-2.5">
                  {exportJobs.map((job) => (
                    <div
                      key={job.id}
                      className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs"
                    >
                      <div className="space-y-0.5">
                        <div className="flex items-center gap-2">
                          <strong>{job.exportType}</strong>
                          <StatusBadge status={job.state} />
                        </div>
                        <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
                          Job {job.id.slice(0, 8)} · Created {formatIstDateTime(job.createdAt)}
                          {job.completedAt ? ` · Done ${formatIstDateTime(job.completedAt)}` : ''}
                        </p>
                        {(job.requester || job.requestedById) && (
                          <p className="m-0 text-[11px] text-[var(--muted)]">
                            Requested by{' '}
                            {job.requester?.displayName ||
                              job.requester?.staffEmail ||
                              job.requestedById?.slice(0, 8) ||
                              'Organizer'}
                            {job.expiresAt ? ` · Expires ${formatIstDateTime(job.expiresAt)}` : ''}
                          </p>
                        )}
                        {job.failureReason && (
                          <p className="m-0 text-[11px] text-[#9A3434]">
                            Failure: {job.failureReason}
                          </p>
                        )}
                      </div>
                      <div className="flex items-center gap-2">
                        <SecondaryButton
                          type="button"
                          onClick={() => void handleRefreshJob(job.id)}
                          className="px-2.5 py-1.5 text-[11px]"
                        >
                          <RefreshCw className="h-3.5 w-3.5" />
                          Refresh
                        </SecondaryButton>
                        {job.state === 'COMPLETED' && job.authorizedForDownload !== false && (
                          <PrimaryButton
                            type="button"
                            onClick={() => void handleDownload(job)}
                            className="px-3 py-1.5 text-[11px]"
                          >
                            <Download className="h-3.5 w-3.5" />
                            Download CSV
                          </PrimaryButton>
                        )}
                        {job.state === 'COMPLETED' && job.authorizedForDownload === false && (
                          <span className="text-[11px] font-medium text-[var(--muted)]">
                            Requester-bound
                          </span>
                        )}
                      </div>
                    </div>
                  ))}
                  {(cursorStack.length > 0 || exportsQuery.data?.nextCursor) && (
                    <div className="flex items-center justify-between pt-2">
                      <SecondaryButton
                        type="button"
                        disabled={cursorStack.length === 0}
                        onClick={() => setCursorStack((prev) => prev.slice(0, -1))}
                        className="px-3 py-1.5 text-xs"
                      >
                        Previous
                      </SecondaryButton>
                      <SecondaryButton
                        type="button"
                        disabled={!exportsQuery.data?.nextCursor}
                        onClick={() => {
                          if (exportsQuery.data?.nextCursor) {
                            setCursorStack((prev) => [...prev, exportsQuery.data!.nextCursor!]);
                          }
                        }}
                        className="px-3 py-1.5 text-xs"
                      >
                        Next Page
                      </SecondaryButton>
                    </div>
                  )}
                </div>
              )}
            </PanelCard>
          </div>
        </div>
      )}
    </OrganizerAppShell>
  );
}
