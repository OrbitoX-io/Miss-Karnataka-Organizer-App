'use client';

import React from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  Activity,
  ArrowUpRight,
  Ban,
  Bell,
  CalendarClock,
  Mail,
  RefreshCw,
  RotateCcw,
  Send,
} from 'lucide-react';
import { notificationsService } from '../../services/notifications.service';
import type { QueuedJobSummary, SingleQueueInspectorSnapshot } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { GlassPanel } from '../../components/studio/StudioPrimitives';

interface DeliveryHealthCardProps {
  queuesQuery: ReturnType<
    typeof useQuery<Awaited<ReturnType<typeof notificationsService.getQueues>>>
  >;
  onRefresh: () => void;
  onOpenQueuesTab: () => void;
}

/**
 * Compact live queue and dispatch health card embedded on the Campaigns studio view.
 */
export function DeliveryHealthCard({
  queuesQuery,
  onRefresh,
  onOpenQueuesTab,
}: DeliveryHealthCardProps) {
  const data = queuesQuery.data;

  return (
    <GlassPanel
      title="Delivery health"
      subtitle="Real-time BullMQ workers, outbox queue depth, and upcoming dispatches."
      action={
        <span className="rounded-full bg-[#f4efff] px-2.5 py-0.5 text-[9.5px] font-extrabold tracking-[0.06em] text-[#6f49b7] uppercase">
          Monitor
        </span>
      }
    >
      {queuesQuery.isLoading ? (
        <LoadingSkeleton className="h-44" />
      ) : queuesQuery.error ? (
        <ErrorState error={queuesQuery.error} onRetry={onRefresh} />
      ) : !data ? (
        <EmptyState
          title="Queue health unavailable"
          description="Select an edition to load BullMQ and outbox metrics."
        />
      ) : (
        <div className="space-y-3">
          {/* Broker Status */}
          <div className="flex flex-wrap items-center justify-between gap-2 rounded-[13px] border border-[#eee7f6] bg-[#faf7fd] px-3 py-2.5 text-[11px]">
            <span className="inline-flex items-center gap-2 font-semibold text-[#5a4e6b]">
              <span
                aria-hidden="true"
                className={`h-2 w-2 rounded-full ${
                  data.redisAvailable
                    ? 'bg-[#3ea477] shadow-[0_0_0_4px_#e7f6ed]'
                    : 'bg-[#d09c4a] shadow-[0_0_0_4px_#fbf3e5]'
                }`}
              />
              Queue broker
            </span>
            <strong className={data.redisAvailable ? 'text-[#2e896b]' : 'text-[#a87325]'}>
              {data.redisAvailable ? 'Redis connected' : 'DB outbox fallback'}
            </strong>
          </div>

          {/* Push + Email Mini Queues */}
          <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
            <MiniQueueMetric
              icon={<Bell className="h-3.5 w-3.5 text-[#6f49b7]" aria-hidden="true" />}
              label="Push queue"
              waiting={data.notifications.counts.waiting + data.outboxPending.notifications}
              active={data.notifications.counts.active}
              failed={data.notifications.counts.failed}
              delayed={data.notifications.counts.delayed}
            />
            <MiniQueueMetric
              icon={<Mail className="h-3.5 w-3.5 text-[#6f49b7]" aria-hidden="true" />}
              label="Email queue"
              waiting={data.emailDelivery.counts.waiting + data.outboxPending.emailDelivery}
              active={data.emailDelivery.counts.active}
              failed={data.emailDelivery.counts.failed}
              delayed={data.emailDelivery.counts.delayed}
            />
          </div>

          {/* Scheduled Summary */}
          <div className="flex items-center justify-between rounded-[13px] border border-[#eee7f6] bg-white px-3 py-2.5 text-[11px]">
            <span className="inline-flex items-center gap-1.5 font-semibold text-[#6a5d7d]">
              <CalendarClock className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
              Scheduled &amp; in-flight
            </span>
            <span className="font-bold text-[#241d30] tabular-nums">
              {data.scheduledCampaigns.length}{' '}
              {data.scheduledCampaigns.length === 1 ? 'campaign' : 'campaigns'}
            </span>
          </div>

          {/* Footer Actions */}
          <div className="flex flex-wrap items-center justify-between gap-2 pt-1">
            <button
              type="button"
              onClick={onOpenQueuesTab}
              className="inline-flex h-8 items-center gap-1.5 rounded-[10px] bg-[#211a2b] px-3 text-[11px] font-bold text-white transition-colors hover:bg-[#342845]"
            >
              <span>Open queues &amp; schedule</span>
              <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
            </button>
            <button
              type="button"
              onClick={onRefresh}
              className="inline-flex h-8 items-center gap-1.5 rounded-[10px] border border-[#eae3f0] bg-white px-3 text-[11px] font-bold text-[#6e5f80] transition-colors hover:bg-[#faf7fd]"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              Refresh
            </button>
          </div>
        </div>
      )}
    </GlassPanel>
  );
}

function MiniQueueMetric({
  icon,
  label,
  waiting,
  active,
  delayed,
  failed,
}: {
  icon: React.ReactNode;
  label: string;
  waiting: number;
  active: number;
  delayed: number;
  failed: number;
}) {
  return (
    <div className="rounded-[13px] border border-[#efe9f6] bg-white p-3">
      <div className="flex items-center justify-between gap-2">
        <span className="inline-flex items-center gap-1.5 text-[11px] font-bold text-[#241d30]">
          {icon}
          {label}
        </span>
        <span
          className={`rounded-full px-2 py-0.5 text-[9.5px] font-extrabold tabular-nums ${
            failed > 0 ? 'bg-[#fff0f2] text-[#bf586b]' : 'bg-[#eefaf3] text-[#2e896b]'
          }`}
        >
          {failed > 0 ? `${failed} failed` : 'Healthy'}
        </span>
      </div>
      <div className="mt-2.5 grid grid-cols-3 gap-1.5 text-center">
        <div className="rounded-[9px] bg-[#faf7fd] py-1.5">
          <div className="text-[13px] font-extrabold text-[#241d30] tabular-nums">{waiting}</div>
          <div className="text-[9px] font-bold text-[#8c7fa0] uppercase">Wait</div>
        </div>
        <div className="rounded-[9px] bg-[#faf7fd] py-1.5">
          <div className="text-[13px] font-extrabold text-[#241d30] tabular-nums">{active}</div>
          <div className="text-[9px] font-bold text-[#8c7fa0] uppercase">Active</div>
        </div>
        <div className="rounded-[9px] bg-[#faf7fd] py-1.5">
          <div className="text-[13px] font-extrabold text-[#241d30] tabular-nums">{delayed}</div>
          <div className="text-[9px] font-bold text-[#8c7fa0] uppercase">Delay</div>
        </div>
      </div>
    </div>
  );
}

function QueueCountsCard({
  title,
  subtitle,
  snapshot,
  outboxPending,
}: {
  title: string;
  subtitle: string;
  snapshot: SingleQueueInspectorSnapshot;
  outboxPending: number;
}) {
  const stats = [
    { label: 'Waiting', val: snapshot.counts.waiting },
    { label: 'Active', val: snapshot.counts.active },
    { label: 'Delayed', val: snapshot.counts.delayed },
    { label: 'Completed', val: snapshot.counts.completed },
    { label: 'Failed', val: snapshot.counts.failed },
    { label: 'Outbox Pending', val: outboxPending },
  ];
  return (
    <GlassPanel title={title} subtitle={subtitle}>
      <div className="grid grid-cols-3 gap-2 sm:grid-cols-6">
        {stats.map((s) => (
          <div
            key={s.label}
            className="rounded-[12px] border border-[#f0eaf7] bg-[#faf7fd] px-2 py-2.5 text-center"
          >
            <div className="text-[17px] font-extrabold text-[#241d30] tabular-nums">{s.val}</div>
            <div className="mt-0.5 text-[9px] font-extrabold tracking-[0.06em] text-[#91879d] uppercase">
              {s.label}
            </div>
          </div>
        ))}
      </div>
    </GlassPanel>
  );
}

/**
 * Full-page BullMQ & Outbox inspector tab content for delayed/failed job management.
 */
export function QueuesAndSchedulePanel({
  queuesQuery,
  onRefresh,
  onSendNow,
  onCancel,
  onRetryJob,
  isRetrying,
}: {
  queuesQuery: ReturnType<
    typeof useQuery<Awaited<ReturnType<typeof notificationsService.getQueues>>>
  >;
  onRefresh: () => void;
  onSendNow: (campaignId: string) => void;
  onCancel: (campaignId: string) => void;
  onRetryJob: (queueName: 'notifications' | 'email-delivery', jobId: string) => void;
  isRetrying: boolean;
}) {
  if (queuesQuery.isLoading) {
    return <LoadingSkeleton className="h-56" />;
  }
  if (queuesQuery.error) {
    return <ErrorState error={queuesQuery.error} onRetry={onRefresh} />;
  }
  const data = queuesQuery.data;
  if (!data) return null;

  const failedRows: Array<{ queue: 'notifications' | 'email-delivery'; job: QueuedJobSummary }> = [
    ...data.notifications.failedJobs.map((job) => ({ queue: 'notifications' as const, job })),
    ...data.emailDelivery.failedJobs.map((job) => ({ queue: 'email-delivery' as const, job })),
  ];

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3 rounded-[16px] border border-white/95 bg-white/85 px-4 py-3 shadow-[0_6px_18px_rgba(92,72,130,0.04)]">
        <div className="inline-flex items-center gap-2 text-xs text-[#6f657b]">
          <span
            aria-hidden="true"
            className={`h-2 w-2 rounded-full ${
              data.redisAvailable
                ? 'bg-[#3ea477] shadow-[0_0_0_4px_#e7f6ed]'
                : 'bg-[#d09c4a] shadow-[0_0_0_4px_#fbf3e5]'
            }`}
          />
          <Activity className="h-4 w-4 text-[#6f49b7]" aria-hidden="true" />
          <span>BullMQ / Redis status:</span>
          <strong className={data.redisAvailable ? 'text-[#2e896b]' : 'text-[#a87325]'}>
            {data.redisAvailable ? 'Connected' : 'Unavailable (using DB outbox fallback)'}
          </strong>
        </div>
        <button
          type="button"
          onClick={onRefresh}
          className="inline-flex h-8 items-center gap-1.5 rounded-[10px] border border-[#eae3f0] bg-white px-3 text-[11px] font-bold text-[#6e5f80] hover:bg-[#faf7fd]"
        >
          <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
          Refresh Queues
        </button>
      </div>

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
        <QueueCountsCard
          title="Push Notification Queue (notifications)"
          subtitle="Handles bulk FCM campaigns, scheduled delayed jobs, and per-user pushes."
          snapshot={data.notifications}
          outboxPending={data.outboxPending.notifications}
        />
        <QueueCountsCard
          title="Transactional & Campaign Email (email-delivery)"
          subtitle="Handles welcome greetings, registration, receipts, KYC/review, and campaign emails."
          snapshot={data.emailDelivery}
          outboxPending={data.outboxPending.emailDelivery}
        />
      </div>

      <GlassPanel
        title="Scheduled & In-Flight Campaigns"
        subtitle="Campaigns waiting in the delayed queue or actively delivering."
        action={
          <span className="rounded-full bg-[#fff5e4] px-2.5 py-0.5 text-[9.5px] font-extrabold text-[#a87325]">
            LIVE QUEUE VIEW
          </span>
        }
      >
        {data.scheduledCampaigns.length === 0 ? (
          <EmptyState
            title="No scheduled or active campaigns"
            description="Schedule an approved campaign from the Campaigns tab to see it queued here."
          />
        ) : (
          <div className="divide-y divide-dashed divide-[#eee8f3]">
            {data.scheduledCampaigns.map((c) => (
              <div
                key={c.id}
                className="flex flex-wrap items-center justify-between gap-3 py-3 first:pt-0 last:pb-0"
              >
                <div className="space-y-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-[12px] font-bold text-[#241d30]">{c.title}</span>
                    <StatusBadge status={c.state} />
                  </div>
                  <div className="text-[10.5px] text-[#9b91a6]">
                    Channels: {(c.channels ?? ['FCM']).join(' + ')}
                    {c.scheduledFor
                      ? ` · Dispatch at ${formatIstDateTime(c.scheduledFor)}`
                      : ' · Dispatching now'}
                    {c.imageUrl ? ' · With Image' : ''}
                  </div>
                </div>
                {c.state === 'SCHEDULED' && (
                  <div className="flex gap-2">
                    <button
                      type="button"
                      onClick={() => onSendNow(c.id)}
                      className="inline-flex h-8 items-center gap-1 rounded-[10px] bg-[#211a2b] px-3 text-[11px] font-bold text-white hover:bg-[#342845]"
                    >
                      <Send className="h-3.5 w-3.5" aria-hidden="true" />
                      Send Now
                    </button>
                    <button
                      type="button"
                      onClick={() => onCancel(c.id)}
                      className="inline-flex h-8 items-center gap-1 rounded-[10px] border border-[#f7dfe4] bg-[#fff4f5] px-3 text-[11px] font-bold text-[#bf586b] hover:bg-[#fcebef]"
                    >
                      <Ban className="h-3.5 w-3.5" aria-hidden="true" />
                      Cancel
                    </button>
                  </div>
                )}
              </div>
            ))}
          </div>
        )}
      </GlassPanel>

      <GlassPanel
        title="Delayed Queue Jobs (BullMQ)"
        subtitle="Future-dated notification jobs currently parked in Redis delayed sets."
      >
        {data.notifications.delayedJobs.length === 0 ? (
          <p className="m-0 text-xs text-[var(--muted)]">No delayed jobs in queue.</p>
        ) : (
          <div className="divide-y divide-dashed divide-[#eee8f3]">
            {data.notifications.delayedJobs.map((job) => (
              <div
                key={job.id}
                className="flex flex-wrap items-center justify-between gap-2 py-2.5 text-xs first:pt-0 last:pb-0"
              >
                <div>
                  <span className="font-mono font-bold text-[#241d30]">{job.name}</span>
                  {job.campaignId && (
                    <span className="ml-2 text-[#9b91a6]">
                      Campaign: {job.campaignId.slice(0, 8)}…
                    </span>
                  )}
                </div>
                <span className="rounded-full bg-[#f1ebfa] px-2.5 py-0.5 text-[10px] font-bold text-[#6f49b7]">
                  {job.processAt ? `Runs at ${formatIstDateTime(job.processAt)}` : 'Delayed'}
                </span>
              </div>
            ))}
          </div>
        )}
      </GlassPanel>

      <GlassPanel
        title="Failed Queue Jobs"
        subtitle="Jobs that exhausted automatic retries and can be manually re-queued."
        action={
          failedRows.length > 0 ? (
            <span className="rounded-full bg-[#fff0f2] px-2.5 py-0.5 text-[9.5px] font-extrabold text-[#c45d70]">
              {failedRows.length} FAILED
            </span>
          ) : undefined
        }
      >
        {failedRows.length === 0 ? (
          <p className="m-0 text-xs text-[var(--muted)]">No failed notification or email jobs.</p>
        ) : (
          <div className="space-y-2">
            {failedRows.map(({ queue, job }) => (
              <div
                key={`${queue}:${job.id}`}
                className="flex flex-wrap items-center justify-between gap-3 rounded-[12px] border border-[#f5dfe4] bg-[#fff8f9] px-3 py-2.5 text-xs"
              >
                <div className="space-y-0.5">
                  <div className="font-bold text-[#241d30]">
                    [{queue}] {job.name}{' '}
                    <span className="font-mono text-[10px] text-[#9b91a6]">#{job.id}</span>
                  </div>
                  <div className="text-[11px] text-[#b54e62]">
                    {job.failedReason || 'Unknown worker error'} (Attempts: {job.attemptsMade})
                  </div>
                </div>
                <button
                  type="button"
                  disabled={isRetrying}
                  onClick={() => onRetryJob(queue, job.id)}
                  className="inline-flex h-8 items-center gap-1 rounded-[10px] border border-[#eae3f0] bg-white px-3 text-[11px] font-bold text-[#6e5f80] hover:bg-[#faf7fd] disabled:opacity-45"
                >
                  <RotateCcw className="h-3.5 w-3.5" aria-hidden="true" />
                  Retry
                </button>
              </div>
            ))}
          </div>
        )}
      </GlassPanel>
    </div>
  );
}
