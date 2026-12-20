'use client';

import React, { useMemo, useRef, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  BarChart3,
  CalendarDays,
  CheckCircle2,
  Download,
  FileSpreadsheet,
  Filter,
  Search,
  ShieldCheck,
  Upload,
  Users,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { reportsService, type ContestantImportPreview } from '../../services/reports.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { formatCompactInrFromPaise } from '../../lib/format';
import { ConfirmDialog } from '../../components/dialogs/ConfirmDialog';
import { AlertBanner, EmptyState, LoadingSkeleton } from '../../components/feedback/States';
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
import {
  GlassPanel,
  StudioDropdown,
  StudioPageHeader,
  StudioStatCard,
} from '../../components/studio/StudioPrimitives';

type ReportScope = 'COMPLETE' | 'PERSONAL' | 'APPLICATION' | 'DOCUMENTS' | 'AUDITION' | 'SELECTION';

type ReportFormat = 'CSV' | 'XLSX';

const REPORT_CATEGORIES: Array<{
  scope: ReportScope;
  title: string;
  description: string;
}> = [
  {
    scope: 'COMPLETE',
    title: 'Complete contestant records',
    description: 'All applicant, registration, verification, and selection fields.',
  },
  {
    scope: 'PERSONAL',
    title: 'Personal information',
    description: 'Names, contact details, date of birth, height, and districts.',
  },
  {
    scope: 'APPLICATION',
    title: 'Application & registration',
    description: 'Application state, eligibility, review, and submission dates.',
  },
  {
    scope: 'DOCUMENTS',
    title: 'Documents & verification',
    description: 'Identity document status, masked ID, and uploaded asset states.',
  },
  {
    scope: 'AUDITION',
    title: 'Audition list',
    description: 'Audition stage, attendance/result status, and final outcome.',
  },
  {
    scope: 'SELECTION',
    title: 'Selection & evaluation',
    description: 'Selection stage, result, final outcome, and review status.',
  },
];

function downloadBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  link.remove();
  window.setTimeout(() => URL.revokeObjectURL(url), 1000);
}

export function ReportsWorkspace() {
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const fileInputRef = useRef<HTMLInputElement>(null);

  const canReadAnalytics = hasCapability('REPORT_READ');
  const canExport = hasCapability('REPORT_EXPORT');

  const [reportScope, setReportScope] = useState<ReportScope>('COMPLETE');
  const [reportFormat, setReportFormat] = useState<ReportFormat>('CSV');
  const [applicationState, setApplicationState] = useState('');
  const [reviewState, setReviewState] = useState('');
  const [identityState, setIdentityState] = useState('');
  const [selectionStageId, setSelectionStageId] = useState('');
  const [auditionStatus, setAuditionStatus] = useState('');
  const [createdFrom, setCreatedFrom] = useState('');
  const [createdTo, setCreatedTo] = useState('');
  const [search, setSearch] = useState('');
  const [applicationSearch, setApplicationSearch] = useState('');
  const [selectedApplicationId, setSelectedApplicationId] = useState('');
  const [importFile, setImportFile] = useState<File | null>(null);
  const [importPreview, setImportPreview] = useState<ContestantImportPreview | null>(null);
  const [importSummary, setImportSummary] = useState<{
    totalRows: number;
    importedRows: number;
    skippedDuplicates: number;
    failedRows: number;
    errors: Array<{ rowNumber: number; errors: string[] }>;
  } | null>(null);
  const [previewingImport, setPreviewingImport] = useState(false);
  const [importing, setImporting] = useState(false);
  const [showImportConfirm, setShowImportConfirm] = useState(false);

  const overviewQuery = useQuery({
    queryKey: ['admin', 'analytics', 'overview', selectedEditionId],
    queryFn: () => reportsService.getAnalyticsOverview(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
  });
  const paymentQuery = useQuery({
    queryKey: ['admin', 'analytics', 'payment-summary', selectedEditionId],
    queryFn: () => reportsService.getPaymentSummaryAnalytics(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
  });
  const selectionQuery = useQuery({
    queryKey: ['admin', 'analytics', 'selection', selectedEditionId],
    queryFn: () => reportsService.getSelectionAnalytics(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAnalytics,
  });
  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canExport,
  });
  const applicationsQuery = useQuery({
    queryKey: ['admin', 'report-applications', selectedEditionId, applicationSearch],
    queryFn: () =>
      applicationsService.listApplications(selectedEditionId!, {
        search: applicationSearch || undefined,
        limit: 50,
      }),
    enabled: Boolean(selectedEditionId) && canExport,
  });

  const selectedApplication = useMemo(
    () => applicationsQuery.data?.items.find((item) => item.id === selectedApplicationId) ?? null,
    [applicationsQuery.data?.items, selectedApplicationId],
  );

  const handleDownloadReport = async (scope = reportScope) => {
    if (!selectedEditionId || !canExport) return;
    try {
      const res = await reportsService.downloadContestantReport(selectedEditionId, {
        scope,
        format: reportFormat,
        applicationState: applicationState || undefined,
        reviewState: reviewState || undefined,
        identityVerificationState: identityState || undefined,
        selectionStageId: selectionStageId || undefined,
        currentSelectionResult: auditionStatus || undefined,
        createdFrom: createdFrom
          ? new Date(`${createdFrom}T00:00:00+05:30`).toISOString()
          : undefined,
        createdTo: createdTo ? new Date(`${createdTo}T23:59:59+05:30`).toISOString() : undefined,
        search: search || undefined,
      });
      downloadBlob(
        res.blob,
        res.filename ||
          `contestants_${scope.toLowerCase()}_${selectedEditionId.slice(0, 8)}.${reportFormat === 'XLSX' ? 'xlsx' : 'csv'}`,
      );
      notify({ title: 'Report downloaded', tone: 'success' });
    } catch (err) {
      notify({ title: 'Report download failed', description: getErrorMessage(err), tone: 'error' });
    }
  };

  const handleDownloadApplication = async () => {
    if (!selectedEditionId || !selectedApplicationId) return;
    try {
      const res = await reportsService.downloadApplicationReport(
        selectedEditionId,
        selectedApplicationId,
        reportFormat,
      );
      downloadBlob(
        res.blob,
        res.filename ||
          `contestant_profile_${selectedApplication?.contestantCode || selectedApplicationId.slice(0, 8)}.${reportFormat === 'XLSX' ? 'xlsx' : 'csv'}`,
      );
      notify({ title: 'Contestant profile downloaded', tone: 'success' });
    } catch (err) {
      notify({
        title: 'Profile download failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    }
  };

  const handleDownloadTemplate = async () => {
    if (!selectedEditionId) return;
    try {
      const res = await reportsService.downloadImportTemplate(selectedEditionId);
      downloadBlob(res.blob, res.filename || 'contestant_import_template.csv');
    } catch (err) {
      notify({
        title: 'Template download failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    }
  };

  const handlePreviewImport = async () => {
    if (!selectedEditionId || !importFile) return;
    setPreviewingImport(true);
    setImportSummary(null);
    try {
      const preview = await reportsService.previewContestantImport(selectedEditionId, importFile);
      setImportPreview(preview);
      notify({
        title: 'Import file validated',
        description: `${preview.validRows} valid, ${preview.duplicateRows} duplicate, ${preview.invalidRows} invalid.`,
        tone: preview.invalidRows > 0 ? 'error' : 'success',
      });
    } catch (err) {
      setImportPreview(null);
      notify({
        title: 'Import preview failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    } finally {
      setPreviewingImport(false);
    }
  };

  const handleConfirmImport = async () => {
    if (!selectedEditionId || !importFile) return;
    setImporting(true);
    try {
      const summary = await reportsService.importContestants(selectedEditionId, importFile);
      setImportSummary(summary);
      setShowImportConfirm(false);
      setImportPreview(null);
      notify({
        title: 'Contestant import completed',
        description: `${summary.importedRows} imported, ${summary.skippedDuplicates} skipped, ${summary.failedRows} failed.`,
        tone: summary.failedRows > 0 ? 'error' : 'success',
      });
    } catch (err) {
      notify({
        title: 'Contestant import failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    } finally {
      setImporting(false);
    }
  };

  const totalCapturedPaise =
    paymentQuery.data?.capturedAmountPaise ?? overviewQuery.data?.grossCollectedPaise ?? 0;

  return (
    <OrganizerAppShell section="Reports & Data Management">
      <PageHeader
        eyebrow={selectedEdition ? selectedEdition.editionLabel : 'REPORTS'}
        title="Reports & Data Management"
        description="Download real contestant data, prepare audition lists, and safely import contestant drafts."
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select a pageant edition"
          description="Choose an edition from the top bar to generate reports or import contestants."
        />
      ) : (
        <div className="space-y-5">
          <ResponsiveGrid cols={4}>
            <StudioStatCard
              label="Total applications"
              value={overviewQuery.data?.totalApplications ?? 0}
              note="Current edition"
              icon={<Users className="h-4 w-4" />}
              tone="violet"
              loading={overviewQuery.isLoading}
            />
            <StudioStatCard
              label="Submitted"
              value={overviewQuery.data?.submittedCount ?? 0}
              note="Registration complete"
              icon={<CheckCircle2 className="h-4 w-4" />}
              tone="green"
              loading={overviewQuery.isLoading}
            />
            <StudioStatCard
              label="Captured revenue"
              value={formatCompactInrFromPaise(totalCapturedPaise)}
              note="Payments ledger"
              icon={<BarChart3 className="h-4 w-4" />}
              tone="amber"
              loading={paymentQuery.isLoading}
            />
            <StudioStatCard
              label="Selection stages"
              value={selectionQuery.data?.stages.length ?? 0}
              note="Audition & evaluation"
              icon={<ShieldCheck className="h-4 w-4" />}
              tone="rose"
              loading={selectionQuery.isLoading}
            />
          </ResponsiveGrid>

          <PermissionGate
            capability="REPORT_EXPORT"
            fallback={
              <AlertBanner tone="warning" title="Reports restricted">
                Your role does not include <code>REPORT_EXPORT</code>.
              </AlertBanner>
            }
          >
            <GlassPanel
              title="Download contestant reports"
              subtitle="Choose a report category, apply database filters, and download the latest records."
              action={
                <div className="flex items-center gap-2">
                  <StudioDropdown
                    ariaLabel="Report format"
                    value={reportFormat}
                    onChange={(value) => setReportFormat(value as ReportFormat)}
                    options={[
                      { value: 'CSV', label: 'CSV' },
                      { value: 'XLSX', label: 'Excel .xlsx' },
                    ]}
                  />
                  <SecondaryButton type="button" onClick={() => void handleDownloadReport()}>
                    <Download className="h-4 w-4" />
                    Download
                  </SecondaryButton>
                </div>
              }
            >
              <div className="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-3">
                {REPORT_CATEGORIES.map((category) => (
                  <button
                    key={category.scope}
                    type="button"
                    onClick={() => {
                      setReportScope(category.scope);
                      void handleDownloadReport(category.scope);
                    }}
                    className={`rounded-[14px] border p-4 text-left transition ${
                      reportScope === category.scope
                        ? 'border-[#8d63d7] bg-[#f5efff]'
                        : 'border-[#eee8f4] bg-white hover:border-[#d8cae9]'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-2">
                      <FileSpreadsheet className="h-5 w-5 text-[#6f49b7]" />
                      {reportScope === category.scope && (
                        <CheckCircle2 className="h-4 w-4 text-[#438A6C]" />
                      )}
                    </div>
                    <p className="mt-3 mb-1 text-sm font-bold text-[#241d30]">{category.title}</p>
                    <p className="m-0 text-[11px] leading-relaxed text-[#7d718c]">
                      {category.description}
                    </p>
                  </button>
                ))}
              </div>

              <div className="mt-4 rounded-[14px] border border-[#eee8f4] bg-[#faf7fd] p-4">
                <div className="mb-3 flex items-center gap-2 text-xs font-bold text-[#554a67]">
                  <Filter className="h-4 w-4 text-[#6f49b7]" />
                  Report filters
                </div>
                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
                  <FormField label="Registration status" htmlFor="report-application-state">
                    <SelectField
                      id="report-application-state"
                      value={applicationState}
                      onChange={(e) => setApplicationState(e.target.value)}
                    >
                      <option value="">All registration states</option>
                      <option value="DRAFT">Draft</option>
                      <option value="ELIGIBILITY_REVIEW_REQUIRED">Eligibility review</option>
                      <option value="PAYMENT_REQUIRED">Payment required</option>
                      <option value="SUBMITTED">Submitted</option>
                      <option value="WITHDRAWAL_REQUESTED">Withdrawal requested</option>
                      <option value="WITHDRAWN">Withdrawn</option>
                    </SelectField>
                  </FormField>
                  <FormField label="Application status" htmlFor="report-review-state">
                    <SelectField
                      id="report-review-state"
                      value={reviewState}
                      onChange={(e) => setReviewState(e.target.value)}
                    >
                      <option value="">All application states</option>
                      <option value="NOT_STARTED">Not started</option>
                      <option value="IN_REVIEW">In review</option>
                      <option value="ACTION_REQUIRED">Action required</option>
                      <option value="RESUBMITTED">Resubmitted</option>
                      <option value="VERIFIED">Verified</option>
                      <option value="NOT_APPROVED">Not approved</option>
                    </SelectField>
                  </FormField>
                  <FormField label="Identity verification" htmlFor="report-identity-state">
                    <SelectField
                      id="report-identity-state"
                      value={identityState}
                      onChange={(e) => setIdentityState(e.target.value)}
                    >
                      <option value="">All verification states</option>
                      <option value="NOT_STARTED">Not started</option>
                      <option value="PENDING_REVIEW">Pending review</option>
                      <option value="UNDER_REVIEW">Under review</option>
                      <option value="VERIFIED">Verified</option>
                      <option value="REUPLOAD_REQUESTED">Re-upload requested</option>
                      <option value="REJECTED">Rejected</option>
                    </SelectField>
                  </FormField>
                  <FormField label="Audition / selection status" htmlFor="report-audition-status">
                    <SelectField
                      id="report-audition-status"
                      value={auditionStatus}
                      onChange={(e) => setAuditionStatus(e.target.value)}
                    >
                      <option value="">All audition statuses</option>
                      <option value="PENDING">Pending</option>
                      <option value="INVITED">Invited</option>
                      <option value="ATTENDED">Attended</option>
                      <option value="ADVANCED">Advanced</option>
                      <option value="NOT_ADVANCED">Not advanced</option>
                      <option value="WITHDRAWN">Withdrawn</option>
                    </SelectField>
                  </FormField>
                  <FormField label="Selection stage" htmlFor="report-stage">
                    <SelectField
                      id="report-stage"
                      value={selectionStageId}
                      onChange={(e) => setSelectionStageId(e.target.value)}
                    >
                      <option value="">All stages</option>
                      {stagesQuery.data?.map((stage) => (
                        <option key={stage.id} value={stage.id}>
                          {stage.name}
                        </option>
                      ))}
                    </SelectField>
                  </FormField>
                  <FormField label="Created from" htmlFor="report-created-from">
                    <TextInput
                      id="report-created-from"
                      type="date"
                      value={createdFrom}
                      onChange={(e) => setCreatedFrom(e.target.value)}
                    />
                  </FormField>
                  <FormField label="Created to" htmlFor="report-created-to">
                    <TextInput
                      id="report-created-to"
                      type="date"
                      value={createdTo}
                      onChange={(e) => setCreatedTo(e.target.value)}
                    />
                  </FormField>
                  <FormField label="Search contestant" htmlFor="report-search">
                    <TextInput
                      id="report-search"
                      value={search}
                      onChange={(e) => setSearch(e.target.value)}
                      placeholder="Name or contestant code"
                    />
                  </FormField>
                </div>
              </div>
            </GlassPanel>

            <div className="grid grid-cols-1 gap-5 xl:grid-cols-2">
              <GlassPanel
                title="Individual contestant profile"
                subtitle="Search by name or contestant code and download the complete latest application profile."
              >
                <div className="flex gap-2">
                  <TextInput
                    aria-label="Search contestant profile"
                    value={applicationSearch}
                    onChange={(e) => setApplicationSearch(e.target.value)}
                    placeholder="Search contestant..."
                  />
                  <SecondaryButton type="button" onClick={() => applicationsQuery.refetch()}>
                    <Search className="h-4 w-4" />
                    Search
                  </SecondaryButton>
                </div>
                {applicationsQuery.isLoading ? (
                  <LoadingSkeleton className="mt-4 h-24" />
                ) : applicationsQuery.data?.items.length ? (
                  <div className="mt-4 space-y-2">
                    {applicationsQuery.data.items.slice(0, 12).map((item) => (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => setSelectedApplicationId(item.id)}
                        className={`flex w-full items-center justify-between rounded-[12px] border px-3 py-2.5 text-left ${
                          selectedApplicationId === item.id
                            ? 'border-[#8d63d7] bg-[#f5efff]'
                            : 'border-[#eee8f4] bg-white'
                        }`}
                      >
                        <div>
                          <p className="m-0 text-xs font-bold text-[#241d30]">
                            {item.fullName || 'Unnamed contestant'}
                          </p>
                          <p className="m-0 text-[10px] text-[#8c809d]">
                            {item.contestantCode || item.id.slice(0, 8)}
                          </p>
                        </div>
                        <StatusBadge status={item.applicationState} />
                      </button>
                    ))}
                    <PrimaryButton
                      type="button"
                      disabled={!selectedApplicationId}
                      onClick={() => void handleDownloadApplication()}
                      className="w-full"
                    >
                      <Download className="h-4 w-4" />
                      Download selected profile
                    </PrimaryButton>
                  </div>
                ) : (
                  <p className="mt-4 text-xs text-[#8c809d]">No contestants found.</p>
                )}
              </GlassPanel>

              <GlassPanel
                title="Import contestants"
                subtitle="Upload a CSV or Excel template. Preview validation and duplicates before confirming."
              >
                <div className="flex flex-wrap gap-2">
                  <SecondaryButton type="button" onClick={() => void handleDownloadTemplate()}>
                    <Download className="h-4 w-4" />
                    Download template
                  </SecondaryButton>
                  <input
                    ref={fileInputRef}
                    type="file"
                    accept=".csv,.xlsx"
                    className="hidden"
                    onChange={(e) => {
                      const file = e.target.files?.[0] ?? null;
                      setImportFile(file);
                      setImportPreview(null);
                      setImportSummary(null);
                    }}
                  />
                  <PrimaryButton type="button" onClick={() => fileInputRef.current?.click()}>
                    <Upload className="h-4 w-4" />
                    Choose CSV / Excel
                  </PrimaryButton>
                </div>

                {importFile && (
                  <div className="mt-3 rounded-[12px] border border-[#eee8f4] bg-[#faf7fd] px-3 py-2 text-xs text-[#655777]">
                    Selected: <strong>{importFile.name}</strong>
                  </div>
                )}

                {importFile && (
                  <SecondaryButton
                    type="button"
                    disabled={previewingImport}
                    onClick={() => void handlePreviewImport()}
                    className="mt-3"
                  >
                    {previewingImport ? 'Validating…' : 'Preview and validate'}
                  </SecondaryButton>
                )}

                {importPreview && (
                  <div className="mt-4 space-y-3">
                    <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
                      {[
                        ['Rows', importPreview.totalRows],
                        ['Valid', importPreview.validRows],
                        ['Duplicates', importPreview.duplicateRows],
                        ['Invalid', importPreview.invalidRows],
                      ].map(([label, value]) => (
                        <div
                          key={String(label)}
                          className="rounded-[10px] border border-[#eee8f4] bg-white p-2 text-center"
                        >
                          <p className="m-0 text-lg font-bold text-[#241d30]">{value}</p>
                          <p className="m-0 text-[9px] font-bold uppercase text-[#91879d]">
                            {label}
                          </p>
                        </div>
                      ))}
                    </div>
                    <div className="max-h-56 overflow-auto rounded-[12px] border border-[#eee8f4]">
                      {importPreview.preview.map((row) => (
                        <div
                          key={row.rowNumber}
                          className="border-b border-[#eee8f4] px-3 py-2 text-[11px] last:border-b-0"
                        >
                          <div className="flex items-center justify-between gap-2">
                            <span className="font-bold text-[#241d30]">
                              Row {row.rowNumber}: {row.fullName || 'Unnamed'}
                            </span>
                            <StatusBadge status={row.status} />
                          </div>
                          {row.errors.length > 0 && (
                            <p className="mt-1 mb-0 text-[#b54e62]">{row.errors.join(' ')}</p>
                          )}
                        </div>
                      ))}
                    </div>
                    <PrimaryButton
                      type="button"
                      disabled={importPreview.validRows === 0 || importing}
                      onClick={() => setShowImportConfirm(true)}
                      className="w-full"
                    >
                      <Upload className="h-4 w-4" />
                      Confirm import
                    </PrimaryButton>
                  </div>
                )}

                {importSummary && (
                  <div className="mt-4 rounded-[12px] border border-[#dbeee4] bg-[#f3fbf6] p-3 text-xs">
                    <p className="m-0 font-bold text-[#2e896b]">Import summary</p>
                    <p className="mt-1 mb-0 text-[#5e7168]">
                      {importSummary.importedRows} imported · {importSummary.skippedDuplicates}{' '}
                      skipped · {importSummary.failedRows} failed
                    </p>
                    {importSummary.errors.length > 0 && (
                      <p className="mt-2 mb-0 text-[#b54e62]">
                        {importSummary.errors
                          .slice(0, 3)
                          .map((error) => `Row ${error.rowNumber}: ${error.errors.join(' ')}`)
                          .join(' | ')}
                      </p>
                    )}
                  </div>
                )}
              </GlassPanel>
            </div>
          </PermissionGate>
        </div>
      )}

      <ConfirmDialog
        open={showImportConfirm}
        title="Confirm contestant import"
        description="Only valid rows will be imported as DRAFT applications. Duplicate and invalid rows will be skipped."
        confirmLabel="Import valid rows"
        loading={importing}
        onClose={() => setShowImportConfirm(false)}
        onConfirm={() => void handleConfirmImport()}
      />
    </OrganizerAppShell>
  );
}
