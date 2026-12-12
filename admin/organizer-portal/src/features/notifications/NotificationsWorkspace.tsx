'use client';

import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Bell, CheckCircle2, Eye, RefreshCw, Send, Users } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { notificationsService } from '../../services/notifications.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { NotificationCampaignQueryParams } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ConfirmDialog } from '../../components/dialogs/ConfirmDialog';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton,
} from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

const campaignSchema = z.object({
  title: z.string().trim().min(3).max(120),
  body: z.string().trim().min(5).max(500),
  segment: z.enum(['ALL_APPLICANTS', 'SUBMITTED_APPLICANTS', 'ACTION_REQUIRED', 'STAGE_RESULT']),
  stageId: z.string().optional(),
  stageResult: z.enum(['INVITED', 'ADVANCED']).optional(),
});

type CampaignForm = z.infer<typeof campaignSchema>;

export function NotificationsWorkspace() {
  const { user } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [stateFilter, setStateFilter] = useState<
    NonNullable<NotificationCampaignQueryParams['state']> | ''
  >('');
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const currentCursor = cursorStack[cursorStack.length - 1];
  const [lookupId, setLookupId] = useState('');
  const [showCampaignLookup, setShowCampaignLookup] = useState(false);
  const [sendCampaignId, setSendCampaignId] = useState<string | null>(null);
  const [sendingCampaign, setSendingCampaign] = useState(false);

  useEffect(() => {
    setCursorStack([]);
    setSendCampaignId(null);
  }, [selectedEditionId]);

  const campaignsQuery = useQuery({
    queryKey: ['admin', 'notification-campaigns', selectedEditionId, stateFilter, currentCursor],
    queryFn: () =>
      notificationsService.listCampaigns(selectedEditionId!, {
        state: stateFilter || undefined,
        cursor: currentCursor,
        limit: 10,
      }),
    enabled: Boolean(selectedEditionId),
    refetchInterval: (query) => {
      const hasInFlight = query.state.data?.items?.some(
        (c) => c.state === 'SENDING' || c.state === 'SCHEDULED',
      );
      return hasInFlight ? 3000 : false;
    },
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
  });

  const form = useForm<CampaignForm>({
    resolver: zodResolver(campaignSchema),
    defaultValues: {
      title: '',
      body: '',
      segment: 'SUBMITTED_APPLICANTS',
      stageId: '',
      stageResult: 'INVITED',
    },
  });

  const watchedSegment = form.watch('segment');

  const invalidateCampaigns = () =>
    queryClient.invalidateQueries({
      queryKey: ['admin', 'notification-campaigns', selectedEditionId],
    });

  const createMutation = useMutation({
    mutationFn: (v: CampaignForm) =>
      notificationsService.createCampaign(selectedEditionId!, {
        title: v.title,
        body: v.body,
        audienceSpec: {
          segment: v.segment,
          ...(v.segment === 'STAGE_RESULT' && v.stageId ? { stageId: v.stageId } : {}),
          ...(v.segment === 'STAGE_RESULT' && v.stageResult ? { stageResult: v.stageResult } : {}),
        },
      }),
    onSuccess: async () => {
      await invalidateCampaigns();
      form.reset();
      notify({
        title: 'Campaign drafted',
        description: 'Run Audience Preview next before requesting approval.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Draft creation failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const previewMutation = useMutation({
    mutationFn: (campaignId: string) =>
      notificationsService.previewAudience(selectedEditionId!, campaignId),
    onSuccess: async (res) => {
      await invalidateCampaigns();
      notify({
        title: `Audience resolved: ${res.resolvedCount} recipients`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Preview failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const approveMutation = useMutation({
    mutationFn: (campaignId: string) =>
      notificationsService.approveCampaign(selectedEditionId!, campaignId),
    onSuccess: async () => {
      await invalidateCampaigns();
      notify({ title: 'Campaign approved', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Approval rejected', description: getErrorMessage(err), tone: 'error' }),
  });

  const refreshMutation = useMutation({
    mutationFn: (campaignId: string) =>
      notificationsService.getCampaign(selectedEditionId!, campaignId),
    onSuccess: async (record) => {
      await invalidateCampaigns();
      setLookupId('');
      notify({ title: `Campaign "${record.title}" loaded (${record.state})`, tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Campaign lookup failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const campaigns = campaignsQuery.data?.items ?? [];

  return (
    <OrganizerAppShell section="Notifications">
      <PageHeader
        eyebrow={
          selectedEdition ? `${selectedEdition.editionLabel} · FCM CAMPAIGNS` : 'NOTIFICATIONS'
        }
        title="Notification Campaigns"
        description="Draft segment-targeted notifications, preview recipient counts, enforce separate-approver governance, and dispatch via worker outbox."
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to manage notification campaigns."
        />
      ) : (
        <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1fr_1.25fr]">
          {/* Draft Campaign Form */}
          <PanelCard
            title="Draft new campaign"
            subtitle="Follows strict Draft → Preview → Separate Approval → Step-Up Send workflow."
          >
            <PermissionGate
              capability="NOTIFICATION_DRAFT"
              fallback={
                <AlertBanner tone="warning" title="Drafting restricted">
                  Your role does not include <code>NOTIFICATION_DRAFT</code>.
                </AlertBanner>
              }
            >
              <form
                onSubmit={form.handleSubmit((v) => createMutation.mutate(v))}
                className="space-y-4"
              >
                <FormField label="Target audience segment" htmlFor="nt-seg" required>
                  <SelectField id="nt-seg" {...form.register('segment')}>
                    <option value="ALL_APPLICANTS">All active applicants</option>
                    <option value="SUBMITTED_APPLICANTS">Submitted & paid applicants</option>
                    <option value="ACTION_REQUIRED">Action required (re-upload pending)</option>
                    <option value="STAGE_RESULT">Selection stage result</option>
                  </SelectField>
                </FormField>

                {watchedSegment === 'STAGE_RESULT' && (
                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                    <FormField label="Selection stage" htmlFor="nt-stage">
                      <SelectField id="nt-stage" {...form.register('stageId')}>
                        <option value="">Any stage</option>
                        {(stagesQuery.data ?? []).map((s) => (
                          <option key={s.id} value={s.id}>
                            {s.name}
                          </option>
                        ))}
                      </SelectField>
                    </FormField>
                    <FormField label="Stage result" htmlFor="nt-st-res">
                      <SelectField id="nt-st-res" {...form.register('stageResult')}>
                        <option value="INVITED">INVITED</option>
                        <option value="ADVANCED">ADVANCED</option>
                      </SelectField>
                    </FormField>
                  </div>
                )}

                <FormField
                  label="Notification title"
                  htmlFor="nt-title"
                  error={form.formState.errors.title?.message}
                  required
                >
                  <TextInput
                    id="nt-title"
                    placeholder="Bengaluru Audition Check-In Times"
                    {...form.register('title')}
                  />
                </FormField>

                <FormField
                  label="Message body"
                  htmlFor="nt-body"
                  error={form.formState.errors.body?.message}
                  required
                >
                  <TextAreaField
                    id="nt-body"
                    rows={4}
                    placeholder="Please arrive at the venue by 9:00 AM IST with your original ID proof."
                    {...form.register('body')}
                  />
                </FormField>

                <FormActions>
                  <PrimaryButton type="submit" disabled={createMutation.isPending}>
                    <Bell className="h-4 w-4" />
                    {createMutation.isPending ? 'Creating draft…' : 'Create Campaign Draft'}
                  </PrimaryButton>
                </FormActions>
              </form>
            </PermissionGate>
          </PanelCard>

          {/* Campaign Lifecycle & Lookup */}
          <div className="space-y-5">
            <div className="space-y-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <button
                  type="button"
                  onClick={() => setShowCampaignLookup((v) => !v)}
                  className="text-[11px] font-semibold text-[#7955A5] underline-offset-2 hover:underline"
                >
                  {showCampaignLookup
                    ? 'Hide campaign ID lookup'
                    : 'Find campaign by ID (advanced)'}
                </button>
                {campaigns.some((c) => c.state === 'SENDING') && (
                  <span className="text-[11px] text-[#7D5E29]">
                    Worker delivering queued push batches (~15s outbox poll)…
                  </span>
                )}
              </div>

              {showCampaignLookup && (
                <PanelCard
                  title="Inspect existing campaign by ID"
                  subtitle="Load any campaign created by another organizer to approve or check delivery status."
                >
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      if (lookupId.trim()) refreshMutation.mutate(lookupId.trim());
                    }}
                    className="flex flex-wrap gap-2.5"
                  >
                    <div className="min-w-[220px] flex-1">
                      <TextInput
                        placeholder="Paste campaign ID…"
                        value={lookupId}
                        onChange={(e) => setLookupId(e.target.value)}
                      />
                    </div>
                    <SecondaryButton
                      type="submit"
                      disabled={refreshMutation.isPending || !lookupId.trim()}
                    >
                      Load Campaign
                    </SecondaryButton>
                  </form>
                </PanelCard>
              )}
            </div>

            <PanelCard
              title="Campaign history & delivery"
              subtitle="Persisted across reloads with drafter/approver separation and delivery counts."
              action={
                <SelectField
                  aria-label="Filter campaign state"
                  value={stateFilter}
                  onChange={(e) => {
                    setStateFilter(
                      e.target.value as NonNullable<NotificationCampaignQueryParams['state']> | '',
                    );
                    setCursorStack([]);
                  }}
                  className="h-9 w-44 py-1 text-xs"
                >
                  <option value="">All statuses</option>
                  {[
                    'DRAFT',
                    'PENDING_APPROVAL',
                    'APPROVED',
                    'SCHEDULED',
                    'SENDING',
                    'SENT',
                    'CANCELLED',
                    'FAILED',
                  ].map((st) => (
                    <option key={st} value={st}>
                      {st}
                    </option>
                  ))}
                </SelectField>
              }
            >
              {campaignsQuery.isLoading ? (
                <LoadingSkeleton className="h-44" />
              ) : campaignsQuery.error ? (
                <ErrorState
                  error={campaignsQuery.error}
                  onRetry={() => void campaignsQuery.refetch()}
                />
              ) : campaigns.length === 0 ? (
                <EmptyState
                  title="No notification campaigns found"
                  description="Draft a new campaign on the left or clear your status filter."
                />
              ) : (
                <div className="space-y-4">
                  {campaigns.map((c) => {
                    const isSelfDrafter = Boolean(user?.id && c.draftedByUserId === user.id);
                    return (
                      <div
                        key={c.id}
                        className="space-y-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4"
                      >
                        <div className="flex flex-wrap items-start justify-between gap-2">
                          <div>
                            <h3 className="font-editorial m-0 text-xl font-semibold text-[var(--ink)]">
                              {c.title}
                            </h3>
                            <p
                              className="mt-0.5 text-[11px] text-[var(--muted)]"
                              title={`Campaign ID: ${c.id}`}
                            >
                              Segment:{' '}
                              <span className="font-semibold">{c.audienceSpecJson.segment}</span>
                            </p>
                          </div>
                          <StatusBadge status={c.state} />
                        </div>

                        <p className="m-0 text-xs text-[#4C3E54]">{c.body}</p>

                        <div className="flex flex-wrap items-center gap-4 text-[11px] text-[var(--muted)]">
                          <span className="inline-flex items-center gap-1 font-semibold text-[var(--ink)]">
                            <Users className="h-3.5 w-3.5 text-[#7955A5]" />
                            Resolved audience: {c.resolvedCount ?? 'Not previewed'}
                          </span>
                          {c.owner && (
                            <span>
                              Owner:{' '}
                              {c.owner.displayName ||
                                c.owner.staffEmail ||
                                c.draftedByUserId.slice(0, 8)}
                            </span>
                          )}
                          {c.deliverySummary && c.deliverySummary.total > 0 && (
                            <span className="font-mono text-[10px]">
                              Sent {c.deliverySummary.sent}/{c.deliverySummary.total}
                              {c.deliverySummary.failed > 0
                                ? ` · Failed ${c.deliverySummary.failed}`
                                : ''}
                            </span>
                          )}
                          <span>Updated: {formatIstDateTime(c.updatedAt)}</span>
                        </div>

                        <div className="flex flex-wrap gap-2 border-t border-[var(--line)] pt-3">
                          <SecondaryButton
                            type="button"
                            onClick={() => previewMutation.mutate(c.id)}
                            disabled={previewMutation.isPending}
                            className="px-3 py-1.5 text-[11px]"
                          >
                            <Eye className="h-3.5 w-3.5" />
                            Preview Audience
                          </SecondaryButton>

                          {c.state === 'DRAFT' && (
                            <PermissionGate capability="NOTIFICATION_APPROVE">
                              <SecondaryButton
                                type="button"
                                disabled={isSelfDrafter || approveMutation.isPending}
                                title={
                                  isSelfDrafter
                                    ? 'Drafter cannot self-approve bulk notifications.'
                                    : 'Approve campaign'
                                }
                                onClick={() => approveMutation.mutate(c.id)}
                                className="px-3 py-1.5 text-[11px]"
                              >
                                <CheckCircle2 className="h-3.5 w-3.5 text-[#438A6C]" />
                                {isSelfDrafter ? 'Needs Distinct Approver' : 'Approve'}
                              </SecondaryButton>
                            </PermissionGate>
                          )}

                          {c.state === 'APPROVED' && (
                            <PermissionGate capability="NOTIFICATION_SEND">
                              <PrimaryButton
                                type="button"
                                onClick={() => setSendCampaignId(c.id)}
                                className="px-3 py-1.5 text-[11px]"
                              >
                                <Send className="h-3.5 w-3.5" />
                                Send Campaign
                              </PrimaryButton>
                            </PermissionGate>
                          )}

                          <SecondaryButton
                            type="button"
                            onClick={() => refreshMutation.mutate(c.id)}
                            className="px-3 py-1.5 text-[11px]"
                          >
                            <RefreshCw className="h-3.5 w-3.5" />
                            Refresh Status
                          </SecondaryButton>
                        </div>
                      </div>
                    );
                  })}
                  {(cursorStack.length > 0 || campaignsQuery.data?.nextCursor) && (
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
                        disabled={!campaignsQuery.data?.nextCursor}
                        onClick={() => {
                          if (campaignsQuery.data?.nextCursor) {
                            setCursorStack((prev) => [...prev, campaignsQuery.data!.nextCursor!]);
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

      <ConfirmDialog
        open={Boolean(sendCampaignId)}
        title="Confirm Bulk Notification Dispatch"
        description="Enqueues the approved campaign into the worker outbox for delivery."
        confirmLabel="Dispatch Campaign"
        loading={sendingCampaign}
        onClose={() => setSendCampaignId(null)}
        onConfirm={async () => {
          if (!sendCampaignId || !selectedEditionId) return;
          setSendingCampaign(true);
          try {
            await notificationsService.sendCampaign(selectedEditionId, sendCampaignId);
            await invalidateCampaigns();
            setSendCampaignId(null);
            notify({
              title: 'Notification campaign dispatched',
              description: 'Enqueued in worker outbox.',
              tone: 'success',
            });
          } catch (err) {
            notify({
              title: 'Dispatch failed',
              description: getErrorMessage(err),
              tone: 'error',
            });
          } finally {
            setSendingCampaign(false);
          }
        }}
      />
    </OrganizerAppShell>
  );
}
