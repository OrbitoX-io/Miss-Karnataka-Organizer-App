'use client';

import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  Activity,
  Ban,
  Bell,
  CalendarClock,
  CheckCircle2,
  Eye,
  Image as ImageIcon,
  Layers,
  RefreshCw,
  RotateCcw,
  Send,
  Upload,
  Users,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { notificationsService } from '../../services/notifications.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type {
  NotificationCampaignQueryParams,
  QueuedJobSummary,
  SingleQueueInspectorSnapshot,
} from '../../services/api/types';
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
  channelMode: z.enum(['FCM', 'EMAIL', 'BOTH']),
  imageMode: z.enum(['NONE', 'UPLOAD', 'URL']),
  imageUrl: z.string().trim().optional(),
  scheduleMode: z.enum(['IMMEDIATE', 'SCHEDULED']),
  scheduledLocal: z.string().optional(),
  stageId: z.string().optional(),
  stageResult: z.enum(['INVITED', 'ADVANCED']).optional(),
});

type CampaignForm = z.infer<typeof campaignSchema>;

function toDefaultLocalDateTime(): string {
  const d = new Date(Date.now() + 30 * 60 * 1000);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function NotificationsWorkspace() {
  const { user } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [activeTab, setActiveTab] = useState<'campaigns' | 'queues'>('campaigns');
  const [stateFilter, setStateFilter] = useState<
    NonNullable<NotificationCampaignQueryParams['state']> | ''
  >('');
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const currentCursor = cursorStack[cursorStack.length - 1];
  const [lookupId, setLookupId] = useState('');
  const [showCampaignLookup, setShowCampaignLookup] = useState(false);
  const [sendCampaignId, setSendCampaignId] = useState<string | null>(null);
  const [sendingCampaign, setSendingCampaign] = useState(false);
  const [scheduleTarget, setScheduleTarget] = useState<{ id: string; title: string } | null>(null);
  const [scheduleDialogLocal, setScheduleDialogLocal] = useState<string>(toDefaultLocalDateTime);
  const [uploadedImage, setUploadedImage] = useState<{
    publicAssetId: string;
    publicUrl: string;
    previewUrl: string;
    fileName: string;
  } | null>(null);
  const [uploadingImage, setUploadingImage] = useState(false);

  useEffect(() => {
    setCursorStack([]);
    setSendCampaignId(null);
    setScheduleTarget(null);
    setUploadedImage(null);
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

  const queuesQuery = useQuery({
    queryKey: ['admin', 'notification-queues', selectedEditionId],
    queryFn: () => notificationsService.getQueues(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && activeTab === 'queues',
    refetchInterval: activeTab === 'queues' ? 5000 : false,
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
      channelMode: 'BOTH',
      imageMode: 'NONE',
      imageUrl: '',
      scheduleMode: 'IMMEDIATE',
      scheduledLocal: toDefaultLocalDateTime(),
      stageId: '',
      stageResult: 'INVITED',
    },
  });

  const watchedSegment = form.watch('segment');
  const watchedImageMode = form.watch('imageMode');
  const watchedImageUrl = form.watch('imageUrl');
  const watchedScheduleMode = form.watch('scheduleMode');

  const invalidateAll = async () => {
    await Promise.all([
      queryClient.invalidateQueries({
        queryKey: ['admin', 'notification-campaigns', selectedEditionId],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'notification-queues', selectedEditionId],
      }),
    ]);
  };

  const handleImageFileSelect = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file || !selectedEditionId) return;
    if (!['image/jpeg', 'image/png'].includes(file.type)) {
      notify({
        title: 'Unsupported image format',
        description: 'Please upload a JPEG or PNG image.',
        tone: 'error',
      });
      return;
    }
    setUploadingImage(true);
    try {
      const res = await notificationsService.uploadCampaignImage(selectedEditionId, file);
      const previewUrl = URL.createObjectURL(file);
      setUploadedImage({
        publicAssetId: res.publicAssetId,
        publicUrl: res.publicUrl,
        previewUrl,
        fileName: file.name,
      });
      notify({
        title: 'Notification image uploaded',
        description: 'Image is queued for virus scan & optimization and attached to your draft.',
        tone: 'success',
      });
    } catch (err) {
      notify({
        title: 'Image upload failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    } finally {
      setUploadingImage(false);
    }
  };

  const createMutation = useMutation({
    mutationFn: (v: CampaignForm) => {
      let scheduledForIso: string | undefined;
      if (v.scheduleMode === 'SCHEDULED' && v.scheduledLocal) {
        const dt = new Date(v.scheduledLocal);
        if (Number.isNaN(dt.getTime()) || dt.getTime() <= Date.now() + 10_000) {
          throw new Error('Scheduled time must be in the future.');
        }
        scheduledForIso = dt.toISOString();
      }

      if (v.imageMode === 'UPLOAD' && !uploadedImage) {
        throw new Error('Upload a campaign image or switch image mode to None.');
      }
      if (v.imageMode === 'URL' && (!v.imageUrl || !/^https?:\/\//i.test(v.imageUrl))) {
        throw new Error('Enter a valid http:// or https:// image URL.');
      }

      return notificationsService.createCampaign(selectedEditionId!, {
        title: v.title,
        body: v.body,
        channels:
          v.channelMode === 'BOTH'
            ? ['FCM', 'EMAIL']
            : v.channelMode === 'EMAIL'
              ? ['EMAIL']
              : ['FCM'],
        ...(v.imageMode === 'UPLOAD' && uploadedImage
          ? { imageAssetId: uploadedImage.publicAssetId, imageUrl: uploadedImage.publicUrl }
          : v.imageMode === 'URL' && v.imageUrl
            ? { imageUrl: v.imageUrl }
            : {}),
        ...(scheduledForIso ? { scheduledFor: scheduledForIso } : {}),
        audienceSpec: {
          segment: v.segment,
          ...(v.segment === 'STAGE_RESULT' && v.stageId ? { stageId: v.stageId } : {}),
          ...(v.segment === 'STAGE_RESULT' && v.stageResult ? { stageResult: v.stageResult } : {}),
        },
      });
    },
    onSuccess: async () => {
      await invalidateAll();
      form.reset({
        title: '',
        body: '',
        segment: 'SUBMITTED_APPLICANTS',
        channelMode: 'BOTH',
        imageMode: 'NONE',
        imageUrl: '',
        scheduleMode: 'IMMEDIATE',
        scheduledLocal: toDefaultLocalDateTime(),
        stageId: '',
        stageResult: 'INVITED',
      });
      setUploadedImage(null);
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
      await invalidateAll();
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
      await invalidateAll();
      notify({ title: 'Campaign approved', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Approval rejected', description: getErrorMessage(err), tone: 'error' }),
  });

  const scheduleMutation = useMutation({
    mutationFn: ({ campaignId, scheduledFor }: { campaignId: string; scheduledFor: string }) =>
      notificationsService.scheduleCampaign(selectedEditionId!, campaignId, scheduledFor),
    onSuccess: async () => {
      await invalidateAll();
      setScheduleTarget(null);
      notify({
        title: 'Campaign scheduled',
        description: 'Added to the delayed BullMQ queue for automatic dispatch.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Scheduling failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const cancelMutation = useMutation({
    mutationFn: (campaignId: string) =>
      notificationsService.cancelCampaign(selectedEditionId!, campaignId),
    onSuccess: async () => {
      await invalidateAll();
      notify({ title: 'Campaign cancelled', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Cancel failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const retryJobMutation = useMutation({
    mutationFn: ({
      queueName,
      jobId,
    }: {
      queueName: 'notifications' | 'email-delivery';
      jobId: string;
    }) => notificationsService.retryQueueJob(selectedEditionId!, queueName, jobId),
    onSuccess: async () => {
      await invalidateAll();
      notify({ title: 'Job re-queued for retry', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Retry failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const refreshMutation = useMutation({
    mutationFn: (campaignId: string) =>
      notificationsService.getCampaign(selectedEditionId!, campaignId),
    onSuccess: async (record) => {
      await invalidateAll();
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
          selectedEdition ? `${selectedEdition.editionLabel} · FCM & EMAIL` : 'NOTIFICATIONS'
        }
        title="Notification Campaigns, Schedules & Queues"
        description="Draft rich-image or text notifications for FCM & Email, schedule delayed delivery, monitor BullMQ queues, and enforce dual-approver governance."
        actions={
          selectedEditionId ? (
            <div className="inline-flex rounded-full border border-[var(--line)] bg-[#FAF7FC] p-1">
              <button
                type="button"
                onClick={() => setActiveTab('campaigns')}
                className={`inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 text-xs font-semibold transition ${
                  activeTab === 'campaigns'
                    ? 'bg-[#5B2472] text-white shadow-sm'
                    : 'text-[#5C4C66] hover:text-[#24142C]'
                }`}
              >
                <Bell className="h-3.5 w-3.5" />
                Campaigns
              </button>
              <button
                type="button"
                onClick={() => setActiveTab('queues')}
                className={`inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 text-xs font-semibold transition ${
                  activeTab === 'queues'
                    ? 'bg-[#5B2472] text-white shadow-sm'
                    : 'text-[#5C4C66] hover:text-[#24142C]'
                }`}
              >
                <Layers className="h-3.5 w-3.5" />
                Queues &amp; Schedule
              </button>
            </div>
          ) : null
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to manage notification campaigns."
        />
      ) : activeTab === 'queues' ? (
        <QueuesAndSchedulePanel
          queuesQuery={queuesQuery}
          onRefresh={() => void queuesQuery.refetch()}
          onSendNow={(id) => setSendCampaignId(id)}
          onCancel={(id) => cancelMutation.mutate(id)}
          onRetryJob={(queueName, jobId) => retryJobMutation.mutate({ queueName, jobId })}
          isRetrying={retryJobMutation.isPending}
        />
      ) : (
        <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1fr_1.25fr]">
          {/* Draft Campaign Form */}
          <PanelCard
            title="Draft new campaign"
            subtitle="Supports FCM + Email, optional banner image, and immediate or scheduled dispatch."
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
                <FormField label="Delivery channels" htmlFor="nt-chan" required>
                  <SelectField id="nt-chan" {...form.register('channelMode')}>
                    <option value="BOTH">Push (FCM) + Email</option>
                    <option value="FCM">Push Notification (FCM) only</option>
                    <option value="EMAIL">Email only</option>
                  </SelectField>
                </FormField>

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

                <div className="space-y-2 rounded-xl border border-[var(--line)] bg-[#FAF7FC] p-3.5">
                  <FormField label="Rich media image (optional)" htmlFor="nt-img-mode">
                    <SelectField id="nt-img-mode" {...form.register('imageMode')}>
                      <option value="NONE">Without image (text only)</option>
                      <option value="UPLOAD">Upload image (JPEG / PNG)</option>
                      <option value="URL">External image URL (https://)</option>
                    </SelectField>
                  </FormField>

                  {watchedImageMode === 'UPLOAD' && (
                    <div className="space-y-2">
                      <label className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-dashed border-[#9A74B8] bg-white px-3 py-2 text-xs font-semibold text-[#5B2472] hover:bg-[#F7F1FB]">
                        <Upload className="h-3.5 w-3.5" />
                        {uploadingImage
                          ? 'Uploading & scanning…'
                          : uploadedImage
                            ? `Replace: ${uploadedImage.fileName}`
                            : 'Choose JPEG or PNG image'}
                        <input
                          type="file"
                          accept="image/jpeg,image/png"
                          className="hidden"
                          disabled={uploadingImage}
                          onChange={(e) => void handleImageFileSelect(e)}
                        />
                      </label>
                      {uploadedImage && (
                        <div className="overflow-hidden rounded-lg border border-[var(--line)] bg-white p-1.5">
                          <img
                            src={uploadedImage.previewUrl}
                            alt="Uploaded notification banner"
                            className="h-28 w-full rounded object-cover"
                          />
                        </div>
                      )}
                    </div>
                  )}

                  {watchedImageMode === 'URL' && (
                    <div className="space-y-2">
                      <TextInput
                        id="nt-img-url"
                        placeholder="https://cdn.example.com/miss-karnataka-banner.jpg"
                        {...form.register('imageUrl')}
                      />
                      {watchedImageUrl && /^https?:\/\//i.test(watchedImageUrl) && (
                        <div className="overflow-hidden rounded-lg border border-[var(--line)] bg-white p-1.5">
                          <img
                            src={watchedImageUrl}
                            alt="Campaign image preview"
                            className="h-28 w-full rounded object-cover"
                          />
                        </div>
                      )}
                    </div>
                  )}
                </div>

                <div className="space-y-2 rounded-xl border border-[var(--line)] bg-[#FAF7FC] p-3.5">
                  <FormField label="Delivery schedule" htmlFor="nt-sched-mode">
                    <SelectField id="nt-sched-mode" {...form.register('scheduleMode')}>
                      <option value="IMMEDIATE">Send immediately after approval</option>
                      <option value="SCHEDULED">Schedule for a future date &amp; time</option>
                    </SelectField>
                  </FormField>

                  {watchedScheduleMode === 'SCHEDULED' && (
                    <FormField label="Scheduled date & time" htmlFor="nt-sched-at" required>
                      <TextInput
                        id="nt-sched-at"
                        type="datetime-local"
                        {...form.register('scheduledLocal')}
                      />
                    </FormField>
                  )}
                </div>

                <FormActions>
                  <PrimaryButton
                    type="submit"
                    disabled={createMutation.isPending || uploadingImage}
                  >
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
                {campaigns.some((c) => c.state === 'SENDING' || c.state === 'SCHEDULED') && (
                  <span className="text-[11px] text-[#7D5E29]">
                    Active / scheduled queue items auto-refreshing…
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
              subtitle="Persisted across reloads with drafter/approver separation, schedules, images, and delivery counts."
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
                              {' · '}
                              Channels:{' '}
                              <span className="font-semibold">
                                {(c.channels && c.channels.length > 0 ? c.channels : ['FCM']).join(
                                  ' + ',
                                )}
                              </span>
                              {c.imageUrl && (
                                <span className="ml-2 inline-flex items-center gap-1 font-semibold text-[#5B2472]">
                                  <ImageIcon className="h-3 w-3" /> With Image
                                </span>
                              )}
                            </p>
                          </div>
                          <StatusBadge status={c.state} />
                        </div>

                        {c.imageUrl && (
                          <div className="overflow-hidden rounded-lg border border-[var(--line)] bg-white">
                            <img
                              src={c.imageUrl}
                              alt={c.title}
                              className="h-32 w-full object-cover"
                            />
                          </div>
                        )}

                        <p className="m-0 text-xs text-[#4C3E54]">{c.body}</p>

                        <div className="flex flex-wrap items-center gap-4 text-[11px] text-[var(--muted)]">
                          <span className="inline-flex items-center gap-1 font-semibold text-[var(--ink)]">
                            <Users className="h-3.5 w-3.5 text-[#7955A5]" />
                            Resolved audience: {c.resolvedCount ?? 'Not previewed'}
                          </span>
                          {c.scheduledFor && (
                            <span className="inline-flex items-center gap-1 font-semibold text-[#5B2472]">
                              <CalendarClock className="h-3.5 w-3.5" />
                              Scheduled: {formatIstDateTime(c.scheduledFor)}
                            </span>
                          )}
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

                          {(c.state === 'APPROVED' || c.state === 'SCHEDULED') && (
                            <PermissionGate capability="NOTIFICATION_SEND">
                              <PrimaryButton
                                type="button"
                                onClick={() => setSendCampaignId(c.id)}
                                className="px-3 py-1.5 text-[11px]"
                              >
                                <Send className="h-3.5 w-3.5" />
                                {c.state === 'SCHEDULED' ? 'Send Now' : 'Send Campaign'}
                              </PrimaryButton>
                              <SecondaryButton
                                type="button"
                                onClick={() => {
                                  setScheduleDialogLocal(toDefaultLocalDateTime());
                                  setScheduleTarget({ id: c.id, title: c.title });
                                }}
                                className="px-3 py-1.5 text-[11px]"
                              >
                                <CalendarClock className="h-3.5 w-3.5 text-[#5B2472]" />
                                {c.state === 'SCHEDULED' ? 'Reschedule' : 'Schedule'}
                              </SecondaryButton>
                            </PermissionGate>
                          )}

                          {(c.state === 'DRAFT' ||
                            c.state === 'APPROVED' ||
                            c.state === 'SCHEDULED') && (
                            <PermissionGate capability="NOTIFICATION_SEND">
                              <SecondaryButton
                                type="button"
                                onClick={() => cancelMutation.mutate(c.id)}
                                disabled={cancelMutation.isPending}
                                className="px-3 py-1.5 text-[11px]"
                              >
                                <Ban className="h-3.5 w-3.5 text-[#B45353]" />
                                Cancel
                              </SecondaryButton>
                            </PermissionGate>
                          )}

                          <SecondaryButton
                            type="button"
                            onClick={() => refreshMutation.mutate(c.id)}
                            className="px-3 py-1.5 text-[11px]"
                          >
                            <RefreshCw className="h-3.5 w-3.5" />
                            Refresh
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
        title="Confirm Notification Dispatch"
        description="Enqueues the approved campaign into the worker outbox for immediate delivery."
        confirmLabel="Dispatch Now"
        loading={sendingCampaign}
        onClose={() => setSendCampaignId(null)}
        onConfirm={async () => {
          if (!sendCampaignId || !selectedEditionId) return;
          setSendingCampaign(true);
          try {
            await notificationsService.sendCampaign(selectedEditionId, sendCampaignId);
            await invalidateAll();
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

      {scheduleTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4 backdrop-blur-xs">
          <div className="w-full max-w-md space-y-4 rounded-2xl border border-[var(--line)] bg-white p-5 shadow-xl">
            <div>
              <p className="text-[11px] font-bold tracking-wider text-[#7955A5] uppercase">
                Delayed BullMQ Schedule
              </p>
              <h3 className="font-editorial mt-1 text-xl font-semibold text-[var(--ink)]">
                Schedule &ldquo;{scheduleTarget.title}&rdquo;
              </h3>
            </div>
            <FormField label="Target dispatch date & time" htmlFor="dlg-sched" required>
              <TextInput
                id="dlg-sched"
                type="datetime-local"
                value={scheduleDialogLocal}
                onChange={(e) => setScheduleDialogLocal(e.target.value)}
              />
            </FormField>
            <div className="flex justify-end gap-2 pt-2">
              <SecondaryButton type="button" onClick={() => setScheduleTarget(null)}>
                Close
              </SecondaryButton>
              <PrimaryButton
                type="button"
                disabled={scheduleMutation.isPending}
                onClick={() => {
                  const dt = new Date(scheduleDialogLocal);
                  if (Number.isNaN(dt.getTime()) || dt.getTime() <= Date.now() + 5_000) {
                    notify({
                      title: 'Invalid schedule time',
                      description: 'Choose a date and time in the future.',
                      tone: 'error',
                    });
                    return;
                  }
                  scheduleMutation.mutate({
                    campaignId: scheduleTarget.id,
                    scheduledFor: dt.toISOString(),
                  });
                }}
              >
                <CalendarClock className="h-4 w-4" />
                {scheduleMutation.isPending ? 'Scheduling…' : 'Confirm Schedule'}
              </PrimaryButton>
            </div>
          </div>
        </div>
      )}
    </OrganizerAppShell>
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
    <PanelCard title={title} subtitle={subtitle}>
      <div className="grid grid-cols-3 gap-2.5 sm:grid-cols-6">
        {stats.map((s) => (
          <div
            key={s.label}
            className="rounded-xl border border-[var(--line)] bg-[#FAF7FC] px-3 py-2 text-center"
          >
            <div className="text-lg font-bold text-[var(--ink)]">{s.val}</div>
            <div className="text-[10px] font-semibold tracking-wide text-[var(--muted)] uppercase">
              {s.label}
            </div>
          </div>
        ))}
      </div>
    </PanelCard>
  );
}

function QueuesAndSchedulePanel({
  queuesQuery,
  onRefresh,
  onSendNow,
  onCancel,
  onRetryJob,
  isRetrying,
}: {
  queuesQuery: ReturnType<typeof useQuery<Awaited<ReturnType<typeof notificationsService.getQueues>>>>;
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
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="inline-flex items-center gap-2 text-xs text-[var(--muted)]">
          <Activity className="h-4 w-4 text-[#5B2472]" />
          BullMQ / Redis status:{' '}
          <span className="font-semibold text-[var(--ink)]">
            {data.redisAvailable ? 'Connected' : 'Unavailable (using DB outbox fallback)'}
          </span>
        </div>
        <SecondaryButton type="button" onClick={onRefresh} className="px-3 py-1.5 text-xs">
          <RefreshCw className="h-3.5 w-3.5" />
          Refresh Queues
        </SecondaryButton>
      </div>

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
        <QueueCountsCard
          title="Push Notification Queue (notifications)"
          subtitle="Handles bulk FCM campaigns, scheduled delayed jobs, and per-user pushes."
          snapshot={data.notifications}
          outboxPending={data.outboxPending.notifications}
        />
        <QueueCountsCard
          title="Transactional & Campaign Email Queue (email-delivery)"
          subtitle="Handles welcome greetings, registration, receipts, KYC/review, and campaign emails."
          snapshot={data.emailDelivery}
          outboxPending={data.outboxPending.emailDelivery}
        />
      </div>

      <PanelCard
        title="Scheduled & In-Flight Campaigns"
        subtitle="Campaigns waiting in the delayed queue or actively delivering."
      >
        {data.scheduledCampaigns.length === 0 ? (
          <EmptyState
            title="No scheduled or active campaigns"
            description="Schedule an approved campaign from the Campaigns tab to see it queued here."
          />
        ) : (
          <div className="space-y-3">
            {data.scheduledCampaigns.map((c) => (
              <div
                key={c.id}
                className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3.5"
              >
                <div className="space-y-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="font-semibold text-[var(--ink)]">{c.title}</span>
                    <StatusBadge status={c.state} />
                  </div>
                  <div className="text-[11px] text-[var(--muted)]">
                    Channels: {(c.channels ?? ['FCM']).join(' + ')}
                    {c.scheduledFor
                      ? ` · Dispatch at ${formatIstDateTime(c.scheduledFor)}`
                      : ' · Dispatching now'}
                    {c.imageUrl ? ' · With Image' : ''}
                  </div>
                </div>
                {c.state === 'SCHEDULED' && (
                  <div className="flex gap-2">
                    <PrimaryButton
                      type="button"
                      onClick={() => onSendNow(c.id)}
                      className="px-3 py-1.5 text-[11px]"
                    >
                      <Send className="h-3.5 w-3.5" />
                      Send Now
                    </PrimaryButton>
                    <SecondaryButton
                      type="button"
                      onClick={() => onCancel(c.id)}
                      className="px-3 py-1.5 text-[11px]"
                    >
                      <Ban className="h-3.5 w-3.5 text-[#B45353]" />
                      Cancel
                    </SecondaryButton>
                  </div>
                )}
              </div>
            ))}
          </div>
        )}
      </PanelCard>

      <PanelCard
        title="Delayed Queue Jobs (BullMQ)"
        subtitle="Future-dated notification jobs currently parked in Redis delayed sets."
      >
        {data.notifications.delayedJobs.length === 0 ? (
          <p className="m-0 text-xs text-[var(--muted)]">No delayed jobs in queue.</p>
        ) : (
          <div className="space-y-2">
            {data.notifications.delayedJobs.map((job) => (
              <div
                key={job.id}
                className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-[var(--line)] bg-[#FCFAFC] px-3 py-2 text-xs"
              >
                <div>
                  <span className="font-mono font-semibold text-[var(--ink)]">{job.name}</span>
                  {job.campaignId && (
                    <span className="ml-2 text-[var(--muted)]">
                      Campaign: {job.campaignId.slice(0, 8)}…
                    </span>
                  )}
                </div>
                <span className="text-[11px] font-semibold text-[#5B2472]">
                  {job.processAt ? `Runs at ${formatIstDateTime(job.processAt)}` : 'Delayed'}
                </span>
              </div>
            ))}
          </div>
        )}
      </PanelCard>

      <PanelCard
        title="Failed Queue Jobs"
        subtitle="Jobs that exhausted automatic retries and can be manually re-queued."
      >
        {failedRows.length === 0 ? (
          <p className="m-0 text-xs text-[var(--muted)]">No failed notification or email jobs.</p>
        ) : (
          <div className="space-y-2">
            {failedRows.map(({ queue, job }) => (
              <div
                key={`${queue}:${job.id}`}
                className="flex flex-wrap items-center justify-between gap-3 rounded-lg border border-[#F2D0D0] bg-[#FFF8F8] px-3 py-2.5 text-xs"
              >
                <div className="space-y-0.5">
                  <div className="font-semibold text-[var(--ink)]">
                    [{queue}] {job.name}{' '}
                    <span className="font-mono text-[10px] text-[var(--muted)]">#{job.id}</span>
                  </div>
                  <div className="text-[11px] text-[#9E3B3B]">
                    {job.failedReason || 'Unknown worker error'} (Attempts: {job.attemptsMade})
                  </div>
                </div>
                <SecondaryButton
                  type="button"
                  disabled={isRetrying}
                  onClick={() => onRetryJob(queue, job.id)}
                  className="px-3 py-1 text-[11px]"
                >
                  <RotateCcw className="h-3.5 w-3.5" />
                  Retry
                </SecondaryButton>
              </div>
            ))}
          </div>
        )}
      </PanelCard>
    </div>
  );
}
