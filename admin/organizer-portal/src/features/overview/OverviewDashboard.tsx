'use client';

import React, { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useQuery } from '@tanstack/react-query';
import {
  AlertCircle,
  ArrowUpRight,
  Award,
  Bell,
  Calendar,
  CalendarCheck,
  ChevronLeft,
  ChevronRight,
  Clock,
  CreditCard,
  Images,
  Layers,
  Plus,
  Search,
  ShieldCheck,
  Sparkles,
  UserPlus,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { applicationsService } from '../../services/applications.service';
import { auditService } from '../../services/audit.service';
import { eventsService } from '../../services/events.service';
import { paymentsService } from '../../services/payments.service';
import { reportsService } from '../../services/reports.service';
import { selectionService } from '../../services/selection.service';
import { formatRelativeTime, getInitials } from '../../lib/format';
import {
  ApplicationTrendChart,
  type TrendSeriesPoint,
} from '../../components/charts/ApplicationTrendChart';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { PrimaryButton } from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import {
  DistrictBreakdownList,
  EditionReadinessBar,
  FilterPillGroup,
  GlassPanel,
  StudioPageHeader,
} from '../../components/studio/StudioPrimitives';
import { getContestantCodeSummary, humanizeEnum } from '../contestants/contestant-labels';
import { OverviewCalendarPanel } from './OverviewCalendarPanel';
import { OverviewQuickReadinessPanel } from './OverviewQuickReadinessPanel';
import {
  computeEditionReadiness,
  describeAuditActivity,
  formatIstWelcomeDate,
  getIstGreeting,
  type ActivityIconKey,
} from './overview-utils';

const ACTIVITY_ICONS: Record<ActivityIconKey, React.ComponentType<{ className?: string }>> = {
  application: UserPlus,
  identity: ShieldCheck,
  portfolio: Images,
  schedule: CalendarCheck,
  selection: Award,
  payment: CreditCard,
  notification: Bell,
  edition: Layers,
  default: Clock,
};

export function OverviewDashboard() {
  const { user, hasCapability } = useAuth();
  const { editions, selectedEdition, selectedEditionId, isLoading: editionsLoading } = useEdition();

  const eventId = selectedEditionId;
  const canReadDashboard = hasCapability('DASHBOARD_READ');
  const canReadAnalytics = hasCapability('REPORT_READ');
  const canReadApplications = hasCapability('APPLICATION_READ');
  const canReadPayments = hasCapability('PAYMENT_READ');
  const canReadAudit = hasCapability('AUDIT_READ');
  const canReadStages = hasCapability('SELECTION_READ');
  const canReadEvents = hasCapability('EVENT_READ');
  const canCreateSchedule = hasCapability('SCHEDULE_MANAGE');

  const [trendRangeDays, setTrendRangeDays] = useState<7 | 14 | 30 | 90>(30);
  const [contestantSearch, setContestantSearch] = useState('');
  const [debouncedContestantSearch, setDebouncedContestantSearch] = useState('');
  const [contestantCursorStack, setContestantCursorStack] = useState<string[]>([]);
  const currentContestantCursor = contestantCursorStack[contestantCursorStack.length - 1];

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedContestantSearch(contestantSearch.trim());
      setContestantCursorStack([]);
    }, 250);
    return () => window.clearTimeout(timer);
  }, [contestantSearch]);

  useEffect(() => {
    setContestantCursorStack([]);
  }, [eventId]);

  const trendRange = useMemo(() => {
    const to = new Date();
    const from = new Date(to.getTime() - (trendRangeDays - 1) * 24 * 60 * 60 * 1000);
    return { from: from.toISOString(), to: to.toISOString() };
  }, [trendRangeDays]);

  const dashboardQuery = useQuery({
    queryKey: ['admin', 'dashboard', eventId],
    queryFn: () => applicationsService.getDashboard(eventId!),
    enabled: Boolean(eventId) && canReadDashboard,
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

  const appsQuery = useQuery({
    queryKey: [
      'admin',
      'applications',
      eventId,
      'overview',
      debouncedContestantSearch,
      currentContestantCursor,
    ],
    queryFn: () =>
      applicationsService.listApplications(eventId!, {
        limit: 5,
        search: debouncedContestantSearch || undefined,
        cursor: currentContestantCursor,
      }),
    enabled: Boolean(eventId) && canReadApplications,
  });

  const paymentsQuery = useQuery({
    queryKey: ['admin', 'payments', eventId, 'overview'],
    queryFn: () => paymentsService.listPayments(eventId!),
    enabled: Boolean(eventId) && canReadPayments && !canReadDashboard,
  });

  const auditQuery = useQuery({
    queryKey: ['admin', 'audit', eventId, 'overview'],
    queryFn: () => auditService.listAuditLogs(eventId!, undefined, 6),
    enabled: Boolean(eventId) && canReadAudit,
  });

  const adminSchedulesQuery = useQuery({
    queryKey: ['admin', 'schedules', eventId, 'overview'],
    queryFn: () => eventsService.listSchedules(eventId!, { limit: 100 }),
    enabled: Boolean(eventId) && canReadEvents,
  });

  const publicSchedulesQuery = useQuery({
    queryKey: ['public', 'schedules', eventId],
    queryFn: () => eventsService.listPublishedSchedules(eventId!),
    enabled: Boolean(eventId) && !canReadEvents,
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', eventId],
    queryFn: () => selectionService.listStages(eventId!),
    enabled: Boolean(eventId) && canReadStages,
  });

  const dashboard = dashboardQuery.data;
  const overview = analyticsOverviewQuery.data;

  const totalApplications = overview?.totalApplications ?? dashboard?.totalApplications ?? 0;
  const submittedCount = overview?.submittedCount ?? dashboard?.submittedCount ?? 0;
  const verifiedCount = overview?.verifiedCount ?? dashboard?.verifiedCount ?? 0;
  const shortlistedCount = overview?.shortlistedCount ?? dashboard?.shortlistedCount ?? 0;

  const pendingPortfolioCount = dashboard?.pendingReviewCount ?? overview?.pendingReviewCount ?? 0;
  const pendingKycCount = dashboard?.pendingIdCount ?? overview?.pendingIdentityCount ?? 0;
  const actionRequiredCount =
    dashboard?.actionRequiredCount ?? overview?.byReviewState?.ACTION_REQUIRED ?? 0;
  const pendingSelectionCount = dashboard?.pendingSelectionCount ?? 0;

  const pendingRefundCount = useMemo(() => {
    if (typeof dashboard?.pendingRefundCount === 'number') {
      return dashboard.pendingRefundCount;
    }
    if (typeof overview?.pendingRefundCount === 'number') {
      return overview.pendingRefundCount;
    }
    return (paymentsQuery.data ?? []).reduce(
      (sum, p) => sum + (p.refunds?.filter((r) => r.state === 'REQUESTED').length ?? 0),
      0,
    );
  }, [dashboard?.pendingRefundCount, overview?.pendingRefundCount, paymentsQuery.data]);

  const paymentExceptionsCount = dashboard?.paymentExceptions ?? 0;

  const schedules = canReadEvents
    ? (adminSchedulesQuery.data?.items ?? [])
    : (publicSchedulesQuery.data ?? []);
  const schedulesLoading = canReadEvents
    ? adminSchedulesQuery.isLoading
    : publicSchedulesQuery.isLoading;
  const schedulesError = canReadEvents ? adminSchedulesQuery.error : publicSchedulesQuery.error;
  const refetchSchedules = () => {
    if (canReadEvents) {
      void adminSchedulesQuery.refetch();
    } else {
      void publicSchedulesQuery.refetch();
    }
  };

  const publishedScheduleCount = useMemo(() => {
    if (typeof selectedEdition?.publishedScheduleCount === 'number') {
      return selectedEdition.publishedScheduleCount;
    }
    return schedules.filter((s) => s.published).length;
  }, [selectedEdition?.publishedScheduleCount, schedules]);

  const readiness = useMemo(() => {
    if (!selectedEdition) return null;
    const stageCount = stagesQuery.data?.length ?? selectedEdition.selectionStageCount ?? 0;
    return computeEditionReadiness(selectedEdition, stageCount, publishedScheduleCount);
  }, [selectedEdition, stagesQuery.data?.length, publishedScheduleCount]);

  const trendPoints = useMemo<TrendSeriesPoint[]>(() => {
    if (!analyticsTrendsQuery.data) return [];
    const tz = analyticsTrendsQuery.data.timezone || selectedEdition?.timezone || 'Asia/Kolkata';
    return analyticsTrendsQuery.data.points.map((pt) => {
      const dt = new Date(`${pt.date}T00:00:00+05:30`);
      const label = new Intl.DateTimeFormat('en-IN', {
        timeZone: tz,
        day: '2-digit',
        month: 'short',
      }).format(dt);
      return {
        label,
        date: pt.date,
        applications: pt.createdCount,
        submitted: pt.submittedCount,
        verified: pt.verifiedCount ?? 0,
      };
    });
  }, [analyticsTrendsQuery.data, selectedEdition?.timezone]);

  const attentionQueues = useMemo(() => {
    const items: Array<{
      id: string;
      title: string;
      subtitle: string;
      count: number;
      href: string;
      bubbleClass: string;
      icon: React.ComponentType<{ className?: string }>;
      visible: boolean;
    }> = [
      {
        id: 'portfolio',
        title: 'Portfolio review',
        subtitle: 'Submitted profiles waiting for review',
        count: pendingPortfolioCount,
        href: '/portfolio-review',
        bubbleClass: 'bg-[#f1eafb] text-[#8a66b7]',
        icon: Images,
        visible: hasCapability('PORTFOLIO_REVIEW') || hasCapability('REVIEW_QUEUE_READ'),
      },
      {
        id: 'kyc',
        title: 'KYC verification',
        subtitle: 'Identity documents pending verification',
        count: pendingKycCount,
        href: '/identity-verification',
        bubbleClass: 'bg-[#fbedf6] text-[#bb79a5]',
        icon: ShieldCheck,
        visible: hasCapability('IDENTITY_DOCUMENT_READ') || hasCapability('IDENTITY_VERIFY'),
      },
      {
        id: 'action-required',
        title: 'Action required',
        subtitle: 'Contestants requested to update media or details',
        count: actionRequiredCount,
        href: '/contestants?reviewState=ACTION_REQUIRED',
        bubbleClass: 'bg-[#fdf2f2] text-[#ad5e5b]',
        icon: AlertCircle,
        visible: canReadApplications,
      },
      {
        id: 'selection',
        title: 'Pending selection',
        subtitle: 'Verified applicants ready for stage placement',
        count: pendingSelectionCount,
        href: '/selection',
        bubbleClass: 'bg-[#eef3ff] text-[#6d87ba]',
        icon: Sparkles,
        visible: canReadStages,
      },
      {
        id: 'refunds',
        title: 'Refund approvals',
        subtitle: 'Second-person checker authorization',
        count: pendingRefundCount,
        href: '/finance',
        bubbleClass: 'bg-[#f7efdf] text-[#986e31]',
        icon: CreditCard,
        visible: canReadPayments || hasCapability('REFUND_APPROVE'),
      },
    ];

    if (canReadPayments && paymentExceptionsCount > 0) {
      items.push({
        id: 'payment-exceptions',
        title: 'Payment exceptions',
        subtitle: 'Transactions needing finance reconciliation',
        count: paymentExceptionsCount,
        href: '/finance?state=EXCEPTION',
        bubbleClass: 'bg-[#fdf2f2] text-[#ad5e5b]',
        icon: AlertCircle,
        visible: true,
      });
    }

    return items.filter((item) => item.visible);
  }, [
    pendingPortfolioCount,
    pendingKycCount,
    actionRequiredCount,
    pendingSelectionCount,
    pendingRefundCount,
    paymentExceptionsCount,
    hasCapability,
    canReadApplications,
    canReadStages,
    canReadPayments,
  ]);

  const editionTz = selectedEdition?.timezone || 'Asia/Kolkata';
  const organizerName = user?.displayName || user?.email?.split('@')[0] || 'Organizer';
  const greeting = getIstGreeting();
  const todayLabel = formatIstWelcomeDate(new Date(), editionTz);

  const statsLoading = analyticsOverviewQuery.isLoading || dashboardQuery.isLoading;
  const recentContestants = appsQuery.data?.items ?? [];
  const nextContestantCursor = appsQuery.data?.nextCursor ?? null;

  const rightRail =
    !editionsLoading && editions.length === 0 ? undefined : (
      <>
        <OverviewCalendarPanel
          schedules={schedules}
          isLoading={schedulesLoading}
          error={schedulesError}
          onRetry={refetchSchedules}
          timezone={editionTz}
          canCreateSchedule={canCreateSchedule}
        />
        <OverviewQuickReadinessPanel
          edition={selectedEdition}
          steps={readiness?.steps ?? []}
          canReadEdition={canReadEvents}
        />
      </>
    );

  return (
    <OrganizerAppShell section="Overview" rightRail={rightRail}>
      <div className="space-y-4">
        {/* Welcome Section */}
        <StudioPageHeader
          eyebrow={`${todayLabel} · IST`}
          title={`${greeting}, ${organizerName}`}
          description={
            selectedEdition
              ? `Here is what is happening across ${selectedEdition.title} today.`
              : 'Select or create a pageant edition to begin managing applications and schedules.'
          }
          actions={
            selectedEdition ? (
              <Link
                href={`/editions/${selectedEdition.id}`}
                className="inline-flex w-fit items-center gap-2 rounded-full border border-white/95 bg-white/75 px-3.5 py-2 text-[10.5px] font-semibold text-[#5f526f] no-underline shadow-[0_4px_14px_rgba(88,68,128,0.04)] transition-colors hover:bg-white"
              >
                <Calendar className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                <span>
                  {selectedEdition.title} · {humanizeEnum(selectedEdition.state)}
                </span>
              </Link>
            ) : undefined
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
          <>
            {dashboardQuery.error && (
              <ErrorState
                title="Unable to load edition statistics"
                error={dashboardQuery.error}
                onRetry={() => void dashboardQuery.refetch()}
              />
            )}

            {/* Hero + 4 Live Statistics */}
            <section className="mk-glass-hero relative grid grid-cols-1 items-center gap-4 overflow-hidden rounded-[23px] p-5 lg:grid-cols-[1.08fr_0.92fr]">
              <div
                aria-hidden="true"
                className="pointer-events-none absolute -top-36 right-1/4 h-56 w-56 rounded-full bg-[#ddc2ff]/25 blur-sm"
              />
              <div className="relative z-10 min-w-0">
                <span className="inline-flex items-center gap-1.5 rounded-full bg-[#f2eafb] px-2.5 py-1 text-[10px] font-bold text-[#8364ac]">
                  <span className="h-1.5 w-1.5 rounded-full bg-[#a77cdf] shadow-[0_0_0_3px_rgba(167,124,223,0.16)]" />
                  Registration overview
                </span>
                <h2 className="m-0 mt-3 text-[21px] font-bold tracking-[-0.03em] text-[#211b2b] sm:text-[23px]">
                  {selectedEdition
                    ? `${selectedEdition.editionLabel || selectedEdition.title} Operations`
                    : 'Your next chapter starts here.'}
                </h2>
                <p className="mt-1.5 mb-0 max-w-sm text-[11.5px] leading-relaxed text-[#8e849a]">
                  Track contestant intake, keep portfolio and KYC reviews on schedule, and monitor
                  shortlisted applicants in real time.
                </p>
              </div>

              <div className="relative z-10 grid grid-cols-2 gap-2.5">
                {[
                  {
                    id: 'total',
                    label: 'Total applications',
                    value: totalApplications,
                    note: 'Across this edition',
                    href: '/contestants',
                  },
                  {
                    id: 'submitted',
                    label: 'Submitted',
                    value: submittedCount,
                    note: 'Ready for review',
                    href: '/contestants?applicationState=SUBMITTED',
                  },
                  {
                    id: 'verified',
                    label: 'Verified',
                    value: verifiedCount,
                    note: 'Identity & review approved',
                    href: '/contestants?reviewState=VERIFIED',
                  },
                  {
                    id: 'shortlisted',
                    label: 'Shortlisted',
                    value: shortlistedCount,
                    note: 'Advanced applicants',
                    href: '/selection',
                  },
                ].map((stat) => (
                  <Link
                    key={stat.id}
                    href={stat.href}
                    className="group rounded-[16px] border border-white/95 bg-white/78 p-3.5 no-underline transition-all hover:border-[#dfd1f4] hover:bg-white hover:shadow-[0_8px_20px_rgba(92,72,130,0.08)]"
                  >
                    <div className="flex items-center justify-between gap-1">
                      <small className="text-[10.5px] font-semibold text-[#9c93a7]">
                        {stat.label}
                      </small>
                      <ArrowUpRight
                        className="h-3 w-3 text-[#8d63d7] opacity-0 transition-opacity group-hover:opacity-100"
                        aria-hidden="true"
                      />
                    </div>
                    <strong className="mt-1.5 block text-[23px] font-bold tracking-[-0.03em] text-[#211b2b] tabular-nums">
                      {statsLoading ? (
                        <span className="inline-block h-7 w-14 animate-pulse rounded-lg bg-[#ede6f7]" />
                      ) : (
                        stat.value.toLocaleString('en-IN')
                      )}
                    </strong>
                    <span className="mt-0.5 block text-[10px] text-[#988ea2]">{stat.note}</span>
                  </Link>
                ))}
              </div>
            </section>

            {/* Edition Launch Readiness */}
            {selectedEdition && readiness && (
              <EditionReadinessBar
                steps={readiness.steps}
                completedCount={readiness.completedCount}
                totalCount={readiness.totalCount}
                percentage={readiness.percentage}
              />
            )}

            {/* Chart + Recent Activity */}
            <div className="grid grid-cols-1 gap-3.5 lg:grid-cols-[minmax(0,1.35fr)_minmax(240px,0.85fr)]">
              <GlassPanel
                title="Application activity"
                subtitle="Registrations, submissions, and verified applications (IST)"
                action={
                  <div className="flex items-center gap-2">
                    {canReadAnalytics && (
                      <FilterPillGroup
                        size="sm"
                        ariaLabel="Chart range"
                        value={String(trendRangeDays) as '7' | '14' | '30' | '90'}
                        onChange={(v) => setTrendRangeDays(Number(v) as 7 | 14 | 30 | 90)}
                        options={[
                          { value: '7', label: '7D' },
                          { value: '14', label: '14D' },
                          { value: '30', label: '30D' },
                          { value: '90', label: '90D' },
                        ]}
                      />
                    )}
                    {canReadAnalytics && (
                      <Link
                        href="/reports"
                        className="inline-flex items-center gap-0.5 text-[10px] font-bold text-[#8d67bd] no-underline hover:underline"
                      >
                        Reports
                        <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
                      </Link>
                    )}
                  </div>
                }
              >
                {!canReadAnalytics ? (
                  <div className="flex h-[185px] items-center justify-center rounded-2xl border border-dashed border-[var(--lav-line)] bg-[#faf7fd]/80 px-4 text-center text-xs text-[#8c849a]">
                    Application trend analytics require Reports permission for this edition.
                  </div>
                ) : analyticsTrendsQuery.isLoading ? (
                  <LoadingSkeleton className="h-[185px]" />
                ) : analyticsTrendsQuery.error ? (
                  <ErrorState
                    title="Unable to load activity chart"
                    error={analyticsTrendsQuery.error}
                    onRetry={() => void analyticsTrendsQuery.refetch()}
                  />
                ) : (
                  <ApplicationTrendChart
                    points={trendPoints}
                    emptyLabel={`No application activity recorded in the last ${trendRangeDays} days.`}
                  />
                )}
              </GlassPanel>

              <section id="activity" className="mk-glass-panel min-w-0 rounded-[20px] p-4">
                <div className="mb-2 flex items-center justify-between gap-2">
                  <div>
                    <h3 className="m-0 text-[13.5px] font-bold tracking-[-0.01em] text-[#211b2b]">
                      Recent activity
                    </h3>
                    <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                      Latest organizer updates
                    </p>
                  </div>
                  {canReadAudit && (
                    <Link
                      href="/audit"
                      className="inline-flex items-center gap-0.5 text-[10px] font-bold text-[#8d67bd] no-underline hover:underline"
                    >
                      View all
                      <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
                    </Link>
                  )}
                </div>

                {!canReadAudit ? (
                  <div className="rounded-xl border border-dashed border-[var(--lav-line)] bg-[#faf7fd]/80 p-4 text-center text-[11px] text-[#8c849a]">
                    Recent activity feed requires audit log access for this edition.
                  </div>
                ) : auditQuery.isLoading ? (
                  <div className="space-y-2.5 pt-2">
                    <LoadingSkeleton className="h-10" />
                    <LoadingSkeleton className="h-10" />
                    <LoadingSkeleton className="h-10" />
                  </div>
                ) : auditQuery.error ? (
                  <ErrorState
                    title="Unable to load activity"
                    error={auditQuery.error}
                    onRetry={() => void auditQuery.refetch()}
                  />
                ) : (auditQuery.data?.items.length ?? 0) === 0 ? (
                  <div className="rounded-xl border border-dashed border-[var(--lav-line)] bg-[#faf7fd]/80 p-4 text-center text-[11px] text-[#8c849a]">
                    No activity events recorded for this edition yet.
                  </div>
                ) : (
                  <div className="divide-y divide-[var(--lav-line)]">
                    {auditQuery.data!.items.slice(0, 5).map((item) => {
                      const info = describeAuditActivity(item, eventId ?? undefined);
                      const Icon = ACTIVITY_ICONS[info.iconKey];
                      return (
                        <Link
                          key={item.id}
                          href={info.href}
                          className="flex items-start gap-2.5 py-2.5 no-underline transition-opacity hover:opacity-80 first:pt-1 last:pb-0"
                        >
                          <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] bg-[#f2eafb] text-[#8c68bb]">
                            <Icon className="h-3.5 w-3.5" aria-hidden="true" />
                          </span>
                          <div className="min-w-0 flex-1">
                            <b className="block truncate text-[11px] font-bold text-[#211b2b]">
                              {info.title}
                            </b>
                            <span className="mt-0.5 block truncate text-[10px] text-[#8c849a]">
                              {info.subtitle}
                            </span>
                          </div>
                          <span className="shrink-0 text-[10px] text-[#aaa1b2] tabular-nums">
                            {formatRelativeTime(item.createdAt)}
                          </span>
                        </Link>
                      );
                    })}
                  </div>
                )}
              </section>
            </div>

            {/* Recent Contestants + Needs Your Attention */}
            <div className="grid grid-cols-1 gap-3.5 lg:grid-cols-[minmax(0,1.35fr)_minmax(240px,0.85fr)]">
              <section
                id="applications"
                className="mk-glass-panel min-w-0 overflow-hidden rounded-[20px] pt-4 pb-2"
              >
                <div className="flex flex-wrap items-center justify-between gap-2 px-4 pb-2.5">
                  <div>
                    <h3 className="m-0 text-[13.5px] font-bold tracking-[-0.01em] text-[#211b2b]">
                      Recent contestants
                    </h3>
                    <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                      Latest applications in your edition
                    </p>
                  </div>
                  <div className="flex items-center gap-2">
                    {canReadApplications && (
                      <label className="flex h-8 w-40 items-center gap-1.5 rounded-[10px] border border-[var(--lav-line)] bg-white/85 px-2.5 sm:w-48">
                        <Search className="h-3 w-3 shrink-0 text-[#a39aac]" aria-hidden="true" />
                        <input
                          type="search"
                          value={contestantSearch}
                          onChange={(e) => setContestantSearch(e.target.value)}
                          placeholder="Filter contestants…"
                          aria-label="Filter recent contestants"
                          className="w-full min-w-0 border-0 bg-transparent text-[11px] text-[#211b2b] placeholder:text-[#aaa2b3] focus:outline-none"
                        />
                      </label>
                    )}
                    <Link
                      href="/contestants"
                      className="inline-flex items-center gap-0.5 text-[10.5px] font-bold text-[#8d67bd] no-underline hover:underline"
                    >
                      View all
                      <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
                    </Link>
                  </div>
                </div>

                {!canReadApplications ? (
                  <div className="px-4 py-6 text-center text-xs text-[#8c849a]">
                    Contestant directory requires application read access.
                  </div>
                ) : appsQuery.isLoading ? (
                  <div className="space-y-2.5 px-4 py-3">
                    <LoadingSkeleton className="h-10" />
                    <LoadingSkeleton className="h-10" />
                    <LoadingSkeleton className="h-10" />
                  </div>
                ) : appsQuery.error ? (
                  <div className="px-4 pb-3">
                    <ErrorState
                      title="Unable to load contestants"
                      error={appsQuery.error}
                      onRetry={() => void appsQuery.refetch()}
                    />
                  </div>
                ) : recentContestants.length === 0 ? (
                  <div className="px-4 py-6 text-center text-xs text-[#8c849a]">
                    {debouncedContestantSearch
                      ? `No contestants found matching "${debouncedContestantSearch}".`
                      : 'No contestant applications recorded for this edition yet.'}
                  </div>
                ) : (
                  <>
                    <div className="divide-y divide-[var(--lav-line)]">
                      {recentContestants.map((app) => {
                        const codeSummary = getContestantCodeSummary(app);
                        const city = app.currentDistrict?.name || 'Karnataka';
                        const badgeStatus =
                          app.applicationState === 'SUBMITTED' && app.reviewState !== 'NOT_STARTED'
                            ? app.reviewState
                            : app.applicationState;

                        return (
                          <Link
                            key={app.id}
                            href={`/contestants/${app.id}`}
                            className="grid grid-cols-[minmax(0,1.25fr)_auto] items-center gap-2 px-4 py-2.5 no-underline transition-colors hover:bg-white/75 sm:grid-cols-[minmax(0,1.3fr)_auto_0.55fr]"
                          >
                            <div className="flex min-w-0 items-center gap-2.5">
                              <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-gradient-to-br from-[#e6ddfb] to-[#f8e5f4] text-[10px] font-extrabold text-[#75539d]">
                                {getInitials(app.fullName, 'MK')}
                              </span>
                              <div className="min-w-0">
                                <b className="block truncate text-[12px] font-bold text-[#211b2b]">
                                  {app.fullName || 'Unnamed Applicant'}
                                </b>
                                <small className="mt-0.5 block truncate text-[10px] text-[#8c849a]">
                                  {codeSummary.label} · {city}
                                </small>
                              </div>
                            </div>
                            <div className="justify-self-end sm:justify-self-start">
                              <StatusBadge status={badgeStatus} />
                            </div>
                            <div className="hidden text-right text-[10px] text-[#a39aaa] tabular-nums sm:block">
                              {formatRelativeTime(app.submittedAt || app.createdAt)}
                            </div>
                          </Link>
                        );
                      })}
                    </div>

                    {(contestantCursorStack.length > 0 || nextContestantCursor) && (
                      <div className="flex items-center justify-end gap-1.5 border-t border-[var(--lav-line)] px-4 pt-2 pb-1">
                        <button
                          type="button"
                          disabled={contestantCursorStack.length === 0}
                          onClick={() => setContestantCursorStack((prev) => prev.slice(0, -1))}
                          aria-label="Previous contestants page"
                          className="flex h-7 items-center gap-1 rounded-lg border border-[var(--lav-line)] bg-white px-2 text-[10px] font-semibold text-[#6c6278] disabled:opacity-45"
                        >
                          <ChevronLeft className="h-3 w-3" />
                          Prev
                        </button>
                        <button
                          type="button"
                          disabled={!nextContestantCursor}
                          onClick={() => {
                            if (nextContestantCursor) {
                              setContestantCursorStack((prev) => [...prev, nextContestantCursor]);
                            }
                          }}
                          aria-label="Next contestants page"
                          className="flex h-7 items-center gap-1 rounded-lg border border-[var(--lav-line)] bg-white px-2 text-[10px] font-semibold text-[#6c6278] disabled:opacity-45"
                        >
                          Next
                          <ChevronRight className="h-3 w-3" />
                        </button>
                      </div>
                    )}
                  </>
                )}
              </section>

              <section id="actions" className="mk-glass-panel min-w-0 rounded-[20px] p-4">
                <div className="mb-3 flex items-center justify-between gap-2">
                  <div>
                    <h3 className="m-0 text-[13.5px] font-bold tracking-[-0.01em] text-[#211b2b]">
                      Needs your attention
                    </h3>
                    <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                      Pending organizer review queues
                    </p>
                  </div>
                </div>

                {attentionQueues.length === 0 ? (
                  <div className="rounded-xl border border-dashed border-[var(--lav-line)] bg-[#faf7fd]/80 p-4 text-center text-[11px] text-[#8c849a]">
                    No pending review queues available for your role.
                  </div>
                ) : (
                  <div className="space-y-2">
                    {attentionQueues.map((queue) => {
                      const Icon = queue.icon;
                      return (
                        <Link
                          key={queue.id}
                          href={queue.href}
                          className="flex items-center gap-2.5 rounded-[13px] border border-white/95 bg-[#f9f6fc]/90 p-2.5 no-underline transition-all hover:border-[#dfd1f4] hover:bg-white"
                        >
                          <span
                            className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-[10px] ${queue.bubbleClass}`}
                          >
                            <Icon className="h-4 w-4" aria-hidden="true" />
                          </span>
                          <div className="min-w-0 flex-1">
                            <b className="block truncate text-[11.5px] font-bold text-[#211b2b]">
                              {queue.title}
                            </b>
                            <small className="mt-0.5 block truncate text-[10px] text-[#8c849a]">
                              {queue.subtitle}
                            </small>
                          </div>
                          <strong className="shrink-0 text-[13px] font-bold text-[#7854ac] tabular-nums">
                            {statsLoading ? '—' : String(queue.count).padStart(2, '0')}
                          </strong>
                        </Link>
                      );
                    })}
                  </div>
                )}
              </section>
            </div>

            {/* KYC Breakdown & District Representation (Supporting Live Insights) */}
            {(dashboard?.kycCounts || canReadAnalytics) && (
              <div className="grid grid-cols-1 gap-3.5 lg:grid-cols-2">
                {dashboard?.kycCounts && (
                  <section className="mk-glass-panel min-w-0 rounded-[20px] p-4">
                    <div className="mb-2.5 flex items-center justify-between gap-2">
                      <div>
                        <h3 className="m-0 text-[13px] font-bold text-[#211b2b]">
                          KYC status breakdown
                        </h3>
                        <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                          Click a status to open filtered contestants
                        </p>
                      </div>
                    </div>
                    <div className="flex flex-wrap gap-1.5">
                      {[
                        {
                          filter: 'NOT_STARTED',
                          label: 'Missing',
                          count: dashboard.kycCounts.notStarted,
                        },
                        {
                          filter: 'INCOMPLETE',
                          label: 'Incomplete',
                          count: dashboard.kycCounts.incomplete,
                        },
                        {
                          filter: 'PENDING_REVIEW',
                          label: 'Pending',
                          count: dashboard.kycCounts.pendingReview,
                        },
                        {
                          filter: 'UNDER_REVIEW',
                          label: 'Under Review',
                          count: dashboard.kycCounts.underReview,
                        },
                        {
                          filter: 'REUPLOAD_REQUESTED',
                          label: 'Action Required',
                          count: dashboard.kycCounts.actionRequired,
                        },
                        {
                          filter: 'VERIFIED',
                          label: 'Verified',
                          count: dashboard.kycCounts.verified,
                        },
                        {
                          filter: 'REJECTED',
                          label: 'Not Approved',
                          count: dashboard.kycCounts.rejected,
                        },
                      ].map((chip) => (
                        <Link
                          key={chip.filter}
                          href={`/contestants?identityVerificationState=${chip.filter}`}
                          className="inline-flex items-center gap-1.5 rounded-full border border-[var(--lav-line)] bg-white/85 px-2.5 py-1 text-[10.5px] font-semibold text-[#4b3a54] no-underline transition-colors hover:border-[#cbb8d9] hover:bg-white"
                        >
                          <span>{chip.label}</span>
                          <span className="rounded-full bg-[#f1eaff] px-1.5 py-0.5 text-[10px] font-bold text-[#6f49b7] tabular-nums">
                            {chip.count}
                          </span>
                        </Link>
                      ))}
                    </div>
                  </section>
                )}

                {canReadAnalytics && (
                  <section className="mk-glass-panel min-w-0 rounded-[20px] p-4">
                    <div className="mb-2.5 flex items-center justify-between gap-2">
                      <div>
                        <h3 className="m-0 text-[13px] font-bold text-[#211b2b]">
                          District representation
                        </h3>
                        <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                          Top Karnataka districts in this edition
                        </p>
                      </div>
                      <Link
                        href="/reports"
                        className="text-[10px] font-bold text-[#8d67bd] no-underline hover:underline"
                      >
                        Full breakdown
                      </Link>
                    </div>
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
                        maxItems={4}
                      />
                    )}
                  </section>
                )}
              </div>
            )}
          </>
        )}
      </div>
    </OrganizerAppShell>
  );
}
