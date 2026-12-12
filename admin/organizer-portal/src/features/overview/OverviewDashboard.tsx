'use client';

import React, { useMemo, useState } from 'react';
import Link from 'next/link';
import { useQuery } from '@tanstack/react-query';
import {
  AlertCircle,
  CalendarDays,
  CheckCircle2,
  Circle,
  Clock,
  CreditCard,
  FileCheck2,
  Images,
  Plus,
  ShieldCheck,
  Sparkles,
  Users,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { applicationsService } from '../../services/applications.service';
import { auditService } from '../../services/audit.service';
import { eventsService } from '../../services/events.service';
import { paymentsService } from '../../services/payments.service';
import { reportsService } from '../../services/reports.service';
import { selectionService } from '../../services/selection.service';
import {
  formatCompactInrFromPaise,
  formatIstDate,
  formatIstMonthDay,
  formatRelativeTime,
  getInitials,
} from '../../lib/format';
import { EditionBranding } from '../../components/branding/BrandMarks';
import { ActionCard, MetricCard, PanelCard } from '../../components/cards/Cards';
import {
  ApplicationTrendChart,
  type TrendSeriesPoint,
} from '../../components/charts/ApplicationTrendChart';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { PrimaryButton, SecondaryButton } from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

function getIstGreeting(): string {
  const hourStr = new Intl.DateTimeFormat('en-IN', {
    timeZone: 'Asia/Kolkata',
    hour: 'numeric',
    hour12: false,
  }).format(new Date());
  const hour = Number(hourStr);
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

export function OverviewDashboard() {
  const { user, hasCapability } = useAuth();
  const { editions, selectedEdition, selectedEditionId, isLoading: editionsLoading } = useEdition();

  const eventId = selectedEditionId;
  const canReadAnalytics = hasCapability('REPORT_READ');
  const [trendRangeDays, setTrendRangeDays] = useState<7 | 14 | 30 | 90>(30);

  const trendRange = useMemo(() => {
    const to = new Date();
    const from = new Date(to.getTime() - (trendRangeDays - 1) * 24 * 60 * 60 * 1000);
    return { from: from.toISOString(), to: to.toISOString() };
  }, [trendRangeDays]);

  const dashboardQuery = useQuery({
    queryKey: ['admin', 'dashboard', eventId],
    queryFn: () => applicationsService.getDashboard(eventId!),
    enabled: Boolean(eventId) && hasCapability('DASHBOARD_READ'),
  });

  const analyticsOverviewQuery = useQuery({
    queryKey: ['admin', 'analytics', 'overview', eventId],
    queryFn: () => reportsService.getAnalyticsOverview(eventId!),
    enabled: Boolean(eventId) && canReadAnalytics,
  });

  const analyticsTrendsQuery = useQuery({
    queryKey: ['admin', 'analytics', 'trends', eventId, trendRangeDays],
    queryFn: () => reportsService.getApplicationTrends(eventId!, trendRange),
    enabled: Boolean(eventId) && canReadAnalytics,
  });

  const analyticsDistrictsQuery = useQuery({
    queryKey: ['admin', 'analytics', 'districts', eventId],
    queryFn: () => reportsService.getDistrictAnalytics(eventId!),
    enabled: Boolean(eventId) && canReadAnalytics,
  });

  const analyticsPaymentsQuery = useQuery({
    queryKey: ['admin', 'analytics', 'payment-summary', eventId],
    queryFn: () => reportsService.getPaymentSummaryAnalytics(eventId!),
    enabled: Boolean(eventId) && canReadAnalytics,
  });

  const appsQuery = useQuery({
    queryKey: ['admin', 'applications', eventId, 'overview'],
    queryFn: () => applicationsService.listApplications(eventId!, { limit: 25 }),
    enabled: Boolean(eventId) && hasCapability('APPLICATION_READ'),
  });

  const paymentsQuery = useQuery({
    queryKey: ['admin', 'payments', eventId, 'overview'],
    queryFn: () => paymentsService.listPayments(eventId!),
    enabled: Boolean(eventId) && hasCapability('PAYMENT_READ'),
  });

  const auditQuery = useQuery({
    queryKey: ['admin', 'audit', eventId, 'overview'],
    queryFn: () => auditService.listAuditLogs(eventId!, undefined, 6),
    enabled: Boolean(eventId) && hasCapability('AUDIT_READ'),
  });

  const schedulesQuery = useQuery({
    queryKey: ['public', 'schedules', eventId],
    queryFn: () => eventsService.listPublishedSchedules(eventId!),
    enabled: Boolean(eventId),
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', eventId],
    queryFn: () => selectionService.listStages(eventId!),
    enabled: Boolean(eventId) && hasCapability('SELECTION_READ'),
  });

  const recentApps = appsQuery.data?.items ?? [];
  const payments = paymentsQuery.data ?? [];
  const overview = analyticsOverviewQuery.data;
  const paymentSummary = analyticsPaymentsQuery.data;

  const paymentTotals = useMemo(() => {
    if (paymentSummary || overview) {
      return {
        capturedPaise: paymentSummary?.capturedAmountPaise ?? overview?.grossCollectedPaise ?? 0,
        capturedCount: overview?.capturedPaymentCount ?? 0,
        pendingRefunds: overview?.pendingRefundCount ?? 0,
      };
    }
    const capturedPaise = payments
      .filter((p) => p.state === 'CAPTURED' || p.state === 'PARTIALLY_REFUNDED')
      .reduce((sum, p) => sum + p.amountPaise, 0);
    const pendingRefunds = payments.reduce(
      (sum, p) => sum + (p.refunds?.filter((r) => r.state === 'REQUESTED').length ?? 0),
      0,
    );
    return {
      capturedPaise,
      capturedCount: payments.filter((p) => p.state === 'CAPTURED').length,
      pendingRefunds,
    };
  }, [payments, paymentSummary, overview]);

  const verifiedCount = useMemo(
    () => overview?.verifiedCount ?? recentApps.filter((a) => a.reviewState === 'VERIFIED').length,
    [overview, recentApps],
  );

  const shortlistedCount = useMemo(
    () =>
      overview?.shortlistedCount ??
      recentApps.filter(
        (a) =>
          a.currentSelectionResult === 'INVITED' ||
          a.currentSelectionResult === 'ADVANCED' ||
          a.finalOutcome === 'WINNER' ||
          a.finalOutcome === 'TITLE_HOLDER' ||
          a.finalOutcome === 'RUNNER_UP',
      ).length,
    [overview, recentApps],
  );

  const readinessSteps = useMemo(() => {
    if (!selectedEdition) return [];
    const stageCount = stagesQuery.data?.length ?? selectedEdition.selectionStageCount ?? 0;
    const publishedSchedulesCount =
      selectedEdition.publishedScheduleCount ?? schedulesQuery.data?.length ?? 0;

    return [
      {
        id: 'eligibility',
        label: 'Eligibility Rules Published',
        done: Boolean(selectedEdition.activeEligibilityVersionId),
        href: `/editions/${selectedEdition.id}`,
      },
      {
        id: 'fees',
        label: 'Registration Fee Set',
        done: Boolean(selectedEdition.activeFeeVersionId),
        href: `/editions/${selectedEdition.id}`,
      },
      {
        id: 'stages',
        label: `Selection Stages (${stageCount})`,
        done: stageCount > 0,
        href: '/selection',
      },
      {
        id: 'schedules',
        label: `Published Schedule (${publishedSchedulesCount})`,
        done: publishedSchedulesCount > 0,
        href: '/events',
      },
      {
        id: 'open',
        label: `Edition Live (${selectedEdition.state})`,
        done: selectedEdition.state !== 'DRAFT',
        href: `/editions/${selectedEdition.id}`,
      },
    ];
  }, [selectedEdition, stagesQuery.data?.length, schedulesQuery.data?.length]);

  const completedReadinessCount = readinessSteps.filter((s) => s.done).length;

  const trendPoints = useMemo<TrendSeriesPoint[]>(() => {
    if (analyticsTrendsQuery.data) {
      return analyticsTrendsQuery.data.points.map((pt) => {
        const dt = new Date(`${pt.date}T00:00:00+05:30`);
        const label = new Intl.DateTimeFormat('en-IN', {
          timeZone: 'Asia/Kolkata',
          day: '2-digit',
          month: 'short',
        }).format(dt);
        return {
          label,
          applications: pt.createdCount,
          verified: pt.submittedCount,
        };
      });
    }
    if (recentApps.length === 0) return [];
    const buckets = new Map<string, { applications: number; verified: number }>();
    const ordered = [...recentApps].reverse();
    for (const app of ordered) {
      const dt = app.createdAt ? new Date(app.createdAt) : null;
      if (!dt || Number.isNaN(dt.getTime())) continue;
      const key = new Intl.DateTimeFormat('en-IN', {
        timeZone: 'Asia/Kolkata',
        day: '2-digit',
        month: 'short',
      }).format(dt);
      const curr = buckets.get(key) ?? { applications: 0, verified: 0 };
      curr.applications += 1;
      if (app.reviewState === 'VERIFIED' || app.applicationState === 'SUBMITTED') {
        curr.verified += 1;
      }
      buckets.set(key, curr);
    }
    return Array.from(buckets.entries())
      .slice(-8)
      .map(([label, counts]) => ({ label, ...counts }));
  }, [analyticsTrendsQuery.data, recentApps]);

  const organizerName = user?.displayName || user?.email?.split('@')[0] || 'Organizer Team';
  const greeting = getIstGreeting();
  const todayIst = formatIstDate(new Date());

  return (
    <OrganizerAppShell section="Overview">
      <PageHeader
        eyebrow={`OFFICIAL PAGEANT OPERATIONS · ${todayIst} (IST)`}
        title={`${greeting}, ${organizerName}`}
        description={
          selectedEdition
            ? `Live operational metrics for ${selectedEdition.title} (${selectedEdition.editionLabel}).`
            : 'Select or create a pageant edition to begin managing applications and schedules.'
        }
        actions={
          <>
            {selectedEdition && (
              <EditionBranding
                title={selectedEdition.title}
                editionLabel={selectedEdition.editionLabel}
              />
            )}
            <Link href="/events" className="no-underline">
              <SecondaryButton type="button">
                <CalendarDays className="h-3.5 w-3.5" />
                Schedule Event
              </SecondaryButton>
            </Link>
            <Link href="/editions" className="no-underline">
              <PrimaryButton type="button">
                <Plus className="h-3.5 w-3.5" />
                Manage Editions
              </PrimaryButton>
            </Link>
          </>
        }
      />

      {!editionsLoading && editions.length === 0 ? (
        <EmptyState
          showPalace
          title="No pageant editions created yet"
          description="Create your first Miss Karnataka annual edition to configure eligibility rules, registration fees, contestant intake, and schedules."
          action={
            <Link href="/editions" className="no-underline">
              <PrimaryButton type="button">
                <Plus className="h-4 w-4" />
                Create First Edition
              </PrimaryButton>
            </Link>
          }
        />
      ) : (
        <div className="space-y-5">
          {dashboardQuery.error && (
            <ErrorState
              title="Unable to load edition KPIs"
              error={dashboardQuery.error}
              onRetry={() => void dashboardQuery.refetch()}
            />
          )}

          {selectedEdition && (
            <PanelCard
              title="Edition launch readiness"
              subtitle="Live checklist derived from edition eligibility, fees, selection rounds, schedules, and publication state."
              action={
                <span
                  className={`rounded-full px-3 py-1 text-[11px] font-semibold ${
                    completedReadinessCount === readinessSteps.length
                      ? 'bg-[#E9F3ED] text-[#2C5B44]'
                      : 'bg-[#FBF6EC] text-[#8E6526]'
                  }`}
                >
                  {completedReadinessCount} / {readinessSteps.length} Complete
                </span>
              }
            >
              <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-5">
                {readinessSteps.map((step) => (
                  <Link
                    key={step.id}
                    href={step.href}
                    className={`flex items-center gap-2.5 rounded-xl border px-3 py-2.5 text-xs no-underline transition-colors ${
                      step.done
                        ? 'border-[#C9E2D4] bg-[#F5FBF7] text-[#2C5B44] hover:border-[#9CCBB0]'
                        : 'border-[var(--line)] bg-[#FCFAFC] text-[#5E4A68] hover:border-[#D5AD6A]'
                    }`}
                  >
                    {step.done ? (
                      <CheckCircle2 className="h-4 w-4 shrink-0 text-[#438A6C]" />
                    ) : (
                      <Circle className="h-4 w-4 shrink-0 text-[#B7A9C0]" />
                    )}
                    <span className="font-medium leading-tight">{step.label}</span>
                  </Link>
                ))}
              </div>
            </PanelCard>
          )}

          {/* Key Metric Cards — strictly live backend counts */}
          <ResponsiveGrid cols={4}>
            <MetricCard
              title="Total applications"
              value={overview?.totalApplications ?? dashboardQuery.data?.totalApplications ?? 0}
              note="All draft & submitted records"
              icon={<Users className="h-4 w-4" />}
              tone="violet"
              href="/contestants"
              loading={analyticsOverviewQuery.isLoading || dashboardQuery.isLoading}
            />
            <MetricCard
              title="Paid & submitted"
              value={overview?.submittedCount ?? dashboardQuery.data?.submittedCount ?? 0}
              note={
                paymentSummary || paymentsQuery.data
                  ? `${formatCompactInrFromPaise(paymentTotals.capturedPaise)} captured`
                  : 'Confirmed registration fees'
              }
              icon={<CreditCard className="h-4 w-4" />}
              tone="green"
              href="/finance"
              loading={analyticsPaymentsQuery.isLoading || dashboardQuery.isLoading}
            />
            <MetricCard
              title="Pending portfolio reviews"
              value={overview?.pendingReviewCount ?? dashboardQuery.data?.pendingReviewCount ?? 0}
              note="Awaiting reviewer decision"
              icon={<Images className="h-4 w-4" />}
              tone="gold"
              href="/portfolio-review"
              loading={analyticsOverviewQuery.isLoading || dashboardQuery.isLoading}
            />
            <MetricCard
              title="Pending KYC verification"
              value={overview?.pendingIdentityCount ?? dashboardQuery.data?.pendingIdCount ?? 0}
              note="KYC (identity document verification) queue"
              icon={<ShieldCheck className="h-4 w-4" />}
              tone="crimson"
              href="/identity-verification"
              loading={analyticsOverviewQuery.isLoading || dashboardQuery.isLoading}
            />
          </ResponsiveGrid>

          {dashboardQuery.data?.kycCounts && (
            <PanelCard
              title="KYC status breakdown"
              subtitle="KYC (identity document verification) across active applications. Click a status to open filtered contestants."
            >
              <div className="flex flex-wrap gap-2">
                {[
                  {
                    filter: 'NOT_STARTED',
                    label: 'KYC Missing',
                    count: dashboardQuery.data.kycCounts.notStarted,
                  },
                  {
                    filter: 'INCOMPLETE',
                    label: 'KYC Incomplete',
                    count: dashboardQuery.data.kycCounts.incomplete,
                  },
                  {
                    filter: 'PENDING_REVIEW',
                    label: 'KYC Pending',
                    count: dashboardQuery.data.kycCounts.pendingReview,
                  },
                  {
                    filter: 'UNDER_REVIEW',
                    label: 'KYC Under Review',
                    count: dashboardQuery.data.kycCounts.underReview,
                  },
                  {
                    filter: 'REUPLOAD_REQUESTED',
                    label: 'KYC Action Required',
                    count: dashboardQuery.data.kycCounts.actionRequired,
                  },
                  {
                    filter: 'VERIFIED',
                    label: 'KYC Verified',
                    count: dashboardQuery.data.kycCounts.verified,
                  },
                  {
                    filter: 'REJECTED',
                    label: 'KYC Not Approved',
                    count: dashboardQuery.data.kycCounts.rejected,
                  },
                ].map((chip) => (
                  <Link
                    key={chip.filter}
                    href={`/contestants?identityVerificationState=${chip.filter}`}
                    className="inline-flex items-center gap-2 rounded-full border border-[var(--line)] bg-[#FCFAFC] px-3 py-1.5 text-xs font-semibold text-[#4B3A54] no-underline transition-colors hover:border-[#CBB8D9] hover:bg-[#F5EFF9]"
                  >
                    <span>{chip.label}</span>
                    <span className="rounded-full bg-[#EFE7FA] px-2 py-0.5 text-[11px] font-bold text-[#5E3E82]">
                      {chip.count}
                    </span>
                  </Link>
                ))}
              </div>
            </PanelCard>
          )}

          {/* Secondary Operational Metrics */}
          <ResponsiveGrid cols={4}>
            <MetricCard
              title="Payment exceptions"
              value={
                paymentSummary?.ordersByState?.EXCEPTION?.count ??
                dashboardQuery.data?.paymentExceptions ??
                0
              }
              note="Requires finance reconciliation"
              icon={<AlertCircle className="h-4 w-4" />}
              tone="crimson"
              href="/finance?state=EXCEPTION"
              loading={analyticsPaymentsQuery.isLoading || dashboardQuery.isLoading}
            />
            <MetricCard
              title="Verified applicants"
              value={verifiedCount}
              note={
                overview
                  ? 'Edition total verified'
                  : `From latest ${recentApps.length} applications`
              }
              icon={<CheckCircle2 className="h-4 w-4" />}
              tone="green"
              href="/contestants?reviewState=VERIFIED"
              loading={analyticsOverviewQuery.isLoading || appsQuery.isLoading}
            />
            <MetricCard
              title="Shortlisted / advanced"
              value={shortlistedCount}
              note={`${stagesQuery.data?.length ?? 0} selection stages configured`}
              icon={<Sparkles className="h-4 w-4" />}
              tone="violet"
              href="/selection"
              loading={analyticsOverviewQuery.isLoading || appsQuery.isLoading}
            />
            <MetricCard
              title="Pending refunds"
              value={paymentTotals.pendingRefunds}
              note="Awaiting second-person approval"
              icon={<FileCheck2 className="h-4 w-4" />}
              tone="gold"
              href="/finance"
              loading={analyticsOverviewQuery.isLoading || paymentsQuery.isLoading}
            />
          </ResponsiveGrid>

          {/* Trend Chart + Operational Activity */}
          <div className="grid grid-cols-1 gap-5 xl:grid-cols-[1.65fr_1fr]">
            <PanelCard
              title="Application activity"
              subtitle="Daily registrations and submitted applications aggregated in Asia/Kolkata"
              action={
                <div className="flex flex-wrap items-center gap-2">
                  {canReadAnalytics && (
                    <div
                      role="group"
                      aria-label="Trend window"
                      className="inline-flex rounded-lg border border-[var(--line)] bg-white p-0.5 text-[11px]"
                    >
                      {([7, 14, 30, 90] as const).map((days) => (
                        <button
                          key={days}
                          type="button"
                          onClick={() => setTrendRangeDays(days)}
                          className={`rounded-md px-2 py-1 font-semibold transition-colors ${
                            trendRangeDays === days
                              ? 'bg-[#28192F] text-[#FFF7E8]'
                              : 'text-[#5E4A68] hover:bg-[#FAF7FB]'
                          }`}
                        >
                          {days}d
                        </button>
                      ))}
                    </div>
                  )}
                  <Link
                    href="/reports"
                    className="text-xs font-semibold text-[#7955A5] no-underline hover:underline"
                  >
                    Open reports →
                  </Link>
                </div>
              }
            >
              {analyticsTrendsQuery.isLoading || appsQuery.isLoading ? (
                <LoadingSkeleton className="h-[220px]" />
              ) : (
                <ApplicationTrendChart
                  points={trendPoints}
                  emptyLabel="No applicant submissions recorded for this edition window."
                />
              )}
            </PanelCard>

            <PanelCard
              title="Operational activity"
              subtitle="Latest recorded organizer and system audit events"
              action={
                <Link
                  href="/audit"
                  className="text-xs font-semibold text-[#7955A5] no-underline hover:underline"
                >
                  Audit log →
                </Link>
              }
              noPadding
            >
              {auditQuery.isLoading ? (
                <div className="space-y-3 p-5">
                  <LoadingSkeleton className="h-10" />
                  <LoadingSkeleton className="h-10" />
                  <LoadingSkeleton className="h-10" />
                </div>
              ) : auditQuery.error ? (
                <div className="p-5 text-xs text-[var(--muted)]">
                  Audit activity requires <code>AUDIT_READ</code> permission for this edition.
                </div>
              ) : (auditQuery.data?.items.length ?? 0) === 0 ? (
                <div className="p-5 text-xs text-[var(--muted)]">
                  No audit events recorded for this edition yet.
                </div>
              ) : (
                <div className="divide-y divide-[#F0ECF1] px-5 pb-3">
                  {auditQuery.data!.items.map((item) => (
                    <div key={item.id} className="flex items-start gap-3 py-3">
                      <span className="mt-0.5 flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-[#F1EBF7] text-[#7955A5]">
                        <Clock className="h-3.5 w-3.5" />
                      </span>
                      <div className="min-w-0 flex-1">
                        <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">
                          {item.action.replace(/_/g, ' ')}
                        </p>
                        <p className="mt-0.5 truncate text-[11px] text-[var(--muted)]">
                          {item.entityType} · {formatRelativeTime(item.createdAt)}
                        </p>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          </div>

          {/* Recent Applications + Upcoming Schedule & Action Center */}
          <div className="grid grid-cols-1 gap-5 xl:grid-cols-[1.65fr_1fr]">
            <PanelCard
              title="Recent applications"
              subtitle="Latest contestant submissions and current review status"
              action={
                <Link
                  href="/contestants"
                  className="text-xs font-semibold text-[#7955A5] no-underline hover:underline"
                >
                  View all →
                </Link>
              }
              noPadding
            >
              {appsQuery.isLoading ? (
                <div className="space-y-3 p-5">
                  <LoadingSkeleton className="h-11" />
                  <LoadingSkeleton className="h-11" />
                  <LoadingSkeleton className="h-11" />
                </div>
              ) : recentApps.length === 0 ? (
                <div className="p-6 text-center text-xs text-[var(--muted)]">
                  No contestant applications found for this edition yet.
                </div>
              ) : (
                <div className="overflow-x-auto px-5 pb-4">
                  <table className="w-full min-w-[540px] border-collapse text-left">
                    <thead>
                      <tr className="border-b border-[var(--line)] bg-[#F8F5F9] text-[10px] font-bold tracking-[0.09em] text-[#8E8193] uppercase">
                        <th className="rounded-l-lg px-3 py-2.5">Contestant</th>
                        <th className="px-3 py-2.5">Stage</th>
                        <th className="px-3 py-2.5">Review</th>
                        <th className="px-3 py-2.5">Updated</th>
                        <th className="rounded-r-lg px-3 py-2.5 text-right">Profile</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-[#F0ECF1]">
                      {recentApps.slice(0, 6).map((app) => (
                        <tr key={app.id} className="hover:bg-[#FCFAFC]">
                          <td className="px-3 py-3">
                            <div className="flex items-center gap-2.5">
                              <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#F1EBF7] text-[11px] font-bold text-[#6E4A97]">
                                {getInitials(app.fullName, 'MK')}
                              </span>
                              <div className="min-w-0">
                                <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">
                                  {app.fullName || 'Unnamed Applicant'}
                                </p>
                                <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
                                  {app.contestantCode || app.id.slice(0, 8)}
                                </p>
                              </div>
                            </div>
                          </td>
                          <td className="px-3 py-3">
                            <StatusBadge status={app.applicationState} />
                          </td>
                          <td className="px-3 py-3">
                            <StatusBadge status={app.reviewState} />
                          </td>
                          <td className="px-3 py-3 text-[11px] text-[var(--muted)]">
                            {formatRelativeTime(app.submittedAt || app.createdAt)}
                          </td>
                          <td className="px-3 py-3 text-right">
                            <Link
                              href={`/contestants/${app.id}`}
                              className="text-xs font-semibold text-[#7955A5] no-underline hover:underline"
                            >
                              Open
                            </Link>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </PanelCard>

            <div className="space-y-5">
              <PanelCard
                title="Action center"
                subtitle="Priority organizer queues requiring attention"
              >
                <div className="space-y-2.5">
                  <ActionCard
                    title="Portfolio review queue"
                    description="Approve or request slot-level re-uploads"
                    count={dashboardQuery.data?.pendingReviewCount ?? 0}
                    href="/portfolio-review"
                    tone="gold"
                    icon={<Images className="h-4 w-4" />}
                  />
                  <ActionCard
                    title="Identity verification"
                    description="Step-up authorized document verification"
                    count={dashboardQuery.data?.pendingIdCount ?? 0}
                    href="/identity-verification"
                    tone="crimson"
                    icon={<ShieldCheck className="h-4 w-4" />}
                  />
                  <ActionCard
                    title="Refund approvals"
                    description="Checker authorization for requested refunds"
                    count={paymentTotals.pendingRefunds}
                    href="/finance"
                    tone="violet"
                    icon={<CreditCard className="h-4 w-4" />}
                  />
                </div>
              </PanelCard>

              <PanelCard
                title="Upcoming schedule"
                subtitle="Published milestones in Asia/Kolkata"
                action={
                  <Link
                    href="/events"
                    className="text-xs font-semibold text-[#7955A5] no-underline hover:underline"
                  >
                    Manage →
                  </Link>
                }
                noPadding
              >
                {schedulesQuery.isLoading ? (
                  <div className="space-y-2.5 p-5">
                    <LoadingSkeleton className="h-12" />
                    <LoadingSkeleton className="h-12" />
                  </div>
                ) : (schedulesQuery.data?.length ?? 0) === 0 ? (
                  <div className="p-5 text-xs text-[var(--muted)]">
                    No published schedule items yet. Add milestones in Events & Schedule.
                  </div>
                ) : (
                  <div className="divide-y divide-[#F0ECF1] px-5 pb-3">
                    {schedulesQuery.data!.slice(0, 4).map((item, idx) => {
                      const d = formatIstMonthDay(item.startsAt);
                      return (
                        <Link
                          key={item.id}
                          href="/events"
                          className="flex items-center gap-3 py-3 no-underline hover:opacity-85"
                        >
                          <div
                            className={`flex h-12 w-11 shrink-0 flex-col items-center justify-center rounded-lg ${
                              idx % 2 === 1
                                ? 'bg-[#F7EFDF] text-[#A77B39]'
                                : 'bg-[#F2ECF7] text-[#7955A5]'
                            }`}
                          >
                            <span className="text-[9px] font-bold tracking-wider">{d.month}</span>
                            <strong className="font-editorial text-lg leading-none">{d.day}</strong>
                          </div>
                          <div className="min-w-0 flex-1">
                            <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">
                              {item.title}
                            </p>
                            <p className="mt-0.5 truncate text-[11px] text-[var(--muted)]">
                              {d.time} · {item.venueDetails || item.scheduleType}
                            </p>
                          </div>
                        </Link>
                      );
                    })}
                  </div>
                )}
              </PanelCard>

              {canReadAnalytics && (
                <PanelCard
                  title="District representation"
                  subtitle="Aggregate distribution across Karnataka districts"
                >
                  {analyticsDistrictsQuery.isLoading ? (
                    <LoadingSkeleton className="h-24" />
                  ) : (analyticsDistrictsQuery.data?.districts?.length ?? 0) === 0 ? (
                    <p className="m-0 text-xs text-[var(--muted)]">
                      No district registration totals recorded yet.
                    </p>
                  ) : (
                    <div className="space-y-2.5 text-xs">
                      {analyticsDistrictsQuery.data!.districts.slice(0, 5).map((d) => {
                        const total = analyticsDistrictsQuery.data!.totalApplications || 1;
                        const pct = Math.round((d.applicationCount / total) * 100);
                        return (
                          <div key={d.districtId ?? d.districtCode} className="space-y-1">
                            <div className="flex items-center justify-between">
                              <span className="font-medium text-[var(--ink)]">
                                {d.districtName}
                              </span>
                              <span className="tabular-nums text-[11px] text-[var(--muted)]">
                                {d.applicationCount} ({pct}%)
                              </span>
                            </div>
                            <div className="h-1.5 w-full overflow-hidden rounded-full bg-[#EFE9F3]">
                              <div
                                className="h-full rounded-full bg-[#7955A5]"
                                style={{ width: `${Math.max(4, pct)}%` }}
                              />
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  )}
                </PanelCard>
              )}
            </div>
          </div>
        </div>
      )}
    </OrganizerAppShell>
  );
}
