'use client';

import React, { Suspense, useEffect, useMemo, useRef, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  CalendarDays,
  CheckCircle2,
  Clock,
  Edit3,
  FileText,
  Globe,
  List,
  MapPin,
  Plus,
  Sparkles,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { eventsService } from '../../services/events.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { AdminContentRecord, EventScheduleRecord } from '../../services/api/types';
import {
  formatIstDateTime,
  formatIstDateTimeInput,
  formatIstMonthDay,
  parseIstDateTimeInput,
  slugifyLabel,
} from '../../lib/format';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton,
} from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DateField,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import {
  GlassPanel,
  StudioDropdown,
  StudioPageHeader,
  StudioStatCard,
} from '../../components/studio/StudioPrimitives';

const SCHEDULE_TYPE_OPTIONS = [
  { value: 'AUDITION', label: 'Audition Round', description: 'Regional or state audition day' },
  { value: 'TALENT_ROUND', label: 'Talent Round', description: 'Sub-contest & talent evaluation' },
  {
    value: 'BOOTCAMP',
    label: 'Bootcamp & Mentorship',
    description: 'Grooming & training sessions',
  },
  { value: 'FINALE', label: 'Grand Finale', description: 'Main crowning ceremony night' },
  {
    value: 'GENERAL',
    label: 'General Milestone',
    description: 'Check-in, briefing, or orientation',
  },
];

const SCHEDULE_FILTER_OPTIONS = [
  { value: '', label: 'All schedules' },
  { value: 'true', label: 'Published only' },
  { value: 'false', label: 'Drafts only' },
];

const CONTENT_TYPE_OPTIONS = [
  { value: 'ANNOUNCEMENT', label: 'Announcement' },
  { value: 'EDITORIAL', label: 'Editorial Page' },
  { value: 'FAQ', label: 'Contestant FAQ' },
];

function buildDefaultIstScheduleRange(): { startsAt: string; endsAt: string } {
  const istTodayDate = formatIstDateTimeInput(new Date().toISOString()).slice(0, 10);
  if (istTodayDate) {
    return {
      startsAt: `${istTodayDate}T10:00`,
      endsAt: `${istTodayDate}T18:00`,
    };
  }
  const now = new Date();
  const later = new Date(now.getTime() + 4 * 60 * 60 * 1000);
  return {
    startsAt: formatIstDateTimeInput(now.toISOString()),
    endsAt: formatIstDateTimeInput(later.toISOString()),
  };
}

const scheduleSchema = z
  .object({
    title: z.string().trim().min(2, 'Enter an event title (at least 2 characters).'),
    subtitle: z.string().optional(),
    description: z.string().optional(),
    category: z.string().optional(),
    scheduleType: z.string().trim().min(2, 'Select a schedule type.'),
    startsAt: z.string().trim().min(10, 'Select a valid start date and time (IST).'),
    endsAt: z.string().trim().min(10, 'Select a valid end date and time (IST).'),
    venueName: z.string().optional(),
    venueDetails: z.string().optional(),
    venueAddress: z.string().optional(),
    instructions: z.string().optional(),
    additionalDetails: z.string().optional(),
    registrationInfo: z.string().optional(),
    relevantLinks: z.string().optional(),
    published: z.boolean().optional(),
  })
  .superRefine((values, ctx) => {
    const startIso = parseIstDateTimeInput(values.startsAt);
    const endIso = parseIstDateTimeInput(values.endsAt);
    if (!startIso) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['startsAt'],
        message: 'Select a valid start date and time (IST).',
      });
    }
    if (!endIso) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['endsAt'],
        message: 'Select a valid end date and time (IST).',
      });
    }
    if (startIso && endIso && new Date(endIso) < new Date(startIso)) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['endsAt'],
        message: 'End time must be after or equal to start time.',
      });
    }
  });

const contentSchema = z.object({
  slug: z.string().trim().min(2),
  contentType: z.string().trim().min(2),
  title: z.string().trim().min(2),
  summary: z.string().trim().min(2),
  published: z.boolean().optional(),
});

function EventsScheduleWorkspaceInner() {
  const searchParams = useSearchParams();
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [viewMode, setViewMode] = useState<'timeline' | 'calendar' | 'list' | 'content'>(
    'timeline',
  );
  const [publishedFilter, setPublishedFilter] = useState<'' | 'true' | 'false'>('');
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const currentCursor = cursorStack[cursorStack.length - 1];
  const [modalOpen, setModalOpen] = useState(false);
  const [editingSchedule, setEditingSchedule] = useState<EventScheduleRecord | null>(null);
  const [contentModalOpen, setContentModalOpen] = useState(false);
  const [editingContentSlug, setEditingContentSlug] = useState<string | null>(null);
  const contentSlugEditedRef = useRef(false);
  const handledDeepLinkRef = useRef<string | null>(null);

  const canReadAdminSchedules = hasCapability('EVENT_READ');
  const canManageSchedule = hasCapability('SCHEDULE_MANAGE');

  useEffect(() => {
    setCursorStack([]);
    setEditingSchedule(null);
    setEditingContentSlug(null);
  }, [selectedEditionId]);

  const schedulesQuery = useQuery({
    queryKey: ['admin', 'schedules', selectedEditionId, publishedFilter, currentCursor],
    queryFn: () =>
      eventsService.listSchedules(selectedEditionId!, {
        published: publishedFilter === '' ? undefined : publishedFilter === 'true',
        cursor: currentCursor,
        limit: 50,
      }),
    enabled: Boolean(selectedEditionId) && canReadAdminSchedules,
  });

  const contentQuery = useQuery({
    queryKey: ['admin', 'content', selectedEditionId],
    queryFn: () => eventsService.listContent(selectedEditionId!, { limit: 100 }),
    enabled: Boolean(selectedEditionId) && canReadAdminSchedules && viewMode === 'content',
  });

  const form = useForm<z.infer<typeof scheduleSchema>>({
    resolver: zodResolver(scheduleSchema),
    defaultValues: {
      title: '',
      subtitle: '',
      description: '',
      category: '',
      scheduleType: 'AUDITION',
      startsAt: '',
      endsAt: '',
      venueName: '',
      venueDetails: '',
      venueAddress: '',
      instructions: '',
      additionalDetails: '',
      registrationInfo: '',
      relevantLinks: '',
      published: true,
    },
  });

  const contentForm = useForm<z.infer<typeof contentSchema>>({
    resolver: zodResolver(contentSchema),
    defaultValues: {
      slug: '',
      contentType: 'ANNOUNCEMENT',
      title: '',
      summary: '',
      published: true,
    },
  });

  const openCreateModal = () => {
    const defaults = buildDefaultIstScheduleRange();
    saveMutation.reset();
    setEditingSchedule(null);
    form.reset({
      title: '',
      subtitle: '',
      description: '',
      category: '',
      scheduleType: 'AUDITION',
      startsAt: defaults.startsAt,
      endsAt: defaults.endsAt,
      venueName: '',
      venueDetails: '',
      venueAddress: '',
      instructions: '',
      additionalDetails: '',
      registrationInfo: '',
      relevantLinks: '',
      published: true,
    });
    setModalOpen(true);
  };

  const openEditModal = (item: EventScheduleRecord) => {
    saveMutation.reset();
    setEditingSchedule(item);
    form.reset({
      title: item.title,
      subtitle: item.subtitle ?? '',
      description: item.description ?? '',
      category: item.category ?? '',
      scheduleType: item.scheduleType,
      startsAt: formatIstDateTimeInput(item.startsAt),
      endsAt: formatIstDateTimeInput(item.endsAt),
      venueName: item.venueName ?? '',
      venueDetails: item.venueDetails ?? '',
      venueAddress: item.venueAddress ?? '',
      instructions: item.instructions ?? '',
      additionalDetails: item.additionalDetails ?? '',
      registrationInfo: item.registrationInfo ?? '',
      relevantLinks: item.relevantLinks ? JSON.stringify(item.relevantLinks) : '',
      published: item.published,
    });
    setModalOpen(true);
  };

  const openNewContentModal = () => {
    contentMutation.reset();
    setEditingContentSlug(null);
    contentSlugEditedRef.current = false;
    contentForm.reset({
      slug: '',
      contentType: 'ANNOUNCEMENT',
      title: '',
      summary: '',
      published: true,
    });
    setContentModalOpen(true);
  };

  const openEditContentModal = (block: AdminContentRecord) => {
    contentMutation.reset();
    setEditingContentSlug(block.slug);
    contentSlugEditedRef.current = true;
    const rawMarkdown =
      typeof block.bodyJson?.markdown === 'string'
        ? block.bodyJson.markdown
        : typeof block.bodyJson?.body === 'string'
          ? block.bodyJson.body
          : JSON.stringify(block.bodyJson ?? {});
    contentForm.reset({
      slug: block.slug,
      contentType: block.contentType,
      title: block.title,
      summary: rawMarkdown,
      published: block.published,
    });
    setContentModalOpen(true);
  };

  const saveMutation = useMutation({
    mutationFn: async (v: z.infer<typeof scheduleSchema>) => {
      if (!selectedEditionId) {
        throw new Error('Select a Miss Karnataka edition from the top bar first.');
      }
      const startsAtIso = parseIstDateTimeInput(v.startsAt);
      const endsAtIso = parseIstDateTimeInput(v.endsAt);
      if (!startsAtIso || !endsAtIso) {
        throw new Error('Provide valid IST start and end timestamps.');
      }
      if (new Date(endsAtIso) < new Date(startsAtIso)) {
        throw new Error('End time must be after or equal to start time.');
      }
      let relevantLinks: Record<string, string> | undefined;
      if (v.relevantLinks?.trim()) {
        try {
          const parsed = JSON.parse(v.relevantLinks);
          if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
            throw new Error();
          }
          relevantLinks = Object.fromEntries(
            Object.entries(parsed).filter(([, value]) => typeof value === 'string'),
          ) as Record<string, string>;
        } catch {
          throw new Error('Relevant links must be a valid JSON object of label/URL pairs.');
        }
      }
      if (editingSchedule) {
        return eventsService.updateSchedule(selectedEditionId, editingSchedule.id, {
          title: v.title,
          subtitle: v.subtitle?.trim() ?? '',
          description: v.description?.trim() ?? '',
          category: v.category?.trim() ?? '',
          scheduleType: v.scheduleType,
          startsAt: startsAtIso,
          endsAt: endsAtIso,
          venueName: v.venueName?.trim() ?? '',
          venueDetails: v.venueDetails?.trim() ?? '',
          venueAddress: v.venueAddress?.trim() ?? '',
          instructions: v.instructions?.trim() ?? '',
          additionalDetails: v.additionalDetails?.trim() ?? '',
          registrationInfo: v.registrationInfo?.trim() ?? '',
          relevantLinks,
          published: Boolean(v.published),
        });
      }
      return eventsService.createSchedule(selectedEditionId, {
        title: v.title,
        subtitle: v.subtitle?.trim() || undefined,
        description: v.description?.trim() || undefined,
        category: v.category?.trim() || undefined,
        scheduleType: v.scheduleType,
        startsAt: startsAtIso,
        endsAt: endsAtIso,
        venueName: v.venueName?.trim() || undefined,
        venueDetails: v.venueDetails?.trim() || undefined,
        venueAddress: v.venueAddress?.trim() || undefined,
        instructions: v.instructions?.trim() || undefined,
        additionalDetails: v.additionalDetails?.trim() || undefined,
        registrationInfo: v.registrationInfo?.trim() || undefined,
        relevantLinks,
        published: Boolean(v.published),
      });
    },
    onSuccess: async (saved) => {
      await Promise.all([
        queryClient.invalidateQueries({ queryKey: ['admin', 'schedules', selectedEditionId] }),
        queryClient.invalidateQueries({ queryKey: ['public', 'schedules', selectedEditionId] }),
        queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] }),
      ]);
      setModalOpen(false);
      setEditingSchedule(null);
      form.reset();
      notify({
        title: editingSchedule
          ? `Schedule "${saved.title}" updated`
          : `Schedule "${saved.title}" created`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: editingSchedule ? 'Unable to update schedule' : 'Unable to create schedule',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const contentMutation = useMutation({
    mutationFn: (v: z.infer<typeof contentSchema>) => {
      if (!selectedEditionId) {
        throw new Error('Select a Miss Karnataka edition from the top bar first.');
      }
      return eventsService.upsertContent(selectedEditionId, {
        slug: v.slug,
        contentType: v.contentType,
        title: v.title,
        bodyJson: { markdown: v.summary },
        published: Boolean(v.published),
      });
    },
    onSuccess: async (saved) => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'content', selectedEditionId] });
      setContentModalOpen(false);
      setEditingContentSlug(null);
      contentForm.reset();
      notify({
        title: `Content "${saved.title}" saved`,
        description: `Slug: /${saved.slug}`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Unable to save content', description: getErrorMessage(err), tone: 'error' }),
  });

  const schedules = schedulesQuery.data?.items ?? [];
  const nextScheduleCursor = schedulesQuery.data?.nextCursor ?? null;
  const scheduleTimezone = schedulesQuery.data?.timezone || 'Asia/Kolkata';

  const createParam = searchParams.get('create');
  const scheduleIdParam = searchParams.get('scheduleId');

  useEffect(() => {
    if (createParam !== '1' && handledDeepLinkRef.current === 'create=1') {
      handledDeepLinkRef.current = null;
    }
    if (!selectedEditionId) return;
    if (createParam === '1' && canManageSchedule && handledDeepLinkRef.current !== 'create=1') {
      const defaults = buildDefaultIstScheduleRange();
      handledDeepLinkRef.current = 'create=1';
      saveMutation.reset();
      setEditingSchedule(null);
      form.reset({
        title: '',
        description: '',
        scheduleType: 'AUDITION',
        startsAt: defaults.startsAt,
        endsAt: defaults.endsAt,
        venueDetails: '',
        published: true,
      });
      setModalOpen(true);
      return;
    }
    if (
      scheduleIdParam &&
      schedules.length > 0 &&
      handledDeepLinkRef.current !== `schedule=${scheduleIdParam}`
    ) {
      const target = schedules.find((s) => s.id === scheduleIdParam);
      if (target && canManageSchedule) {
        handledDeepLinkRef.current = `schedule=${scheduleIdParam}`;
        saveMutation.reset();
        setEditingSchedule(target);
        form.reset({
          title: target.title,
          description: target.description ?? '',
          scheduleType: target.scheduleType,
          startsAt: formatIstDateTimeInput(target.startsAt),
          endsAt: formatIstDateTimeInput(target.endsAt),
          venueDetails: target.venueDetails ?? '',
          published: target.published,
        });
        setModalOpen(true);
      }
    }
  }, [createParam, scheduleIdParam, selectedEditionId, canManageSchedule, schedules, form]);

  const publishedSchedulesCount = useMemo(
    () => schedules.filter((item) => item.published).length,
    [schedules],
  );
  const draftSchedulesCount = schedules.length - publishedSchedulesCount;

  const groupedByMonth = useMemo(() => {
    const map = new Map<string, typeof schedules>();
    for (const s of schedules) {
      const monthLabel = new Intl.DateTimeFormat('en-IN', {
        timeZone: 'Asia/Kolkata',
        month: 'long',
        year: 'numeric',
      }).format(new Date(s.startsAt));
      const arr = map.get(monthLabel) ?? [];
      arr.push(s);
      map.set(monthLabel, arr);
    }
    return Array.from(map.entries());
  }, [schedules]);

  return (
    <OrganizerAppShell section="Events & Schedule">
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={
            selectedEdition ? `${selectedEdition.editionLabel} · ASIA/KOLKATA (IST)` : 'SCHEDULE'
          }
          title="Events & Schedule"
          description="Publish auditions, bootcamp sessions, editorial updates, and the Grand State Finale directly to the contestant app."
          actions={
            <>
              <PermissionGate capability="CONTENT_MANAGE">
                <SecondaryButton
                  type="button"
                  onClick={openNewContentModal}
                  className="h-9 px-3.5 text-[11px]"
                >
                  <FileText className="h-3.5 w-3.5 text-[#8d63d7]" />
                  Publish Content Block
                </SecondaryButton>
              </PermissionGate>
              <PermissionGate capability="SCHEDULE_MANAGE">
                <PrimaryButton
                  type="button"
                  onClick={openCreateModal}
                  disabled={!selectedEditionId}
                  className="h-9 px-3.5 text-[11px]"
                >
                  <Plus className="h-3.5 w-3.5" />
                  Add Event Milestone
                </PrimaryButton>
              </PermissionGate>
            </>
          }
        />

        {!selectedEditionId ? (
          <EmptyState
            showPalace
            title="Select an edition"
            description="Choose a Miss Karnataka edition from the top bar to manage schedules."
          />
        ) : (
          <div className="space-y-4">
            <section
              aria-label="Events schedule summary"
              className="grid grid-cols-2 gap-2.5 lg:grid-cols-4"
            >
              <StudioStatCard
                label="Total milestones"
                value={schedules.length.toLocaleString('en-IN')}
                note="Scheduled in current filter"
                icon={<CalendarDays className="h-4 w-4" />}
                tone="violet"
                loading={schedulesQuery.isLoading}
              />
              <StudioStatCard
                label="Published live"
                value={publishedSchedulesCount.toLocaleString('en-IN')}
                note="Visible to contestants"
                icon={<CheckCircle2 className="h-4 w-4" />}
                tone="green"
                loading={schedulesQuery.isLoading}
              />
              <StudioStatCard
                label="Draft milestones"
                value={draftSchedulesCount.toLocaleString('en-IN')}
                note="Awaiting publication"
                icon={<Sparkles className="h-4 w-4" />}
                tone="amber"
                loading={schedulesQuery.isLoading}
              />
              <StudioStatCard
                label="Schedule timezone"
                value={scheduleTimezone}
                note="Official pageant clock (IST)"
                icon={<Globe className="h-4 w-4" />}
                tone="rose"
                loading={false}
              />
            </section>

            {/* View Mode Switcher & Filter */}
            <GlassPanel className="overflow-visible relative z-20">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div className="flex flex-wrap items-center gap-1.5">
                  {(
                    [
                      ['timeline', 'Timeline', Clock],
                      ['calendar', 'Month Calendar', CalendarDays],
                      ['list', 'List View', List],
                      ['content', 'Editorial Content', FileText],
                    ] as const
                  ).map(([key, label, Icon]) => (
                    <button
                      key={key}
                      type="button"
                      onClick={() => setViewMode(key)}
                      className={`inline-flex items-center gap-1.5 rounded-full border px-3.5 py-1.5 text-[11px] font-bold transition-all ${
                        viewMode === key
                          ? 'border-[#30253e] bg-[#30253e] text-white shadow-[0_5px_12px_rgba(48,37,62,0.14)]'
                          : 'border-[#84709f]/15 bg-white/80 text-[#726580] hover:border-[#d7c6ed] hover:bg-white'
                      }`}
                    >
                      <Icon className="h-3.5 w-3.5" />
                      {label}
                    </button>
                  ))}
                </div>
                <div className="flex flex-wrap items-center gap-3">
                  <StudioDropdown
                    ariaLabel="Filter schedule publication status"
                    value={publishedFilter}
                    onChange={(val) => {
                      setPublishedFilter(val as '' | 'true' | 'false');
                      setCursorStack([]);
                    }}
                    options={SCHEDULE_FILTER_OPTIONS}
                    placeholder="All schedules"
                    className="w-44"
                    menuAlign="right"
                  />
                </div>
              </div>
            </GlassPanel>

            {viewMode === 'content' ? (
              <GlassPanel
                title="Editorial content & FAQ blocks"
                subtitle="Create or edit public announcements, editorial pages, and contestant FAQs."
                action={
                  <PermissionGate capability="CONTENT_MANAGE">
                    <SecondaryButton
                      type="button"
                      onClick={openNewContentModal}
                      className="h-8 rounded-[9px] px-3 py-1 text-[11px]"
                    >
                      <Plus className="h-3.5 w-3.5 text-[#8d63d7]" />
                      New Content Block
                    </SecondaryButton>
                  </PermissionGate>
                }
              >
                {contentQuery.isLoading ? (
                  <LoadingSkeleton className="h-44" />
                ) : contentQuery.error ? (
                  <ErrorState
                    error={contentQuery.error}
                    onRetry={() => void contentQuery.refetch()}
                  />
                ) : (contentQuery.data?.items.length ?? 0) === 0 ? (
                  <EmptyState
                    showPalace
                    title="No editorial content blocks yet"
                    description="Create announcements, FAQs, or guidelines to power the contestant mobile app."
                  />
                ) : (
                  <div className="space-y-3">
                    {contentQuery.data!.items.map((block) => (
                      <div
                        key={block.id}
                        className="flex flex-col justify-between gap-3 rounded-[16px] border border-[#eee7f6] bg-[#faf7fd]/80 p-4 sm:flex-row sm:items-center"
                      >
                        <div className="space-y-1">
                          <div className="flex flex-wrap items-center gap-2">
                            <span className="rounded-full bg-[#f1eaff] px-2.5 py-0.5 text-[10px] font-bold text-[#6e4da7]">
                              {block.contentType}
                            </span>
                            <StatusBadge
                              status={block.published ? 'VERIFIED' : 'DRAFT'}
                              label={block.published ? 'Published' : 'Draft'}
                            />
                            <span className="font-mono text-[10px] text-[#8c849a]">
                              /{block.slug}
                            </span>
                          </div>
                          <h3 className="m-0 text-base font-bold text-[#211b2b]">{block.title}</h3>
                          <p className="m-0 text-[11px] text-[#8c849a]">
                            Updated {formatIstDateTime(block.updatedAt)}
                          </p>
                        </div>
                        <PermissionGate capability="CONTENT_MANAGE">
                          <SecondaryButton
                            type="button"
                            onClick={() => openEditContentModal(block)}
                            className="h-8 shrink-0 rounded-[9px] px-3 py-1 text-[11px]"
                          >
                            <Edit3 className="h-3.5 w-3.5" />
                            Edit Content
                          </SecondaryButton>
                        </PermissionGate>
                      </div>
                    ))}
                  </div>
                )}
              </GlassPanel>
            ) : schedulesQuery.isLoading ? (
              <LoadingSkeleton className="h-64" />
            ) : schedulesQuery.error ? (
              <ErrorState
                error={schedulesQuery.error}
                onRetry={() => void schedulesQuery.refetch()}
              />
            ) : schedules.length === 0 ? (
              <EmptyState
                showPalace
                title="No published schedule milestones"
                description="Add audition rounds, grooming bootcamp workshops, and finale dates for contestants."
              />
            ) : viewMode === 'timeline' ? (
              <GlassPanel title="Edition milestone timeline">
                <div className="relative space-y-5 border-l-2 border-[#e3d7f4] pl-6">
                  {schedules.map((item) => {
                    const dt = formatIstMonthDay(item.startsAt);
                    return (
                      <div key={item.id} className="relative">
                        <span className="absolute -left-[31px] top-1.5 h-3.5 w-3.5 rounded-full border-2 border-white bg-[#7c55c3]" />
                        <div className="flex flex-col justify-between gap-3 rounded-[16px] border border-[#eee7f6] bg-[#faf7fd]/80 p-4 sm:flex-row sm:items-center">
                          <div className="space-y-1">
                            <div className="flex flex-wrap items-center gap-2">
                              <span className="rounded-full bg-[#f1eaff] px-2.5 py-0.5 text-[10px] font-bold text-[#6e4da7]">
                                {item.scheduleType}
                              </span>
                              <StatusBadge
                                status={item.published ? 'VERIFIED' : 'DRAFT'}
                                label={item.published ? 'Published' : 'Draft'}
                              />
                            </div>
                            <h3 className="m-0 text-[17px] font-bold text-[#211b2b]">
                              {item.title}
                            </h3>
                            {item.description && (
                              <p className="m-0 text-xs text-[#7c718c]">{item.description}</p>
                            )}
                            <p className="m-0 flex flex-wrap items-center gap-3 text-[11px] text-[#5c4e63]">
                              <span>
                                {formatIstDateTime(item.startsAt)} →{' '}
                                {formatIstDateTime(item.endsAt)}
                              </span>
                              {item.venueDetails && (
                                <span className="inline-flex items-center gap-1">
                                  <MapPin className="h-3 w-3 text-[#7c55c3]" />
                                  {item.venueDetails}
                                </span>
                              )}
                            </p>
                          </div>
                          <div className="flex items-center gap-3">
                            <PermissionGate capability="SCHEDULE_MANAGE">
                              <SecondaryButton
                                type="button"
                                onClick={() => openEditModal(item)}
                                className="h-8 rounded-[9px] px-2.5 py-1 text-[11px]"
                              >
                                <Edit3 className="h-3.5 w-3.5" />
                                Edit
                              </SecondaryButton>
                            </PermissionGate>
                            <div className="flex h-14 w-14 shrink-0 flex-col items-center justify-center rounded-[13px] bg-[#211a2b] text-white shadow-[0_6px_14px_rgba(33,26,43,0.14)]">
                              <span className="text-[9px] font-bold text-[#d9c0f7]">
                                {dt.month}
                              </span>
                              <strong className="text-lg font-extrabold leading-none tabular-nums">
                                {dt.day}
                              </strong>
                            </div>
                          </div>
                        </div>
                      </div>
                    );
                  })}
                </div>
              </GlassPanel>
            ) : viewMode === 'calendar' ? (
              <div className="space-y-4">
                {groupedByMonth.map(([monthLabel, items]) => (
                  <GlassPanel key={monthLabel} title={monthLabel}>
                    <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                      {items.map((item) => {
                        const dt = formatIstMonthDay(item.startsAt);
                        return (
                          <div
                            key={item.id}
                            className="flex items-start gap-3 rounded-[16px] border border-[#eee7f6] bg-[#faf7fd]/80 p-4"
                          >
                            <div className="flex h-12 w-11 shrink-0 flex-col items-center justify-center rounded-[11px] bg-[#f1eaff] text-[#6f49b7]">
                              <span className="text-[9px] font-bold">{dt.month}</span>
                              <strong className="text-base font-extrabold leading-none tabular-nums">
                                {dt.day}
                              </strong>
                            </div>
                            <div className="min-w-0 flex-1">
                              <p className="m-0 font-bold text-sm text-[#211b2b]">{item.title}</p>
                              <p className="mt-1 mb-0 text-[11px] text-[#8c849a]">
                                {dt.time} · {item.venueDetails || item.scheduleType}
                              </p>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  </GlassPanel>
                ))}
              </div>
            ) : (
              <GlassPanel title="All schedule items" noPadding>
                <div className="overflow-x-auto px-4 py-3">
                  <table className="w-full min-w-[600px] border-collapse text-left text-xs">
                    <thead>
                      <tr className="border-b border-[var(--lav-line)] bg-[#faf7fd]/80 text-[10px] font-bold tracking-wider text-[#8e8193] uppercase">
                        <th className="px-3 py-2.5">Title</th>
                        <th className="px-3 py-2.5">Type</th>
                        <th className="px-3 py-2.5">Status</th>
                        <th className="px-3 py-2.5">Starts (IST)</th>
                        <th className="px-3 py-2.5">Ends (IST)</th>
                        <th className="px-3 py-2.5">Venue</th>
                        <th className="px-3 py-2.5 text-right">Actions</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-[var(--lav-line)]">
                      {schedules.map((s) => (
                        <tr key={s.id} className="hover:bg-[#faf7fd]/75">
                          <td className="px-3 py-3 font-bold text-[#211b2b]">{s.title}</td>
                          <td className="px-3 py-3 text-[#5c4e63]">{s.scheduleType}</td>
                          <td className="px-3 py-3">
                            <StatusBadge
                              status={s.published ? 'VERIFIED' : 'DRAFT'}
                              label={s.published ? 'Published' : 'Draft'}
                            />
                          </td>
                          <td className="px-3 py-3 tabular-nums text-[#7c718c]">
                            {formatIstDateTime(s.startsAt)}
                          </td>
                          <td className="px-3 py-3 tabular-nums text-[#7c718c]">
                            {formatIstDateTime(s.endsAt)}
                          </td>
                          <td className="px-3 py-3 text-[#8c849a]">{s.venueDetails || '—'}</td>
                          <td className="px-3 py-3 text-right">
                            <PermissionGate capability="SCHEDULE_MANAGE">
                              <SecondaryButton
                                type="button"
                                onClick={() => openEditModal(s)}
                                className="h-8 rounded-[9px] px-2.5 py-1 text-[11px]"
                              >
                                Edit
                              </SecondaryButton>
                            </PermissionGate>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </GlassPanel>
            )}
            {viewMode !== 'content' && (cursorStack.length > 0 || nextScheduleCursor) && (
              <div className="flex items-center justify-end gap-2">
                <SecondaryButton
                  type="button"
                  disabled={cursorStack.length === 0}
                  onClick={() => setCursorStack((prev) => prev.slice(0, -1))}
                  className="h-8 rounded-[9px] px-3 py-1 text-xs"
                >
                  Previous
                </SecondaryButton>
                <SecondaryButton
                  type="button"
                  disabled={!nextScheduleCursor}
                  onClick={() => {
                    if (nextScheduleCursor) {
                      setCursorStack((prev) => [...prev, nextScheduleCursor]);
                    }
                  }}
                  className="h-8 rounded-[9px] px-3 py-1 text-xs"
                >
                  Next page
                </SecondaryButton>
              </div>
            )}
          </div>
        )}
      </div>

      {/* Add / Edit Schedule Milestone Modal */}
      <ModalDialog
        open={modalOpen}
        onClose={() => {
          setModalOpen(false);
          setEditingSchedule(null);
          saveMutation.reset();
        }}
        title={editingSchedule ? 'Edit Event Schedule Item' : 'Create Event Schedule Item'}
        eyebrow="SCHEDULE_MANAGE"
      >
        <form onSubmit={form.handleSubmit((v) => saveMutation.mutate(v))} className="space-y-4">
          {saveMutation.isError && (
            <AlertBanner
              tone="danger"
              title={
                editingSchedule ? 'Unable to update schedule' : 'Unable to create event milestone'
              }
            >
              {getErrorMessage(saveMutation.error)}
            </AlertBanner>
          )}
          <FormField
            label="Event title"
            htmlFor="ev-title"
            error={form.formState.errors.title?.message}
            required
          >
            <TextInput
              id="ev-title"
              placeholder="Bengaluru Regional Auditions"
              {...form.register('title')}
            />
          </FormField>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Subtitle" htmlFor="ev-subtitle">
              <TextInput id="ev-subtitle" {...form.register('subtitle')} />
            </FormField>
            <FormField label="Category" htmlFor="ev-category">
              <TextInput id="ev-category" placeholder="Auditions / Training / Finale" {...form.register('category')} />
            </FormField>
          </div>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField
              label="Schedule type"
              htmlFor="ev-type"
              error={form.formState.errors.scheduleType?.message}
              required
            >
              <StudioDropdown
                id="ev-type"
                ariaLabel="Schedule type"
                value={form.watch('scheduleType') || 'AUDITION'}
                onChange={(val) =>
                  form.setValue('scheduleType', val, { shouldValidate: true, shouldDirty: true })
                }
                options={SCHEDULE_TYPE_OPTIONS}
              />
            </FormField>
            <FormField
              label="Venue details"
              htmlFor="ev-venue"
              error={form.formState.errors.venueDetails?.message}
            >
              <TextInput
                id="ev-venue"
                placeholder="Bengaluru Palace Grounds"
                {...form.register('venueDetails')}
              />
            </FormField>
          </div>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField
              label="Starts at (IST)"
              htmlFor="ev-start"
              error={form.formState.errors.startsAt?.message}
              required
            >
              <DateField id="ev-start" {...form.register('startsAt')} />
            </FormField>
            <FormField
              label="Ends at (IST)"
              htmlFor="ev-end"
              error={form.formState.errors.endsAt?.message}
              required
            >
              <DateField id="ev-end" {...form.register('endsAt')} />
            </FormField>
          </div>
          <FormField
            label="Description"
            htmlFor="ev-desc"
            error={form.formState.errors.description?.message}
          >
            <TextAreaField
              id="ev-desc"
              placeholder="Check-in opens at 9:00 AM IST…"
              {...form.register('description')}
            />
          </FormField>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Venue name" htmlFor="ev-venue-name">
              <TextInput id="ev-venue-name" {...form.register('venueName')} />
            </FormField>
            <FormField label="Full venue address" htmlFor="ev-venue-address">
              <TextInput id="ev-venue-address" {...form.register('venueAddress')} />
            </FormField>
          </div>
          <FormField label="Event instructions" htmlFor="ev-instructions">
            <TextAreaField id="ev-instructions" {...form.register('instructions')} />
          </FormField>
          <FormField label="Additional details" htmlFor="ev-additional">
            <TextAreaField id="ev-additional" {...form.register('additionalDetails')} />
          </FormField>
          <FormField label="Registration / check-in information" htmlFor="ev-registration-info">
            <TextAreaField id="ev-registration-info" {...form.register('registrationInfo')} />
          </FormField>
          <FormField
            label="Relevant links (JSON)"
            htmlFor="ev-links"
            hint={'Example: {"Website":"https://...","Register":"https://..."}'}
          >
            <TextAreaField id="ev-links" {...form.register('relevantLinks')} />
          </FormField>
          <label className="flex items-center gap-2 text-xs font-medium text-[#211b2b]">
            <input type="checkbox" {...form.register('published')} className="accent-[#6f49b7]" />
            <span>Published to contestant app</span>
          </label>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setModalOpen(false);
                setEditingSchedule(null);
                saveMutation.reset();
              }}
            >
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={saveMutation.isPending}>
              {saveMutation.isPending
                ? 'Saving…'
                : editingSchedule
                  ? 'Save Changes'
                  : 'Create Milestone'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Upsert Content Modal */}
      <ModalDialog
        open={contentModalOpen}
        onClose={() => {
          setContentModalOpen(false);
          setEditingContentSlug(null);
          contentMutation.reset();
        }}
        title={
          editingContentSlug ? 'Edit Editorial Content Block' : 'Publish Editorial Content Block'
        }
        eyebrow="CONTENT_MANAGE"
      >
        <form
          onSubmit={contentForm.handleSubmit((v) => contentMutation.mutate(v))}
          className="space-y-4"
        >
          {contentMutation.isError && (
            <AlertBanner tone="danger" title="Unable to save editorial content">
              {getErrorMessage(contentMutation.error)}
            </AlertBanner>
          )}
          <FormField
            label="Title"
            htmlFor="cnt-title"
            error={contentForm.formState.errors.title?.message}
            required
          >
            <TextInput
              id="cnt-title"
              placeholder="Grand Finale Dress Code & Guidelines"
              {...contentForm.register('title', {
                onChange: (event) => {
                  const nextTitle = event.target.value as string;
                  if (!contentSlugEditedRef.current) {
                    contentForm.setValue('slug', slugifyLabel(nextTitle), {
                      shouldValidate: false,
                    });
                  }
                },
              })}
            />
          </FormField>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField
              label="Slug"
              htmlFor="cnt-slug"
              hint={
                editingContentSlug ? 'Existing block slug' : 'Auto-generated from title; editable.'
              }
              error={contentForm.formState.errors.slug?.message}
              required
            >
              <TextInput
                id="cnt-slug"
                placeholder="about-edition"
                readOnly={Boolean(editingContentSlug)}
                {...contentForm.register('slug', {
                  onChange: () => {
                    contentSlugEditedRef.current = true;
                  },
                })}
              />
            </FormField>
            <FormField
              label="Content type"
              htmlFor="cnt-type"
              error={contentForm.formState.errors.contentType?.message}
              required
            >
              <StudioDropdown
                id="cnt-type"
                ariaLabel="Content type"
                value={contentForm.watch('contentType') || 'ANNOUNCEMENT'}
                onChange={(val) =>
                  contentForm.setValue('contentType', val, {
                    shouldValidate: true,
                    shouldDirty: true,
                  })
                }
                options={CONTENT_TYPE_OPTIONS}
              />
            </FormField>
          </div>
          <FormField
            label="Content body"
            htmlFor="cnt-body"
            error={contentForm.formState.errors.summary?.message}
            required
          >
            <TextAreaField
              id="cnt-body"
              rows={4}
              placeholder="Markdown or editorial copy…"
              {...contentForm.register('summary')}
            />
          </FormField>
          <label className="flex items-center gap-2 text-xs font-medium text-[#211b2b]">
            <input
              type="checkbox"
              {...contentForm.register('published')}
              className="accent-[#6f49b7]"
            />
            <span>Published</span>
          </label>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setContentModalOpen(false);
                setEditingContentSlug(null);
                contentMutation.reset();
              }}
            >
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={contentMutation.isPending}>
              {contentMutation.isPending ? 'Saving…' : 'Save Content'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}

export function EventsScheduleWorkspace() {
  return (
    <Suspense fallback={<LoadingSkeleton className="h-96" />}>
      <EventsScheduleWorkspaceInner />
    </Suspense>
  );
}
