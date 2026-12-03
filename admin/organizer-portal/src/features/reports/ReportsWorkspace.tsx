'use client';

import React, { useEffect, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { BarChart3, Download, FileSpreadsheet, RefreshCw, ShieldCheck } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { paymentsService } from '../../services/payments.service';
import { reportsService } from '../../services/reports.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { ExportJobRecord } from '../../services/api/types';
import { formatCompactInrFromPaise, formatIstDateTime } from '../../lib/format';
import { MetricCard, PanelCard } from '../../components/cards/Cards';
import { StepUpDialog } from '../../components/dialogs/StepUpDialog';
import { AlertBanner, EmptyState } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextInput
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

export function ReportsWorkspace() {
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();

  const [exportJobs, setExportJobs] = useState<ExportJobRecord[]>([]);
  const [lookupJobId, setLookupJobId] = useState('');
  const [pendingExportType, setPendingExportType] = useState<
    'APPLICATIONS_CSV' | 'PAYMENTS_CSV' | null
  >(null);

  const dashboardQuery = useQuery({
    queryKey: ['admin', 'dashboard', selectedEditionId],
    queryFn: () => applicationsService.getDashboard(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  const paymentsQuery = useQuery({
    queryKey: ['admin', 'payments', selectedEditionId, 'reports'],
    queryFn: () => paymentsService.listPayments(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  // Poll pending/processing export jobs automatically
  useEffect(() => {
    if (!selectedEditionId) return;
    const activeIds = exportJobs
      .filter((j) => j.state === 'PENDING' || j.state === 'PROCESSING')
      .map((j) => j.id);
    if (activeIds.length === 0) return;

    const timer = window.setInterval(async () => {
      for (const id of activeIds) {
        try {
          const fresh = await reportsService.getExportJob(selectedEditionId, id);
          setExportJobs((prev) => prev.map((item) => (item.id === fresh.id ? fresh : item)));
        } catch {
          // ignore transient poll failures
        }
      }
    }, 3000);

    return () => window.clearInterval(timer);
  }, [exportJobs, selectedEditionId]);

  const handleDownload = async (job: ExportJobRecord) => {
    if (!selectedEditionId) return;
    try {
      const res = await reportsService.downloadExportJob(selectedEditionId, job.id);
      const url = URL.createObjectURL(res.blob);
      const link = document.createElement('a');
      link.href = url;
      link.download =
        res.filename || `${job.exportType.toLowerCase()}_${job.id.slice(0, 8)}.csv`;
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
      setExportJobs((prev) => [fresh, ...prev.filter((j) => j.id !== fresh.id)]);
      setLookupJobId('');
    } catch (err) {
      notify({ title: 'Unable to load export job', description: getErrorMessage(err), tone: 'error' });
    }
  };

  const totalCapturedPaise = (paymentsQuery.data ?? [])
    .filter((p) => p.state === 'CAPTURED' || p.state === 'PARTIALLY_REFUNDED')
    .reduce((acc, p) => acc + p.amountPaise, 0);

  return (
    <OrganizerAppShell section="Reports & Exports">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · DATA EXPORTS` : 'REPORTS'}
        title="Reports & Controlled Exports"
        description="Generate formula-sanitized, asynchronous CSV exports bound strictly to your requesting organizer account."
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
              value={dashboardQuery.data?.totalApplications ?? 0}
              note="Available in Applications CSV"
              icon={<BarChart3 className="h-4 w-4" />}
              tone="violet"
              loading={dashboardQuery.isLoading}
            />
            <MetricCard
              title="Submitted applications"
              value={dashboardQuery.data?.submittedCount ?? 0}
              note="Paid & submitted records"
              icon={<FileSpreadsheet className="h-4 w-4" />}
              tone="green"
              loading={dashboardQuery.isLoading}
            />
            <MetricCard
              title="Captured revenue"
              value={formatCompactInrFromPaise(totalCapturedPaise)}
              note="Available in Payments CSV"
              icon={<BarChart3 className="h-4 w-4" />}
              tone="gold"
              loading={paymentsQuery.isLoading}
            />
            <MetricCard
              title="Payment exceptions"
              value={dashboardQuery.data?.paymentExceptions ?? 0}
              note="Flagged for reconciliation"
              icon={<ShieldCheck className="h-4 w-4" />}
              tone="crimson"
              loading={dashboardQuery.isLoading}
            />
          </ResponsiveGrid>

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
                      onClick={() => setPendingExportType('APPLICATIONS_CSV')}
                      className="mt-3 w-full"
                    >
                      <ShieldCheck className="h-4 w-4" />
                      Export Applications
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
                      onClick={() => setPendingExportType('PAYMENTS_CSV')}
                      className="mt-3 w-full"
                    >
                      <ShieldCheck className="h-4 w-4" />
                      Export Payments
                    </PrimaryButton>
                  </div>
                </div>
              </PermissionGate>
            </PanelCard>

            <PanelCard
              title="Export job status & downloads"
              subtitle="Exports can only be downloaded by the organizer who requested them."
            >
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  if (lookupJobId.trim()) void handleRefreshJob(lookupJobId.trim());
                }}
                className="mb-4 flex gap-2"
              >
                <div className="flex-1">
                  <FormField label="Look up export job UUID" htmlFor="exp-lookup">
                    <TextInput
                      id="exp-lookup"
                      placeholder="Paste export job UUID…"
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

              {exportJobs.length === 0 ? (
                <p className="m-0 text-xs text-[var(--muted)]">
                  No export jobs triggered in this session yet.
                </p>
              ) : (
                <div className="space-y-2.5">
                  {exportJobs.map((job) => (
                    <div
                      key={job.id}
                      className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs"
                    >
                      <div>
                        <div className="flex items-center gap-2">
                          <strong>{job.exportType}</strong>
                          <StatusBadge status={job.state} />
                        </div>
                        <p className="mt-1 mb-0 font-mono text-[10px] text-[var(--muted)]">
                          Job {job.id.slice(0, 8)} · Created {formatIstDateTime(job.createdAt)}
                        </p>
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
                        {job.state === 'COMPLETED' && (
                          <PrimaryButton
                            type="button"
                            onClick={() => void handleDownload(job)}
                            className="px-3 py-1.5 text-[11px]"
                          >
                            <Download className="h-3.5 w-3.5" />
                            Download CSV
                          </PrimaryButton>
                        )}
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          </div>
        </div>
      )}

      <StepUpDialog
        open={Boolean(pendingExportType)}
        scope="REPORT_EXPORT"
        title="Authorize Sanitized CSV Export"
        description={`Generate ${pendingExportType || ''} export bound to your staff account.`}
        onClose={() => setPendingExportType(null)}
        onVerified={async (token) => {
          if (!pendingExportType || !selectedEditionId) return;
          const job = await reportsService.createExportJob(
            selectedEditionId,
            pendingExportType,
            token
          );
          setExportJobs((prev) => [job, ...prev]);
          notify({
            title: 'Export job queued',
            description: `Job ${job.id.slice(0, 8)} is processing in the background worker.`,
            tone: 'success'
          });
        }}
      />
    </OrganizerAppShell>
  );
}
