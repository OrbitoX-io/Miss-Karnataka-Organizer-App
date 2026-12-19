'use client';

import React, { useEffect, useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  Bell,
  CalendarClock,
  Check,
  CheckCircle2,
  Clock,
  Eye,
  Image as ImageIcon,
  Layers,
  Mail,
  Plus,
  RefreshCw,
  RotateCcw,
  Search,
  Send,
  Sparkles,
  Trash2,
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
import type { NotificationCampaignQueryParams } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { ConfirmDialog, ModalDialog } from '../../components/dialogs/ConfirmDialog';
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
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import {
  DirectoryPagination,
  GlassPanel,
  StudioDropdown,
  StudioPageHeader,
  StudioStatCard,
} from '../../components/studio/StudioPrimitives';
import { humanizeEnum } from '../contestants/contestant-labels';
import { NotificationStudioPreview, type PreviewChannelTab } from './NotificationStudioPreview';
import { QueuesAndSchedulePanel } from './NotificationDeliveryHealthCard';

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

const SEGMENT_OPTIONS = [
  { value: 'ALL_APPLICANTS', label: 'All active applicants' },
  { value: 'SUBMITTED_APPLICANTS', label: 'Submitted & paid applicants' },
  { value: 'ACTION_REQUIRED', label: 'Action required (re-upload pending)' },
  { value: 'STAGE_RESULT', label: 'Selection stage result' },
];

const IMAGE_MODE_OPTIONS = [
  { value: 'NONE', label: 'Without image (text only)' },
  { value: 'UPLOAD', label: 'Upload image (JPEG / PNG)' },
  { value: 'URL', label: 'External image URL (https://)' },
];

const SCHEDULE_MODE_OPTIONS = [
  { value: 'IMMEDIATE', label: 'Send immediately after approval' },
  { value: 'SCHEDULED', label: 'Schedule for a future date & time' },
];

const CAMPAIGN_STATES = [
  'DRAFT',
  'PENDING_APPROVAL',
  'APPROVED',
  'SCHEDULED',
  'SENDING',
  'SENT',
  'CANCELLED',
  'FAILED',
] as const;

interface EmailPreset {
  key: 'announcement' | 'reminder' | 'result';
  label: string;
  title: (editionLabel: string) => string;
  body: (editionLabel: string) => string;
  segment?: CampaignForm['segment'];
}

const EMAIL_PRESETS: EmailPreset[] = [
  {
    key: 'announcement',
    label: 'Announcement',
    title: (editionLabel) => `${editionLabel}: Official Schedule & Check-In Update`,
    body: (editionLabel) =>
      `Official update for Miss Karnataka ${editionLabel}. Updated reporting timings and venue guidelines are now live in your applicant portal. Please review them ahead of check-in.`,
  },
  {
    key: 'reminder',
    label: 'Action reminder',
    segment: 'ACTION_REQUIRED',
    title: (editionLabel) => `Action Required: Complete Verification for ${editionLabel}`,
    body: () =>
      'One or more portfolio photos or KYC documents require a quick re-upload before final panel screening. Sign in to the applicant portal to submit an updated file.',
  },
  {
    key: 'result',
    label: 'Stage advance',
    segment: 'STAGE_RESULT',
    title: (editionLabel) => `${editionLabel} Selection Update: Next Stage Instructions`,
    body: (editionLabel) =>
      `Thank you for participating in Miss Karnataka ${editionLabel}. Please log in to view your latest selection round status and confirm your attendance window.`,
  },
];

function labelSegment(segment: string): string {
  return SEGMENT_OPTIONS.find((opt) => opt.value === segment)?.label ?? humanizeEnum(segment);
}

function toDefaultLocalDateTime(): string {
  const d = new Date(Date.now() + 30 * 60 * 1000);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function NotificationsWorkspace() {
  const { user, session } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [activeTab, setActiveTab] = useState<'campaigns' | 'create' | 'queues'>('campaigns');
  const [editorTab, setEditorTab] = useState<PreviewChannelTab>('push');
  const [previewTab, setPreviewTab] = useState<PreviewChannelTab>('push');
  const [stateFilter, setStateFilter] = useState<
    NonNullable<NotificationCampaignQueryParams['state']> | ''
  >('');
  const [historySearch, setHistorySearch] = useState('');
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const currentCursor = cursorStack[cursorStack.length - 1];
  const [lookupId, setLookupId] = useState('');
  const [showCampaignLookup, setShowCampaignLookup] = useState(false);
  const [sendCampaignId, setSendCampaignId] = useState<string | null>(null);
  const [sendingCampaign, setSendingCampaign] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<{ id: string; title: string } | null>(null);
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
    setHistorySearch('');
    setSendCampaignId(null);
    setDeleteTarget(null);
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
    enabled: Boolean(selectedEditionId),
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

  const watchedTitle = form.watch('title');
  const watchedBody = form.watch('body');
  const watchedChannelMode = form.watch('channelMode');
  const watchedSegment = form.watch('segment');
  const watchedStageId = form.watch('stageId');
  const watchedStageResult = form.watch('stageResult');
  const watchedImageMode = form.watch('imageMode');
  const watchedImageUrl = form.watch('imageUrl');
  const watchedScheduleMode = form.watch('scheduleMode');
  const watchedScheduledLocal = form.watch('scheduledLocal');

  const isPushSelected = watchedChannelMode === 'FCM' || watchedChannelMode === 'BOTH';
  const isEmailSelected = watchedChannelMode === 'EMAIL' || watchedChannelMode === 'BOTH';

  const toggleDeliveryChannel = (channel: 'FCM' | 'EMAIL') => {
    const nextPush = channel === 'FCM' ? !isPushSelected : isPushSelected;
    const nextEmail = channel === 'EMAIL' ? !isEmailSelected : isEmailSelected;
    if (!nextPush && !nextEmail) return;
    form.setValue('channelMode', nextPush && nextEmail ? 'BOTH' : nextPush ? 'FCM' : 'EMAIL', {
      shouldDirty: true,
    });
    if (channel === 'EMAIL' && nextEmail) {
      setEditorTab('email');
      setPreviewTab('email');
    } else if (!nextPush && nextEmail) {
      setEditorTab('email');
      setPreviewTab('email');
    } else if (nextPush && !nextEmail) {
      setEditorTab('push');
      setPreviewTab('push');
    }
  };

  const resetDraftComposer = () => {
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
    setEditorTab('push');
    setPreviewTab('push');
  };

  const applyEmailPreset = (preset: EmailPreset) => {
    const editionLabel = selectedEdition?.editionLabel ?? 'Miss Karnataka 2026';
    form.setValue('title', preset.title(editionLabel), { shouldDirty: true, shouldValidate: true });
    form.setValue('body', preset.body(editionLabel), { shouldDirty: true, shouldValidate: true });
    if (preset.segment) {
      form.setValue('segment', preset.segment, { shouldDirty: true });
    }
  };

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
      resetDraftComposer();
      setActiveTab('campaigns');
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

  const deleteMutation = useMutation({
    mutationFn: (campaignId: string) =>
      notificationsService.deleteCampaign(selectedEditionId!, campaignId),
    onSuccess: async () => {
      setDeleteTarget(null);
      await invalidateAll();
      notify({ title: 'Campaign deleted', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Delete failed', description: getErrorMessage(err), tone: 'error' }),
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

  const campaigns = useMemo(() => campaignsQuery.data?.items ?? [], [campaignsQuery.data?.items]);

  const filteredCampaigns = useMemo(() => {
    const q = historySearch.trim().toLowerCase();
    if (!q) return campaigns;
    return campaigns.filter(
      (c) =>
        c.title.toLowerCase().includes(q) ||
        c.body.toLowerCase().includes(q) ||
        c.id.toLowerCase().includes(q),
    );
  }, [campaigns, historySearch]);

  const metrics = useMemo(() => {
    const awaitingApproval = campaigns.filter(
      (c) => c.state === 'DRAFT' || c.state === 'PENDING_APPROVAL',
    ).length;
    const scheduled = campaigns.filter((c) => c.state === 'SCHEDULED').length;
    const sent = campaigns.filter((c) => c.state === 'SENT').length;
    return {
      total: campaigns.length,
      awaitingApproval,
      scheduled,
      sent,
    };
  }, [campaigns]);

  const previewBannerUrl =
    watchedImageMode === 'UPLOAD'
      ? uploadedImage?.previewUrl
      : watchedImageMode === 'URL' && watchedImageUrl && /^https?:\/\//i.test(watchedImageUrl)
        ? watchedImageUrl
        : undefined;

  const audienceSummary = useMemo(() => {
    if (watchedSegment !== 'STAGE_RESULT') return labelSegment(watchedSegment);
    const stageName = (stagesQuery.data ?? []).find((s) => s.id === watchedStageId)?.name;
    const resultLabel = watchedStageResult === 'ADVANCED' ? 'Advanced' : 'Invited';
    return stageName ? `${stageName} · ${resultLabel}` : `Stage result · ${resultLabel}`;
  }, [stagesQuery.data, watchedSegment, watchedStageId, watchedStageResult]);

  const channelSummary =
    watchedChannelMode === 'BOTH'
      ? 'Push (FCM) + Email'
      : watchedChannelMode === 'EMAIL'
        ? 'Email only'
        : 'Push (FCM) only';

  const scheduleSummary = useMemo(() => {
    if (watchedScheduleMode !== 'SCHEDULED') return 'Manual send after approval';
    if (!watchedScheduledLocal) return 'Scheduled dispatch';
    const dt = new Date(watchedScheduledLocal);
    return Number.isNaN(dt.getTime()) ? 'Scheduled dispatch' : formatIstDateTime(dt.toISOString());
  }, [watchedScheduleMode, watchedScheduledLocal]);

  return (
    <OrganizerAppShell section="Notifications">
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={
            selectedEdition
              ? `${selectedEdition.editionLabel} · HYBRID STUDIO`
              : 'NOTIFICATIONS · HYBRID STUDIO'
          }
          title="Notification Campaigns"
          description="Compose dual-channel Push (FCM) and Email updates in one studio, inspect live previews, route through dual approval, and track BullMQ dispatch health."
          actions={
            selectedEditionId ? (
              <div className="flex flex-wrap items-center gap-2">
                <div
                  role="tablist"
                  aria-label="Notifications view"
                  className="inline-flex rounded-full border border-white/95 bg-white/80 p-1 shadow-[0_5px_16px_rgba(69,48,105,0.05)]"
                >
                  <button
                    type="button"
                    role="tab"
                    aria-selected={activeTab === 'campaigns'}
                    onClick={() => setActiveTab('campaigns')}
                    className={`inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 text-[11px] font-bold transition-all ${
                      activeTab === 'campaigns'
                        ? 'bg-[#30253e] text-white shadow-[0_5px_12px_rgba(48,37,62,0.16)]'
                        : 'text-[#7b7089] hover:text-[#241d30]'
                    }`}
                  >
                    <Bell className="h-3.5 w-3.5" aria-hidden="true" />
                    <span>Campaigns</span>
                  </button>
                  <button
                    type="button"
                    role="tab"
                    aria-selected={activeTab === 'create'}
                    onClick={() => setActiveTab('create')}
                    className={`inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 text-[11px] font-bold transition-all ${
                      activeTab === 'create'
                        ? 'bg-[#30253e] text-white shadow-[0_5px_12px_rgba(48,37,62,0.16)]'
                        : 'text-[#7b7089] hover:text-[#241d30]'
                    }`}
                  >
                    <Plus className="h-3.5 w-3.5" aria-hidden="true" />
                    <span>Create Campaign</span>
                  </button>
                  <button
                    type="button"
                    role="tab"
                    aria-selected={activeTab === 'queues'}
                    onClick={() => setActiveTab('queues')}
                    className={`inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 text-[11px] font-bold transition-all ${
                      activeTab === 'queues'
                        ? 'bg-[#30253e] text-white shadow-[0_5px_12px_rgba(48,37,62,0.16)]'
                        : 'text-[#7b7089] hover:text-[#241d30]'
                    }`}
                  >
                    <Layers className="h-3.5 w-3.5" aria-hidden="true" />
                    <span>Queues &amp; Schedule</span>
                  </button>
                </div>

                {activeTab === 'campaigns' && (
                  <>
                    <button
                      type="button"
                      onClick={() => void invalidateAll()}
                      className="inline-flex h-9 items-center gap-1.5 rounded-[11px] border border-[#eae3f0] bg-white px-3 text-[11px] font-bold text-[#6e5f80] transition-colors hover:bg-[#faf7fd]"
                    >
                      <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
                      <span>Refresh</span>
                    </button>
                    <button
                      type="button"
                      onClick={() => {
                        resetDraftComposer();
                        setActiveTab('create');
                      }}
                      className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
                    >
                      <Plus className="h-3.5 w-3.5" aria-hidden="true" />
                      <span>New campaign</span>
                    </button>
                  </>
                )}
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
        ) : activeTab === 'create' ? (
          <div className="grid grid-cols-1 gap-4 xl:grid-cols-[minmax(0,1.06fr)_minmax(380px,0.94fr)] xl:items-start">
              {/* Left: Create Campaign */}
              <GlassPanel
                className="overflow-visible"
                title="Create campaign"
                subtitle="Configure audience rules once, choose Push and/or Email delivery, and inspect the live preview."
                action={
                  <span className="rounded-full bg-[#f4efff] px-2.5 py-0.5 text-[9.5px] font-extrabold tracking-[0.06em] text-[#6f49b7] uppercase">
                    New draft
                  </span>
                }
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
                    {/* 1. Shared Campaign Settings */}
                    <div className="space-y-3 rounded-[16px] border border-[#eee7f6] bg-[#faf7fd] p-3.5">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <span className="text-[10px] font-extrabold tracking-[0.11em] text-[#6f49b7] uppercase">
                          1 · Shared campaign settings
                        </span>
                        <span className="text-[10px] font-semibold text-[#877a96]">
                          Applied across selected channels
                        </span>
                      </div>

                      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                        <div className="space-y-1.5">
                          <label
                            htmlFor="nt-seg"
                            className="block text-[10px] font-extrabold tracking-[0.09em] text-[#7b6e8d] uppercase"
                          >
                            Target audience <span className="text-[#c45d70]">*</span>
                          </label>
                          <StudioDropdown
                            id="nt-seg"
                            ariaLabel="Target audience segment"
                            value={watchedSegment}
                            onChange={(val) =>
                              form.setValue('segment', val as CampaignForm['segment'], {
                                shouldDirty: true,
                              })
                            }
                            options={SEGMENT_OPTIONS}
                          />
                        </div>

                        <div className="space-y-1.5">
                          <label
                            htmlFor="nt-sched-mode"
                            className="block text-[10px] font-extrabold tracking-[0.09em] text-[#7b6e8d] uppercase"
                          >
                            Delivery schedule
                          </label>
                          <StudioDropdown
                            id="nt-sched-mode"
                            ariaLabel="Delivery schedule"
                            value={watchedScheduleMode}
                            onChange={(val) =>
                              form.setValue('scheduleMode', val as CampaignForm['scheduleMode'], {
                                shouldDirty: true,
                              })
                            }
                            options={SCHEDULE_MODE_OPTIONS}
                            menuAlign="right"
                          />
                        </div>
                      </div>

                      {watchedSegment === 'STAGE_RESULT' && (
                        <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                          <div className="space-y-1.5">
                            <label
                              htmlFor="nt-stage"
                              className="block text-[10px] font-extrabold tracking-[0.09em] text-[#7b6e8d] uppercase"
                            >
                              Selection stage
                            </label>
                            <StudioDropdown
                              id="nt-stage"
                              ariaLabel="Selection stage"
                              value={watchedStageId ?? ''}
                              onChange={(val) =>
                                form.setValue('stageId', val, { shouldDirty: true })
                              }
                              options={[
                                { value: '', label: 'Any stage' },
                                ...(stagesQuery.data ?? []).map((s) => ({
                                  value: s.id,
                                  label: s.name,
                                })),
                              ]}
                            />
                          </div>
                          <div className="space-y-1.5">
                            <label
                              htmlFor="nt-st-res"
                              className="block text-[10px] font-extrabold tracking-[0.09em] text-[#7b6e8d] uppercase"
                            >
                              Stage result
                            </label>
                            <StudioDropdown
                              id="nt-st-res"
                              ariaLabel="Stage result"
                              value={watchedStageResult ?? 'INVITED'}
                              onChange={(val) =>
                                form.setValue('stageResult', val as 'INVITED' | 'ADVANCED', {
                                  shouldDirty: true,
                                })
                              }
                              options={[
                                { value: 'INVITED', label: 'Invited' },
                                { value: 'ADVANCED', label: 'Advanced' },
                              ]}
                              menuAlign="right"
                            />
                          </div>
                        </div>
                      )}

                      {watchedScheduleMode === 'SCHEDULED' && (
                        <FormField label="Scheduled date & time" htmlFor="nt-sched-at" required>
                          <TextInput
                            id="nt-sched-at"
                            type="datetime-local"
                            className="h-9 rounded-[10px] border-[#eae4f0] bg-white text-xs"
                            {...form.register('scheduledLocal')}
                          />
                        </FormField>
                      )}

                      <div className="flex flex-wrap items-center justify-between gap-2 rounded-[11px] border border-[#eae1f5] bg-white px-3 py-2 text-[11px] text-[#5e526e]">
                        <span className="inline-flex items-center gap-1.5 font-semibold">
                          <Users className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                          Target: <strong className="text-[#241d30]">{audienceSummary}</strong>
                        </span>
                        <span className="text-[10px] font-semibold text-[#877a96]">
                          Use Preview Audience after saving to resolve exact recipient count
                        </span>
                      </div>
                    </div>

                    {/* 2. Delivery Channels */}
                    <div className="space-y-2">
                      <span className="block text-[10px] font-extrabold tracking-[0.11em] text-[#7b6e8d] uppercase">
                        2 · Delivery channels
                      </span>
                      <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                        <button
                          type="button"
                          aria-label="Push (FCM)"
                          aria-pressed={isPushSelected}
                          onClick={() => toggleDeliveryChannel('FCM')}
                          className={`flex items-center justify-between gap-3 rounded-[14px] border px-3.5 py-2.5 text-left transition-all ${
                            isPushSelected
                              ? 'border-[#8d63d7] bg-[#f4efff] shadow-[0_6px_14px_rgba(111,73,183,0.1)]'
                              : 'border-[#eee7f6] bg-white hover:bg-[#faf7fd]'
                          }`}
                        >
                          <div className="flex min-w-0 items-center gap-2.5">
                            <span
                              className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-[10px] ${
                                isPushSelected
                                  ? 'bg-[#211a2b] text-white'
                                  : 'bg-[#f4effa] text-[#6e5f80]'
                              }`}
                            >
                              <Bell className="h-4 w-4" aria-hidden="true" />
                            </span>
                            <div className="min-w-0">
                              <div className="text-[12px] font-bold text-[#241d30]">Push (FCM)</div>
                              <div className="truncate text-[10px] text-[#7b6e8d]">
                                Mobile &amp; portal tray alert
                              </div>
                            </div>
                          </div>
                          <span
                            aria-hidden="true"
                            className={`flex h-5 w-5 shrink-0 items-center justify-center rounded-full border ${
                              isPushSelected
                                ? 'border-[#6f49b7] bg-[#6f49b7] text-white'
                                : 'border-[#d6cbe4] bg-white'
                            }`}
                          >
                            {isPushSelected && <Check className="h-3 w-3" />}
                          </span>
                        </button>

                        <button
                          type="button"
                          aria-label="Email"
                          aria-pressed={isEmailSelected}
                          onClick={() => toggleDeliveryChannel('EMAIL')}
                          className={`flex items-center justify-between gap-3 rounded-[14px] border px-3.5 py-2.5 text-left transition-all ${
                            isEmailSelected
                              ? 'border-[#8d63d7] bg-[#f4efff] shadow-[0_6px_14px_rgba(111,73,183,0.1)]'
                              : 'border-[#eee7f6] bg-white hover:bg-[#faf7fd]'
                          }`}
                        >
                          <div className="flex min-w-0 items-center gap-2.5">
                            <span
                              className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-[10px] ${
                                isEmailSelected
                                  ? 'bg-[#211a2b] text-white'
                                  : 'bg-[#f4effa] text-[#6e5f80]'
                              }`}
                            >
                              <Mail className="h-4 w-4" aria-hidden="true" />
                            </span>
                            <div className="min-w-0">
                              <div className="text-[12px] font-bold text-[#241d30]">Email</div>
                              <div className="truncate text-[10px] text-[#7b6e8d]">
                                Branded applicant mailer
                              </div>
                            </div>
                          </div>
                          <span
                            aria-hidden="true"
                            className={`flex h-5 w-5 shrink-0 items-center justify-center rounded-full border ${
                              isEmailSelected
                                ? 'border-[#6f49b7] bg-[#6f49b7] text-white'
                                : 'border-[#d6cbe4] bg-white'
                            }`}
                          >
                            {isEmailSelected && <Check className="h-3 w-3" />}
                          </span>
                        </button>
                      </div>
                    </div>

                    {/* 3. Channel Editor Tabs */}
                    <div className="space-y-3 rounded-[16px] border border-[#eee7f6] bg-white p-3.5">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <span className="text-[10px] font-extrabold tracking-[0.11em] text-[#7b6e8d] uppercase">
                          3 · Message content
                        </span>
                        <div className="inline-flex rounded-[10px] border border-[#eee7f6] bg-[#faf7fd] p-0.5">
                          <button
                            type="button"
                            disabled={!isPushSelected}
                            onClick={() => {
                              setEditorTab('push');
                              setPreviewTab('push');
                            }}
                            className={`inline-flex items-center gap-1 rounded-[8px] px-2.5 py-1 text-[10.5px] font-bold transition-colors disabled:opacity-40 ${
                              editorTab === 'push'
                                ? 'bg-[#30253e] text-white'
                                : 'text-[#6e5f80] hover:text-[#241d30]'
                            }`}
                          >
                            <Bell className="h-3 w-3" aria-hidden="true" />
                            <span>Push content</span>
                          </button>
                          <button
                            type="button"
                            disabled={!isEmailSelected}
                            onClick={() => {
                              setEditorTab('email');
                              setPreviewTab('email');
                            }}
                            className={`inline-flex items-center gap-1 rounded-[8px] px-2.5 py-1 text-[10.5px] font-bold transition-colors disabled:opacity-40 ${
                              editorTab === 'email'
                                ? 'bg-[#30253e] text-white'
                                : 'text-[#6e5f80] hover:text-[#241d30]'
                            }`}
                          >
                            <Mail className="h-3 w-3" aria-hidden="true" />
                            <span>Email template</span>
                          </button>
                        </div>
                      </div>

                      {editorTab === 'email' && (
                        <div className="space-y-2 rounded-[12px] border border-[#eee7f6] bg-[#faf7fd] p-2.5">
                          <div className="flex flex-wrap items-center justify-between gap-2">
                            <span className="inline-flex items-center gap-1 text-[10px] font-extrabold tracking-[0.06em] text-[#6f49b7] uppercase">
                              <Sparkles className="h-3 w-3" aria-hidden="true" />
                              Starter email presets
                            </span>
                            <div className="flex flex-wrap gap-1.5">
                              {EMAIL_PRESETS.map((preset) => (
                                <button
                                  key={preset.key}
                                  type="button"
                                  onClick={() => applyEmailPreset(preset)}
                                  className="rounded-full border border-[#dfd3f1] bg-white px-2.5 py-0.5 text-[10px] font-bold text-[#523780] transition-colors hover:bg-[#f4efff]"
                                >
                                  {preset.label}
                                </button>
                              ))}
                            </div>
                          </div>
                          <p className="m-0 text-[10.5px] leading-relaxed text-[#7b6e8d]">
                            Email subject and copy sync with your campaign title and message below.
                            The official Miss Karnataka header, portal link, and footer are applied
                            automatically by the email worker.
                          </p>
                        </div>
                      )}

                      <div>
                        <FormField
                          label="Notification title"
                          htmlFor="nt-title"
                          hint={
                            editorTab === 'email'
                              ? 'Used as Email Subject & Headline'
                              : 'Push headline'
                          }
                          error={form.formState.errors.title?.message}
                          required
                        >
                          <TextInput
                            id="nt-title"
                            maxLength={120}
                            placeholder="e.g. Bengaluru Audition Check-In Times"
                            className="h-9 rounded-[11px] border-[#eae4f0] text-xs"
                            {...form.register('title')}
                          />
                        </FormField>
                        <div className="mt-1 text-right text-[10px] text-[#a198af] tabular-nums">
                          {watchedTitle?.length ?? 0}/120 characters
                        </div>
                      </div>

                      <div>
                        <FormField
                          label="Message body"
                          htmlFor="nt-body"
                          error={form.formState.errors.body?.message}
                          required
                        >
                          <TextAreaField
                            id="nt-body"
                            rows={3}
                            maxLength={500}
                            placeholder="Write the message contestants will receive…"
                            className="rounded-[11px] border-[#eae4f0] text-xs"
                            {...form.register('body')}
                          />
                        </FormField>
                        <div className="mt-1 text-right text-[10px] text-[#a198af] tabular-nums">
                          {watchedBody?.length ?? 0}/500 characters
                        </div>
                      </div>

                      {/* Optional Rich Media Image */}
                      <div className="space-y-2.5 rounded-[13px] border border-[#f0eaf7] bg-[#faf7fd] p-3">
                        <label
                          htmlFor="nt-img-mode"
                          className="block text-[10px] font-extrabold tracking-[0.11em] text-[#7b6e8d] uppercase"
                        >
                          Rich media banner · optional
                        </label>
                        <StudioDropdown
                          id="nt-img-mode"
                          ariaLabel="Rich media image"
                          value={watchedImageMode}
                          onChange={(val) =>
                            form.setValue('imageMode', val as CampaignForm['imageMode'], {
                              shouldDirty: true,
                            })
                          }
                          options={IMAGE_MODE_OPTIONS}
                        />

                        {watchedImageMode === 'UPLOAD' && (
                          <div className="space-y-2">
                            <label className="flex cursor-pointer items-center justify-center gap-2 rounded-[11px] border border-dashed border-[#c9b8df] bg-white px-3 py-2.5 text-[11px] font-bold text-[#6f49b7] transition-colors hover:bg-[#fbf8ff]">
                              <Upload className="h-3.5 w-3.5" aria-hidden="true" />
                              <span>
                                {uploadingImage
                                  ? 'Uploading & scanning…'
                                  : uploadedImage
                                    ? `Replace: ${uploadedImage.fileName}`
                                    : 'Choose JPEG or PNG banner'}
                              </span>
                              <input
                                type="file"
                                accept="image/jpeg,image/png"
                                className="hidden"
                                disabled={uploadingImage}
                                onChange={(e) => void handleImageFileSelect(e)}
                              />
                            </label>
                            {uploadedImage && (
                              <div className="overflow-hidden rounded-[10px] border border-[var(--lav-line)] bg-white p-1">
                                <img
                                  src={uploadedImage.previewUrl}
                                  alt="Uploaded notification banner"
                                  className="h-24 w-full rounded-[8px] object-cover"
                                />
                              </div>
                            )}
                          </div>
                        )}

                        {watchedImageMode === 'URL' && (
                          <TextInput
                            id="nt-img-url"
                            placeholder="https://cdn.example.com/miss-karnataka-banner.jpg"
                            className="h-9 rounded-[10px] border-[#eae4f0] bg-white text-xs"
                            {...form.register('imageUrl')}
                          />
                        )}
                      </div>
                    </div>

                    {/* Review Summary & Submit */}
                    <div className="space-y-3 rounded-[14px] border border-[#eee7f6] bg-[#faf7fd] p-3">
                      <div className="flex flex-wrap items-center justify-between gap-2 text-[11px] text-[#5e526e]">
                        <span>
                          <strong className="text-[#241d30]">Ready to save:</strong>{' '}
                          {channelSummary}
                        </span>
                        <span className="font-semibold text-[#6f49b7]">{scheduleSummary}</span>
                      </div>

                      <div className="flex flex-wrap items-center gap-2">
                        <button
                          type="submit"
                          disabled={createMutation.isPending}
                          className="inline-flex h-10 flex-1 items-center justify-center gap-2 rounded-[12px] bg-[#211a2b] px-4 text-[12px] font-bold text-white shadow-[0_10px_20px_rgba(33,26,43,0.16)] transition-colors hover:bg-[#342845] disabled:cursor-not-allowed disabled:opacity-50"
                        >
                          <Send className="h-3.5 w-3.5" aria-hidden="true" />
                          <span>
                            {createMutation.isPending ? 'Creating Draft…' : 'Create Campaign Draft'}
                          </span>
                        </button>
                        <button
                          type="button"
                          onClick={resetDraftComposer}
                          className="inline-flex h-10 items-center justify-center rounded-[12px] border border-[#eae3f0] bg-white px-3.5 text-[11px] font-bold text-[#6e5f80] transition-colors hover:bg-[#faf7fd]"
                        >
                          Reset
                        </button>
                      </div>
                    </div>
                  </form>
                </PermissionGate>
              </GlassPanel>

              {/* Right: Live Channel Preview */}
              <NotificationStudioPreview
                previewTab={previewTab}
                onPreviewTabChange={setPreviewTab}
                title={watchedTitle}
                body={watchedBody}
                audienceSummary={audienceSummary}
                channelSummary={channelSummary}
                scheduleSummary={scheduleSummary}
                editionName={selectedEdition?.editionLabel ?? 'Miss Karnataka Edition'}
                imageUrl={previewBannerUrl}
                hasPush={isPushSelected}
                hasEmail={isEmailSelected}
              />
            </div>
        ) : (
          <div className="space-y-4">
            {/* 4 Campaign Summary Cards */}
            <section
              aria-label="Campaign metrics"
              className="grid grid-cols-2 gap-2.5 lg:grid-cols-4"
            >
              <StudioStatCard
                label="Loaded campaigns"
                value={
                  campaignsQuery.data?.nextCursor
                    ? `${metrics.total}+`
                    : metrics.total.toLocaleString('en-IN')
                }
                note="Current edition page"
                icon={<Bell className="h-4 w-4" />}
                tone="violet"
                loading={campaignsQuery.isLoading}
              />
              <StudioStatCard
                label="Awaiting approval"
                value={metrics.awaitingApproval.toLocaleString('en-IN')}
                note="Needs distinct approver"
                icon={<Clock className="h-4 w-4" />}
                tone="amber"
                loading={campaignsQuery.isLoading}
              />
              <StudioStatCard
                label="Scheduled"
                value={metrics.scheduled.toLocaleString('en-IN')}
                note="Queued for future dispatch"
                icon={<CalendarClock className="h-4 w-4" />}
                tone="rose"
                loading={campaignsQuery.isLoading}
              />
              <StudioStatCard
                label="Delivered"
                value={metrics.sent.toLocaleString('en-IN')}
                note="Completed dispatches"
                icon={<CheckCircle2 className="h-4 w-4" />}
                tone="green"
                loading={campaignsQuery.isLoading}
              />
            </section>

            {/* Campaign History & Approval Pipeline */}
            <GlassPanel
              className="overflow-visible"
              title="Campaign history & delivery"
              subtitle="1. Save Draft -> 2. Preview Audience -> 3. Separate Approver -> 4. Schedule or Send Now."
                action={
                  <div className="flex flex-wrap items-center gap-2">
                    <button
                      type="button"
                      onClick={() => setShowCampaignLookup((v) => !v)}
                      className={`inline-flex h-8 items-center gap-1.5 rounded-[10px] border px-2.5 text-[10.5px] font-bold transition-colors ${
                        showCampaignLookup
                          ? 'border-[#8d63d7] bg-[#f4efff] text-[#4b3175]'
                          : 'border-[#eae3f0] bg-white text-[#6e5f80] hover:bg-[#faf7fd]'
                      }`}
                    >
                      <Search className="h-3.5 w-3.5" aria-hidden="true" />
                      <span>Campaign ID lookup</span>
                    </button>
                    <StudioDropdown
                      ariaLabel="Filter campaign state"
                      className="w-40"
                      menuAlign="right"
                      value={stateFilter}
                      onChange={(val) => {
                        setCursorStack([]);
                        setStateFilter(
                          val as NonNullable<NotificationCampaignQueryParams['state']> | '',
                        );
                      }}
                      options={[
                        { value: '', label: 'All states' },
                        ...CAMPAIGN_STATES.map((s) => ({ value: s, label: humanizeEnum(s) })),
                      ]}
                    />
                  </div>
                }
              >
                <div className="space-y-3">
                  {/* Search Filter Bar */}
                  <div className="relative">
                    <Search
                      className="pointer-events-none absolute top-1/2 left-3 h-3.5 w-3.5 -translate-y-1/2 text-[#9185a3]"
                      aria-hidden="true"
                    />
                    <TextInput
                      aria-label="Search campaign history"
                      placeholder="Search loaded campaigns by title, copy, or ID…"
                      value={historySearch}
                      onChange={(e) => setHistorySearch(e.target.value)}
                      className="h-9 rounded-[11px] border-[#eae4f0] bg-[#faf7fd] pl-9 text-xs"
                    />
                  </div>

                  {showCampaignLookup && (
                    <div className="flex flex-col gap-2 rounded-[13px] border border-[#eee7f6] bg-[#faf7fd] p-3 sm:flex-row">
                      <TextInput
                        aria-label="Campaign ID lookup"
                        placeholder="Paste full campaign UUID to refresh / inspect…"
                        value={lookupId}
                        onChange={(e) => setLookupId(e.target.value)}
                        className="h-8 rounded-[10px] border-[#eae4f0] bg-white text-xs"
                      />
                      <button
                        type="button"
                        disabled={!lookupId.trim() || refreshMutation.isPending}
                        onClick={() => refreshMutation.mutate(lookupId.trim())}
                        className="inline-flex h-8 shrink-0 items-center justify-center rounded-[10px] bg-[#211a2b] px-3 text-[11px] font-bold text-white transition-colors hover:bg-[#342845] disabled:opacity-45"
                      >
                        {refreshMutation.isPending ? 'Checking…' : 'Find campaign'}
                      </button>
                    </div>
                  )}

                  {campaignsQuery.isLoading ? (
                    <LoadingSkeleton className="h-44" />
                  ) : campaignsQuery.error ? (
                    <ErrorState
                      error={campaignsQuery.error}
                      onRetry={() => void campaignsQuery.refetch()}
                    />
                  ) : filteredCampaigns.length === 0 ? (
                    <EmptyState
                      title="No notification campaigns found"
                      description={
                        historySearch.trim()
                          ? 'No loaded campaigns match your search query.'
                          : 'Click "New campaign" or switch to the Create Campaign tab to draft a notification.'
                      }
                    />
                  ) : (
                    <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">
                      {filteredCampaigns.map((c) => {
                        const isSelfDrafter = Boolean(user?.id && c.draftedByUserId === user.id);
                        const isSuperAdmin = Boolean(
                          session?.assignedRoles.some(
                            (assignment) => assignment.roleCode === 'SUPER_ADMIN',
                          ),
                        );
                        const isDraftAwaitingDistinctApprover =
                          (c.state === 'DRAFT' || c.state === 'PENDING_APPROVAL') &&
                          isSelfDrafter &&
                          !isSuperAdmin;
                        return (
                          <article
                            key={c.id}
                            className="space-y-2.5 rounded-[16px] border border-[#eee9f4] bg-gradient-to-br from-white to-[#fdfbff] p-3.5 transition-all hover:border-[#dfd1f1] hover:shadow-[0_9px_20px_rgba(69,48,105,0.06)]"
                          >
                            <div className="flex flex-wrap items-start justify-between gap-2">
                              <div className="min-w-0 flex-1">
                                <h3 className="m-0 text-[14px] font-bold text-[#241d30]">
                                  {c.title}
                                </h3>
                                <div className="mt-1.5 flex flex-wrap items-center gap-1.5">
                                  <span className="rounded-full bg-[#f2edf9] px-2 py-0.5 text-[9.5px] font-bold text-[#6f5599]">
                                    {labelSegment(c.audienceSpecJson.segment)}
                                  </span>
                                  <span className="rounded-full bg-[#f2edf9] px-2 py-0.5 text-[9.5px] font-bold text-[#6f5599]">
                                    {(c.channels && c.channels.length > 0
                                      ? c.channels
                                      : ['FCM']
                                    ).join(' + ')}
                                  </span>
                                  {c.imageUrl && (
                                    <span className="inline-flex items-center gap-1 rounded-full bg-[#faeafa] px-2 py-0.5 text-[9.5px] font-bold text-[#8a4d80]">
                                      <ImageIcon className="h-3 w-3" aria-hidden="true" />
                                      With Image
                                    </span>
                                  )}
                                </div>
                              </div>
                              <StatusBadge
                                status={c.state}
                                label={
                                  isDraftAwaitingDistinctApprover
                                    ? 'Awaiting Distinct Approver'
                                    : undefined
                                }
                                tone={isDraftAwaitingDistinctApprover ? 'gold' : undefined}
                              />
                            </div>

                            {c.imageUrl && (
                              <div className="overflow-hidden rounded-[11px] border border-[var(--lav-line)] bg-white">
                                <img
                                  src={c.imageUrl}
                                  alt={c.title}
                                  className="h-28 w-full object-cover"
                                />
                              </div>
                            )}

                            <p className="m-0 line-clamp-2 text-[11.5px] leading-relaxed text-[#6b6078]">
                              {c.body}
                            </p>

                            <div className="flex flex-wrap items-center gap-x-4 gap-y-1.5 border-y border-dashed border-[#eee8f3] py-2 text-[10.5px] text-[#92889f]">
                              <span className="inline-flex items-center gap-1 font-semibold text-[#3f3450]">
                                <Users className="h-3.5 w-3.5 text-[#7955A5]" aria-hidden="true" />
                                Audience: {c.resolvedCount ?? 'Not previewed'}
                              </span>
                              {c.scheduledFor && (
                                <span className="inline-flex items-center gap-1 font-semibold text-[#6f49b7]">
                                  <CalendarClock className="h-3.5 w-3.5" aria-hidden="true" />
                                  Scheduled: {formatIstDateTime(c.scheduledFor)}
                                </span>
                              )}
                              {c.owner && (
                                <span>
                                  Drafter:{' '}
                                  <b className="font-bold text-[#51445f]">
                                    {c.owner.displayName ||
                                      c.owner.staffEmail ||
                                      c.draftedByUserId.slice(0, 8)}
                                  </b>
                                </span>
                              )}
                              {c.deliverySummary && c.deliverySummary.total > 0 && (
                                <span className="font-mono text-[10px] font-semibold text-[#51445f]">
                                  Sent {c.deliverySummary.sent}/{c.deliverySummary.total}
                                  {c.deliverySummary.failed > 0
                                    ? ` · Failed ${c.deliverySummary.failed}`
                                    : ''}
                                </span>
                              )}
                              <span>Updated {formatIstDateTime(c.updatedAt)}</span>
                            </div>

                            <div className="flex flex-wrap items-center gap-1.5">
                              <button
                                type="button"
                                onClick={() => previewMutation.mutate(c.id)}
                                disabled={previewMutation.isPending}
                                className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#eee8f4] bg-white px-2.5 text-[10.5px] font-bold text-[#655777] transition-colors hover:bg-[#faf7fd] disabled:opacity-45"
                              >
                                <Eye className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                                Preview Audience
                              </button>

                              {(c.state === 'DRAFT' || c.state === 'PENDING_APPROVAL') && (
                                <PermissionGate capability="NOTIFICATION_APPROVE">
                                  <button
                                    type="button"
                                    disabled={
                                      isDraftAwaitingDistinctApprover || approveMutation.isPending
                                    }
                                    title={
                                      isDraftAwaitingDistinctApprover
                                        ? 'Drafter cannot self-approve bulk notifications.'
                                        : 'Approve campaign'
                                    }
                                    onClick={() => approveMutation.mutate(c.id)}
                                    className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#eee6f6] bg-[#f5f0fa] px-2.5 text-[10.5px] font-bold text-[#694b94] transition-colors hover:bg-[#ebe1fa] disabled:cursor-not-allowed disabled:opacity-45"
                                  >
                                    <CheckCircle2
                                      className="h-3 w-3 text-[#438A6C]"
                                      aria-hidden="true"
                                    />
                                    {isDraftAwaitingDistinctApprover
                                      ? 'Needs Distinct Approver'
                                      : 'Approve'}
                                  </button>
                                </PermissionGate>
                              )}

                              {(c.state === 'APPROVED' || c.state === 'SCHEDULED') && (
                                <PermissionGate capability="NOTIFICATION_SEND">
                                  <button
                                    type="button"
                                    onClick={() => setSendCampaignId(c.id)}
                                    className="inline-flex h-7 items-center gap-1 rounded-[9px] bg-[#211a2b] px-2.5 text-[10.5px] font-bold text-white transition-colors hover:bg-[#342845]"
                                  >
                                    <Send className="h-3 w-3" aria-hidden="true" />
                                    {c.state === 'SCHEDULED' ? 'Send Now' : 'Send Campaign'}
                                  </button>
                                  <button
                                    type="button"
                                    onClick={() => {
                                      setScheduleDialogLocal(toDefaultLocalDateTime());
                                      setScheduleTarget({ id: c.id, title: c.title });
                                    }}
                                    className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#eee8f4] bg-white px-2.5 text-[10.5px] font-bold text-[#655777] transition-colors hover:bg-[#faf7fd]"
                                  >
                                    <CalendarClock
                                      className="h-3 w-3 text-[#6f49b7]"
                                      aria-hidden="true"
                                    />
                                    {c.state === 'SCHEDULED' ? 'Reschedule' : 'Schedule'}
                                  </button>
                                </PermissionGate>
                              )}

                              <PermissionGate capability="NOTIFICATION_DRAFT">
                                {c.state !== 'SENDING' && (
                                  <button
                                    type="button"
                                    onClick={() => setDeleteTarget({ id: c.id, title: c.title })}
                                    disabled={deleteMutation.isPending}
                                    className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#f7dfe4] bg-[#fff4f5] px-2.5 text-[10.5px] font-bold text-[#bf586b] transition-colors hover:bg-[#fcebef] disabled:opacity-45"
                                  >
                                    <Trash2 className="h-3 w-3" aria-hidden="true" />
                                    Delete
                                  </button>
                                )}
                              </PermissionGate>
                            </div>

                            {isDraftAwaitingDistinctApprover && (
                                <p className="m-0 rounded-[9px] bg-[#faf7fd] px-2.5 py-1.5 text-[10px] text-[#8c809d]">
                                  Sign in with a different staff account with
                                  NOTIFICATION_APPROVE access, open Campaigns, preview the campaign,
                                  then approve it.
                                </p>
                            )}
                          </article>
                        );
                      })}
                    </div>
                  )}
                </div>

                {(cursorStack.length > 0 || campaignsQuery.data?.nextCursor) && (
                  <DirectoryPagination
                    pageLabel={`Page ${cursorStack.length + 1} · Showing ${campaigns.length} campaigns`}
                    hasPrevious={cursorStack.length > 0}
                    hasNext={Boolean(campaignsQuery.data?.nextCursor)}
                    onPrevious={() => setCursorStack((prev) => prev.slice(0, -1))}
                    onNext={() => {
                      if (campaignsQuery.data?.nextCursor) {
                        setCursorStack((prev) => [...prev, campaignsQuery.data!.nextCursor!]);
                      }
                    }}
                  />
                )}
              </GlassPanel>
          </div>
        )}
      </div>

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

      <ConfirmDialog
        open={Boolean(deleteTarget)}
        destructive
        title={deleteTarget ? `Delete "${deleteTarget.title}"?` : 'Delete Campaign?'}
        description="This permanently removes the campaign record from the organizer console. Any scheduled dispatch will also be cancelled."
        confirmLabel="Delete Campaign"
        loading={deleteMutation.isPending}
        onClose={() => setDeleteTarget(null)}
        onConfirm={async () => {
          if (!deleteTarget || !selectedEditionId) return;
          await deleteMutation.mutateAsync(deleteTarget.id);
        }}
      />

      <ModalDialog
        open={Boolean(scheduleTarget)}
        onClose={() => setScheduleTarget(null)}
        title={scheduleTarget ? `Schedule "${scheduleTarget.title}"` : 'Schedule campaign'}
        eyebrow="DELAYED BULLMQ SCHEDULE"
      >
        <div className="space-y-4">
          <FormField label="Target dispatch date & time" htmlFor="dlg-sched" required>
            <TextInput
              id="dlg-sched"
              type="datetime-local"
              value={scheduleDialogLocal}
              onChange={(e) => setScheduleDialogLocal(e.target.value)}
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setScheduleTarget(null)}>
              Close
            </SecondaryButton>
            <PrimaryButton
              type="button"
              disabled={scheduleMutation.isPending}
              onClick={() => {
                if (!scheduleTarget) return;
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
              <CalendarClock className="h-4 w-4" aria-hidden="true" />
              {scheduleMutation.isPending ? 'Scheduling…' : 'Confirm Schedule'}
            </PrimaryButton>
          </FormActions>
        </div>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
