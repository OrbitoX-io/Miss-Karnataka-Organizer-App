'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { CalendarDays, Clock, Edit3, FileText, List, MapPin, Plus } from 'lucide-react';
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
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DateField,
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

const scheduleSchema = z.object({
  title: z.string().trim().min(2),
  description: z.string().optional(),
  scheduleType: z.string().trim().min(2),
  startsAt: z.string().min(10),
  endsAt: z.string().min(10),
  venueDetails: z.string().optional(),
  published: z.boolean().optional(),
});

const contentSchema = z.object({
  slug: z.string().trim().min(2),
  contentType: z.string().trim().min(2),
  title: z.string().trim().min(2),
  summary: z.string().trim().min(2),
  published: z.boolean().optional(),
});

export function EventsScheduleWorkspace() {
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

  const canReadAdminSchedules = hasCapability('EVENT_READ');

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
      description: '',
      scheduleType: 'AUDITION',
      startsAt: '',
      endsAt: '',
      venueDetails: '',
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
    setEditingSchedule(null);
    form.reset({
      title: '',
      description: '',
      scheduleType: 'AUDITION',
      startsAt: '',
      endsAt: '',
      venueDetails: '',
      published: true,
    });
    setModalOpen(true);
  };

  const openEditModal = (item: EventScheduleRecord) => {
    setEditingSchedule(item);
    form.reset({
      title: item.title,
      description: item.description ?? '',
      scheduleType: item.scheduleType,
      startsAt: formatIstDateTimeInput(item.startsAt),
      endsAt: formatIstDateTimeInput(item.endsAt),
      venueDetails: item.venueDetails ?? '',
      published: item.published,
    });
    setModalOpen(true);
  };

  const openNewContentModal = () => {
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
      const startsAtIso = parseIstDateTimeInput(v.startsAt);
      const endsAtIso = parseIstDateTimeInput(v.endsAt);
      if (!startsAtIso || !endsAtIso) {
        throw new Error('Provide valid IST start and end timestamps.');
      }
      if (new Date(endsAtIso) < new Date(startsAtIso)) {
        throw new Error('End time must be after or equal to start time.');
      }
      if (editingSchedule) {
        return eventsService.updateSchedule(selectedEditionId!, editingSchedule.id, {
          title: v.title,
          description: v.description?.trim() ?? '',
          scheduleType: v.scheduleType,
          startsAt: startsAtIso,
          endsAt: endsAtIso,
          venueDetails: v.venueDetails?.trim() ?? '',
          published: Boolean(v.published),
        });
      }
      return eventsService.createSchedule(selectedEditionId!, {
        title: v.title,
        description: v.description?.trim() || undefined,
        scheduleType: v.scheduleType,
        startsAt: startsAtIso,
        endsAt: endsAtIso,
        venueDetails: v.venueDetails?.trim() || undefined,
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
    mutationFn: (v: z.infer<typeof contentSchema>) =>
      eventsService.upsertContent(selectedEditionId!, {
        slug: v.slug,
        contentType: v.contentType,
        title: v.title,
        bodyJson: { markdown: v.summary },
        published: Boolean(v.published),
      }),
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
      <PageHeader
        eyebrow={
          selectedEdition ? `${selectedEdition.editionLabel} · ASIA/KOLKATA (IST)` : 'SCHEDULE'
        }
        title="Events & Schedule"
        description="Publish auditions, bootcamp sessions, editorial updates, and the Grand State Finale directly to the contestant app."
        actions={
          <>
            <PermissionGate capability="CONTENT_MANAGE">
              <SecondaryButton type="button" onClick={openNewContentModal}>
                <FileText className="h-3.5 w-3.5" />
                Publish Content Block
              </SecondaryButton>
            </PermissionGate>
            <PermissionGate capability="SCHEDULE_MANAGE">
              <PrimaryButton type="button" onClick={openCreateModal}>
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
        <div className="space-y-5">
          {/* View Mode Switcher */}
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="inline-flex rounded-xl border border-[var(--line)] bg-white p-1">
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
                  className={`inline-flex items-center gap-1.5 rounded-lg px-3.5 py-1.5 text-xs font-semibold transition-colors ${
                    viewMode === key
                      ? 'bg-[#28192F] text-[#FFF7E8]'
                      : 'text-[#5E4A68] hover:bg-[#FAF7FB]'
                  }`}
                >
                  <Icon className="h-3.5 w-3.5" />
                  {label}
                </button>
              ))}
            </div>
            <div className="flex flex-wrap items-center gap-3">
              <SelectField
                aria-label="Filter schedule publication status"
                value={publishedFilter}
                onChange={(e) => {
                  setPublishedFilter(e.target.value as '' | 'true' | 'false');
                  setCursorStack([]);
                }}
                className="h-9 w-40 py-1 text-xs"
              >
                <option value="">All schedules</option>
                <option value="true">Published only</option>
                <option value="false">Drafts only</option>
              </SelectField>
              <span className="text-xs text-[var(--muted)]">
                All timestamps rendered in <code>{scheduleTimezone}</code>
              </span>
            </div>
          </div>

          {viewMode === 'content' ? (
            <PanelCard
              title="Editorial content & FAQ blocks"
              subtitle="Create or edit public announcements, editorial pages, and contestant FAQs."
              action={
                <PermissionGate capability="CONTENT_MANAGE">
                  <SecondaryButton
                    type="button"
                    onClick={openNewContentModal}
                    className="px-3 py-1.5 text-[11px]"
                  >
                    <Plus className="h-3.5 w-3.5" />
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
                      className="flex flex-col justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4 sm:flex-row sm:items-center"
                    >
                      <div className="space-y-1">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="rounded-full bg-[#F1EBF7] px-2.5 py-0.5 text-[10px] font-bold text-[#6E4A97]">
                            {block.contentType}
                          </span>
                          <StatusBadge
                            status={block.published ? 'VERIFIED' : 'DRAFT'}
                            label={block.published ? 'Published' : 'Draft'}
                          />
                          <span className="font-mono text-[10px] text-[var(--muted)]">
                            /{block.slug}
                          </span>
                        </div>
                        <h3 className="font-editorial m-0 text-lg font-semibold text-[var(--ink)]">
                          {block.title}
                        </h3>
                        <p className="m-0 text-[11px] text-[var(--muted)]">
                          Updated {formatIstDateTime(block.updatedAt)}
                        </p>
                      </div>
                      <PermissionGate capability="CONTENT_MANAGE">
                        <SecondaryButton
                          type="button"
                          onClick={() => openEditContentModal(block)}
                          className="shrink-0 px-3 py-1.5 text-[11px]"
                        >
                          <Edit3 className="h-3.5 w-3.5" />
                          Edit Content
                        </SecondaryButton>
                      </PermissionGate>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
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
            <PanelCard title="Edition milestone timeline">
              <div className="relative space-y-6 border-l-2 border-[#E3D7EC] pl-6">
                {schedules.map((item) => {
                  const dt = formatIstMonthDay(item.startsAt);
                  return (
                    <div key={item.id} className="relative">
                      <span className="absolute -left-[31px] top-1.5 h-3.5 w-3.5 rounded-full border-2 border-white bg-[#7955A5]" />
                      <div className="flex flex-col justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4 sm:flex-row sm:items-center">
                        <div className="space-y-1">
                          <div className="flex flex-wrap items-center gap-2">
                            <span className="rounded-full bg-[#F1EBF7] px-2.5 py-0.5 text-[10px] font-bold text-[#6E4A97]">
                              {item.scheduleType}
                            </span>
                            <StatusBadge
                              status={item.published ? 'VERIFIED' : 'DRAFT'}
                              label={item.published ? 'Published' : 'Draft'}
                            />
                          </div>
                          <h3 className="font-editorial m-0 text-xl font-semibold text-[var(--ink)]">
                            {item.title}
                          </h3>
                          {item.description && (
                            <p className="m-0 text-xs text-[var(--muted)]">{item.description}</p>
                          )}
                          <p className="m-0 flex flex-wrap items-center gap-3 text-[11px] text-[#5C4E63]">
                            <span>
                              {formatIstDateTime(item.startsAt)} → {formatIstDateTime(item.endsAt)}
                            </span>
                            {item.venueDetails && (
                              <span className="inline-flex items-center gap-1">
                                <MapPin className="h-3 w-3 text-[#7955A5]" />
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
                              className="px-2.5 py-1.5 text-[11px]"
                            >
                              <Edit3 className="h-3.5 w-3.5" />
                              Edit
                            </SecondaryButton>
                          </PermissionGate>
                          <div className="flex h-14 w-14 shrink-0 flex-col items-center justify-center rounded-xl bg-[#28192F] text-[#F2DFB8]">
                            <span className="text-[9px] font-bold">{dt.month}</span>
                            <strong className="font-editorial text-xl leading-none">
                              {dt.day}
                            </strong>
                          </div>
                        </div>
                      </div>
                    </div>
                  );
                })}
              </div>
            </PanelCard>
          ) : viewMode === 'calendar' ? (
            <div className="space-y-5">
              {groupedByMonth.map(([monthLabel, items]) => (
                <PanelCard key={monthLabel} title={monthLabel}>
                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                    {items.map((item) => {
                      const dt = formatIstMonthDay(item.startsAt);
                      return (
                        <div
                          key={item.id}
                          className="flex items-start gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4"
                        >
                          <div className="flex h-12 w-11 shrink-0 flex-col items-center justify-center rounded-lg bg-[#F1EBF7] text-[#7955A5]">
                            <span className="text-[9px] font-bold">{dt.month}</span>
                            <strong className="font-editorial text-lg leading-none">
                              {dt.day}
                            </strong>
                          </div>
                          <div className="min-w-0">
                            <p className="m-0 font-semibold text-sm text-[var(--ink)]">
                              {item.title}
                            </p>
                            <p className="mt-1 mb-0 text-[11px] text-[var(--muted)]">
                              {dt.time} · {item.venueDetails || item.scheduleType}
                            </p>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </PanelCard>
              ))}
            </div>
          ) : (
            <PanelCard title="All schedule items" noPadding>
              <div className="overflow-x-auto px-5 py-4">
                <table className="w-full min-w-[600px] border-collapse text-left text-xs">
                  <thead>
                    <tr className="border-b border-[var(--line)] bg-[#F8F5F9] text-[10px] font-bold tracking-wider text-[#8E8193] uppercase">
                      <th className="px-3 py-2.5">Title</th>
                      <th className="px-3 py-2.5">Type</th>
                      <th className="px-3 py-2.5">Status</th>
                      <th className="px-3 py-2.5">Starts (IST)</th>
                      <th className="px-3 py-2.5">Ends (IST)</th>
                      <th className="px-3 py-2.5">Venue</th>
                      <th className="px-3 py-2.5 text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#F0ECF1]">
                    {schedules.map((s) => (
                      <tr key={s.id}>
                        <td className="px-3 py-3 font-semibold text-[var(--ink)]">{s.title}</td>
                        <td className="px-3 py-3">{s.scheduleType}</td>
                        <td className="px-3 py-3">
                          <StatusBadge
                            status={s.published ? 'VERIFIED' : 'DRAFT'}
                            label={s.published ? 'Published' : 'Draft'}
                          />
                        </td>
                        <td className="px-3 py-3 tabular-nums">{formatIstDateTime(s.startsAt)}</td>
                        <td className="px-3 py-3 tabular-nums">{formatIstDateTime(s.endsAt)}</td>
                        <td className="px-3 py-3 text-[var(--muted)]">{s.venueDetails || '—'}</td>
                        <td className="px-3 py-3 text-right">
                          <PermissionGate capability="SCHEDULE_MANAGE">
                            <SecondaryButton
                              type="button"
                              onClick={() => openEditModal(s)}
                              className="px-2.5 py-1 text-[11px]"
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
            </PanelCard>
          )}
          {viewMode !== 'content' && (cursorStack.length > 0 || nextScheduleCursor) && (
            <div className="flex items-center justify-end gap-2">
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
                disabled={!nextScheduleCursor}
                onClick={() => {
                  if (nextScheduleCursor) {
                    setCursorStack((prev) => [...prev, nextScheduleCursor]);
                  }
                }}
                className="px-3 py-1.5 text-xs"
              >
                Next page
              </SecondaryButton>
            </div>
          )}
        </div>
      )}

      {/* Add / Edit Schedule Milestone Modal */}
      <ModalDialog
        open={modalOpen}
        onClose={() => {
          setModalOpen(false);
          setEditingSchedule(null);
        }}
        title={editingSchedule ? 'Edit Event Schedule Item' : 'Create Event Schedule Item'}
        eyebrow="SCHEDULE_MANAGE"
      >
        <form onSubmit={form.handleSubmit((v) => saveMutation.mutate(v))} className="space-y-4">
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
            <FormField
              label="Schedule type"
              htmlFor="ev-type"
              error={form.formState.errors.scheduleType?.message}
              required
            >
              <SelectField id="ev-type" {...form.register('scheduleType')}>
                <option value="AUDITION">AUDITION</option>
                <option value="TALENT_ROUND">TALENT_ROUND</option>
                <option value="BOOTCAMP">BOOTCAMP</option>
                <option value="FINALE">FINALE</option>
                <option value="GENERAL">GENERAL</option>
              </SelectField>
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
          <label className="flex items-center gap-2 text-xs font-medium text-[var(--ink)]">
            <input type="checkbox" {...form.register('published')} className="accent-[#7955A5]" />
            <span>Published to contestant app</span>
          </label>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setModalOpen(false);
                setEditingSchedule(null);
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
              <SelectField id="cnt-type" {...contentForm.register('contentType')}>
                <option value="ANNOUNCEMENT">ANNOUNCEMENT</option>
                <option value="EDITORIAL">EDITORIAL</option>
                <option value="FAQ">FAQ</option>
              </SelectField>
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
          <label className="flex items-center gap-2 text-xs font-medium text-[var(--ink)]">
            <input
              type="checkbox"
              {...contentForm.register('published')}
              className="accent-[#7955A5]"
            />
            <span>Published</span>
          </label>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setContentModalOpen(false);
                setEditingContentSlug(null);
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
