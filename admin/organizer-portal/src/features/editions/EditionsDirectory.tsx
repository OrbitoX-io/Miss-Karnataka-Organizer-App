'use client';

import React, { useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  ArrowUpRight,
  CheckCircle2,
  Clock,
  Copy,
  Crown,
  Plus,
  Search,
  Sparkles,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { editionsService } from '../../services/editions.service';
import { eventsService } from '../../services/events.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { PageantEdition } from '../../services/api/types';
import {
  deriveEditionLabelFromTitle,
  formatIstDateTime,
  parseIstDateTimeInput,
  slugifyLabel,
} from '../../lib/format';
import { CrownMark } from '../../components/branding/BrandMarks';
import { PageantCalendarPanel } from '../../components/calendar/PageantCalendarPanel';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import {
  EmptyState,
  ErrorState,
  LoadingSkeleton,
  AlertBanner,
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
  FilterPillGroup,
  GlassPanel,
  SetupProgressCard,
  StudioDropdown,
  StudioPageHeader,
  StudioStatCard,
} from '../../components/studio/StudioPrimitives';
import { computeEditionReadiness } from '../overview/overview-utils';

type EditionFilter = 'all' | 'live' | 'draft' | 'completed';
type EditionSort = 'newest' | 'oldest' | 'name';

const createEditionSchema = z
  .object({
    title: z.string().trim().min(3, 'Title must be at least 3 characters.'),
    editionLabel: z.string().trim().min(2, 'Edition label is required.'),
    publicSlug: z
      .string()
      .trim()
      .min(3, 'Slug must be at least 3 characters.')
      .regex(/^[a-z0-9-]+$/, 'Use lowercase letters, numbers, and hyphens only.'),
    registrationOpensAt: z.string().optional(),
    registrationClosesAt: z.string().optional(),
    description: z.string().optional(),
    tagline: z.string().optional(),
    publicInformation: z.string().optional(),
    supportEmail: z.string().optional(),
    supportPhone: z.string().optional(),
    initializeStarterSetup: z.boolean().optional(),
  })
  .superRefine((values, ctx) => {
    const opensIso = parseIstDateTimeInput(values.registrationOpensAt);
    const closesIso = parseIstDateTimeInput(values.registrationClosesAt);
    if (opensIso && closesIso && new Date(closesIso) < new Date(opensIso)) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['registrationClosesAt'],
        message: 'Closing date must be after or equal to opening date.',
      });
    }
  });

type CreateEditionForm = z.infer<typeof createEditionSchema>;

function matchesFilter(edition: PageantEdition, filter: EditionFilter): boolean {
  if (filter === 'all') return true;
  if (filter === 'live') {
    return (
      edition.state === 'REGISTRATION_OPEN' ||
      edition.state === 'IN_PROGRESS' ||
      edition.state === 'SCHEDULED'
    );
  }
  if (filter === 'draft') {
    return edition.state === 'DRAFT';
  }
  return (
    edition.state === 'COMPLETED' ||
    edition.state === 'ARCHIVED' ||
    edition.state === 'REGISTRATION_CLOSED'
  );
}

function extractEditionYear(edition: PageantEdition): number {
  const match = /\b(20\d{2})\b/.exec(`${edition.title} ${edition.editionLabel}`);
  if (match) return Number(match[1]);
  return new Date(edition.createdAt).getFullYear();
}

export function EditionsDirectory() {
  const { hasCapability } = useAuth();
  const { editions, selectedEdition, isLoading, error, refetchEditions, selectEdition } =
    useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [filter, setFilter] = useState<EditionFilter>('all');
  const [search, setSearch] = useState('');
  const [sortBy, setSortBy] = useState<EditionSort>('newest');
  const [modalOpen, setModalOpen] = useState(false);
  const labelManuallyEditedRef = useRef(false);
  const slugManuallyEditedRef = useRef(false);

  const canReadEvents = hasCapability('EVENT_READ');
  const canReadStages = hasCapability('SELECTION_READ');
  const canCreateSchedule = hasCapability('SCHEDULE_MANAGE');

  const focusEdition = selectedEdition ?? editions[0] ?? null;
  const focusEditionId = focusEdition?.id ?? null;

  const adminSchedulesQuery = useQuery({
    queryKey: ['admin', 'schedules', focusEditionId, 'editions-rail'],
    queryFn: () => eventsService.listSchedules(focusEditionId!, { limit: 100 }),
    enabled: Boolean(focusEditionId) && canReadEvents,
  });

  const publicSchedulesQuery = useQuery({
    queryKey: ['public', 'schedules', focusEditionId],
    queryFn: () => eventsService.listPublishedSchedules(focusEditionId!),
    enabled: Boolean(focusEditionId) && !canReadEvents,
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', focusEditionId],
    queryFn: () => selectionService.listStages(focusEditionId!),
    enabled: Boolean(focusEditionId) && canReadStages,
  });

  const form = useForm<CreateEditionForm>({
    resolver: zodResolver(createEditionSchema),
    defaultValues: {
      title: '',
      editionLabel: '',
      publicSlug: '',
      registrationOpensAt: '',
      registrationClosesAt: '',
      description: '',
      tagline: '',
      publicInformation: '',
      supportEmail: '',
      supportPhone: '',
      initializeStarterSetup: true,
    },
  });

  const createMutation = useMutation({
    mutationFn: (values: CreateEditionForm) =>
      editionsService.createEvent({
        title: values.title,
        editionLabel: values.editionLabel.trim() || undefined,
        publicSlug: values.publicSlug.trim() || undefined,
        registrationOpensAt: parseIstDateTimeInput(values.registrationOpensAt),
        registrationClosesAt: parseIstDateTimeInput(values.registrationClosesAt),
        description: values.description?.trim() || undefined,
        tagline: values.tagline?.trim() || undefined,
        publicInformation: values.publicInformation?.trim() || undefined,
        supportEmail: values.supportEmail?.trim() || undefined,
        supportPhone: values.supportPhone?.trim() || undefined,
        initializeStarterSetup: values.initializeStarterSetup ?? false,
      }),
    onSuccess: async (created) => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] });
      selectEdition(created.id);
      setModalOpen(false);
      labelManuallyEditedRef.current = false;
      slugManuallyEditedRef.current = false;
      form.reset();
      notify({
        title: 'Edition created',
        description: `${created.title} (${created.editionLabel}) initialized in DRAFT state.`,
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'Failed to create edition',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const openCreateFromTemplate = (source?: PageantEdition) => {
    createMutation.reset();
    labelManuallyEditedRef.current = Boolean(source);
    slugManuallyEditedRef.current = Boolean(source);
    if (source) {
      form.reset({
        title: `${source.title} (Next)`,
        editionLabel: `${source.editionLabel} Copy`,
        publicSlug: `${source.publicSlug}-copy`,
        registrationOpensAt: '',
        registrationClosesAt: '',
        description: '',
        tagline: '',
        publicInformation: '',
        supportEmail: '',
        supportPhone: '',
        initializeStarterSetup: true,
      });
    } else {
      form.reset({
        title: '',
        editionLabel: '',
        publicSlug: '',
        registrationOpensAt: '',
        registrationClosesAt: '',
        description: '',
        tagline: '',
        publicInformation: '',
        supportEmail: '',
        supportPhone: '',
        initializeStarterSetup: true,
      });
    }
    setModalOpen(true);
  };

  const summary = useMemo(() => {
    const live = editions.filter((e) => matchesFilter(e, 'live')).length;
    const draft = editions.filter((e) => matchesFilter(e, 'draft')).length;
    const completed = editions.filter((e) => matchesFilter(e, 'completed')).length;
    return { total: editions.length, live, draft, completed };
  }, [editions]);

  const filteredEditions = useMemo(() => {
    const q = search.trim().toLowerCase();
    const list = editions.filter((edition) => {
      if (!matchesFilter(edition, filter)) return false;
      if (!q) return true;
      return (
        edition.title.toLowerCase().includes(q) ||
        edition.editionLabel.toLowerCase().includes(q) ||
        edition.publicSlug.toLowerCase().includes(q)
      );
    });
    return [...list].sort((a, b) => {
      if (sortBy === 'name') {
        return a.title.localeCompare(b.title);
      }
      const yearDiff = extractEditionYear(a) - extractEditionYear(b);
      if (yearDiff !== 0) {
        return sortBy === 'oldest' ? yearDiff : -yearDiff;
      }
      const timeDiff = new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime();
      return sortBy === 'oldest' ? timeDiff : -timeDiff;
    });
  }, [editions, filter, search, sortBy]);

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

  const focusReadiness = useMemo(() => {
    if (!focusEdition) return null;
    const stageCount = stagesQuery.data?.length ?? focusEdition.selectionStageCount ?? 0;
    const publishedCount =
      typeof focusEdition.publishedScheduleCount === 'number'
        ? focusEdition.publishedScheduleCount
        : schedules.filter((s) => s.published).length;
    return computeEditionReadiness(focusEdition, stageCount, publishedCount);
  }, [focusEdition, stagesQuery.data?.length, schedules]);

  const rightRail =
    !isLoading && editions.length === 0 ? undefined : (
      <>
        <SetupProgressCard
          title="Setup progress"
          edition={focusEdition}
          steps={focusReadiness?.steps ?? []}
          percentage={focusReadiness?.percentage ?? 0}
          completedCount={focusReadiness?.completedCount ?? 0}
          totalCount={focusReadiness?.totalCount ?? 5}
          detailHref={focusEdition ? `/editions/${focusEdition.id}` : undefined}
          detailLabel="View checklist"
        />
        <PageantCalendarPanel
          schedules={schedules}
          isLoading={schedulesLoading}
          error={schedulesError}
          onRetry={refetchSchedules}
          timezone={focusEdition?.timezone || 'Asia/Kolkata'}
          subtitle="Registration calendar"
          eventsHeading="Next milestones"
          registrationClosesAt={focusEdition?.registrationClosesAt}
          canCreateSchedule={canCreateSchedule}
          showCreateButton={false}
        />
      </>
    );

  return (
    <OrganizerAppShell section="Pageant Editions" rightRail={rightRail}>
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow="ANNUAL EDITION LIFECYCLE"
          title="Pageant Editions"
          description="Create, configure, publish, and archive annual Miss Karnataka editions with immutable eligibility and fee snapshots."
          actions={
            <PermissionGate capability="EVENT_CREATE">
              <button
                type="button"
                onClick={() => openCreateFromTemplate()}
                className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
              >
                <Plus className="h-3.5 w-3.5" aria-hidden="true" />
                <span>Create Edition</span>
              </button>
            </PermissionGate>
          }
        />

        {/* 4 Summary Stat Tiles */}
        <section aria-label="Edition summary" className="grid grid-cols-2 gap-2.5 lg:grid-cols-4">
          <StudioStatCard
            label="Total editions"
            value={String(summary.total).padStart(2, '0')}
            icon={<Crown className="h-4 w-4" />}
            tone="violet"
            loading={isLoading}
          />
          <StudioStatCard
            label="Currently active"
            value={String(summary.live).padStart(2, '0')}
            icon={<Sparkles className="h-4 w-4" />}
            tone="green"
            loading={isLoading}
          />
          <StudioStatCard
            label="In preparation"
            value={String(summary.draft).padStart(2, '0')}
            icon={<Clock className="h-4 w-4" />}
            tone="amber"
            loading={isLoading}
          />
          <StudioStatCard
            label="Completed"
            value={String(summary.completed).padStart(2, '0')}
            icon={<CheckCircle2 className="h-4 w-4" />}
            tone="rose"
            loading={isLoading}
          />
        </section>

        {error ? (
          <ErrorState error={error} onRetry={refetchEditions} />
        ) : isLoading ? (
          <GlassPanel title="Your editions" subtitle="Loading pageant editions…">
            <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
              <LoadingSkeleton className="h-60" />
              <LoadingSkeleton className="h-60" />
            </div>
          </GlassPanel>
        ) : editions.length === 0 ? (
          <EmptyState
            showPalace
            title="No Miss Karnataka editions found"
            description="Initialize an annual edition to begin configuring eligibility rules, registration fees, sponsors, and schedules."
            action={
              <PermissionGate capability="EVENT_CREATE">
                <PrimaryButton type="button" onClick={() => openCreateFromTemplate()}>
                  <Plus className="h-4 w-4" />
                  Create First Edition
                </PrimaryButton>
              </PermissionGate>
            }
          />
        ) : (
          <GlassPanel
            className="overflow-visible"
            title="Your editions"
            subtitle="Choose an edition to open its workspace."
            action={
              <FilterPillGroup<EditionFilter>
                ariaLabel="Filter editions"
                value={filter}
                onChange={setFilter}
                options={[
                  { value: 'all', label: 'All editions', count: summary.total },
                  { value: 'live', label: 'Active', count: summary.live },
                  { value: 'draft', label: 'Draft', count: summary.draft },
                  { value: 'completed', label: 'Completed', count: summary.completed },
                ]}
              />
            }
          >
            {/* Search & Sort Controls */}
            <div className="mb-3.5 flex flex-col gap-2 sm:flex-row">
              <label className="relative flex flex-1 items-center">
                <Search
                  className="pointer-events-none absolute left-3 h-3.5 w-3.5 text-[#aaa1b7]"
                  aria-hidden="true"
                />
                <input
                  type="search"
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  placeholder="Search by edition name, label, or slug…"
                  aria-label="Search editions"
                  className="h-9 w-full rounded-[12px] border border-[#eee9f4] bg-[#faf8fd]/90 pr-3 pl-9 text-[11px] text-[#272038] placeholder:text-[#aaa1b7] focus:border-[#c7b2e4] focus:bg-white focus:outline-none"
                />
              </label>
              <StudioDropdown
                ariaLabel="Sort editions"
                value={sortBy}
                onChange={(val) => setSortBy(val as EditionSort)}
                options={[
                  { value: 'newest', label: 'Newest first' },
                  { value: 'oldest', label: 'Oldest first' },
                  { value: 'name', label: 'Name A–Z' },
                ]}
                className="w-full sm:w-40"
                menuAlign="right"
              />
            </div>

            {filteredEditions.length === 0 ? (
              <div className="rounded-2xl border border-dashed border-[var(--lav-line)] bg-[#faf8fd] px-4 py-8 text-center">
                <p className="m-0 text-xs font-medium text-[#8d879e]">
                  No editions match your search or filter.
                </p>
                <button
                  type="button"
                  onClick={() => {
                    setFilter('all');
                    setSearch('');
                  }}
                  className="mt-3 rounded-lg border border-[#e3d7f3] bg-white px-3 py-1.5 text-[11px] font-bold text-[#6f49b7] hover:bg-[#f4effb]"
                >
                  Clear filters
                </button>
              </div>
            ) : (
              <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                {filteredEditions.map((edition) => {
                  const isFeatured = edition.id === focusEditionId;
                  const readiness = computeEditionReadiness(
                    edition,
                    edition.selectionStageCount ?? 0,
                    edition.publishedScheduleCount ?? 0,
                  );

                  return (
                    <article
                      key={edition.id}
                      className={`group relative flex flex-col justify-between overflow-hidden rounded-[19px] border p-4 transition-all hover:-translate-y-0.5 hover:border-[#e1d3f2] hover:shadow-[0_13px_27px_rgba(91,70,143,0.1)] ${
                        isFeatured
                          ? 'border-[#e7dcf6] bg-gradient-to-br from-white to-[#f8f2ff]'
                          : 'border-[#f0eaf5] bg-gradient-to-br from-white/95 to-[#faf7ff]/95'
                      }`}
                    >
                      <Sparkles
                        className="pointer-events-none absolute top-3 right-3 h-9 w-9 text-[#d8c5ef]/45"
                        aria-hidden="true"
                      />

                      <div className="relative z-10 min-w-0">
                        <div className="flex items-center justify-between gap-2">
                          <span className="flex h-9 w-9 items-center justify-center rounded-[12px] bg-[#211a2b] p-1.5 shadow-[0_6px_14px_rgba(35,25,48,0.14)]">
                            <CrownMark className="h-5 w-6" />
                          </span>
                          <StatusBadge status={edition.state} />
                        </div>

                        <h2 className="m-0 mt-3 truncate text-[17px] font-extrabold tracking-[-0.03em] text-[#272038]">
                          {edition.title}
                        </h2>
                        <p className="mt-0.5 mb-0 truncate font-mono text-[10.5px] text-[#a29aae]">
                          /{edition.publicSlug} · {edition.timezone}
                        </p>

                        <dl className="mt-3.5 grid grid-cols-2 gap-2.5 rounded-[13px] bg-[#f5f0fb]/80 p-3 text-[10.5px]">
                          <div>
                            <dt className="text-[9px] font-bold tracking-wider text-[#a29aae] uppercase">
                              Registration Opens
                            </dt>
                            <dd className="m-0 mt-1 font-bold text-[#5c526d]">
                              {edition.registrationOpensAt
                                ? formatIstDateTime(edition.registrationOpensAt)
                                : 'Not scheduled'}
                            </dd>
                          </div>
                          <div>
                            <dt className="text-[9px] font-bold tracking-wider text-[#a29aae] uppercase">
                              Registration Closes
                            </dt>
                            <dd className="m-0 mt-1 font-bold text-[#5c526d]">
                              {edition.registrationClosesAt
                                ? formatIstDateTime(edition.registrationClosesAt)
                                : 'Not scheduled'}
                            </dd>
                          </div>
                          <div>
                            <dt className="text-[9px] font-bold tracking-wider text-[#a29aae] uppercase">
                              Eligibility Rules
                            </dt>
                            <dd
                              className={`m-0 mt-1 font-bold ${
                                edition.activeEligibilityVersionId
                                  ? 'text-[#479b7a]'
                                  : 'text-[#be8b46]'
                              }`}
                            >
                              {edition.activeEligibilityVersionId ? 'Published' : 'Not published'}
                            </dd>
                          </div>
                          <div>
                            <dt className="text-[9px] font-bold tracking-wider text-[#a29aae] uppercase">
                              Registration Fee
                            </dt>
                            <dd
                              className={`m-0 mt-1 font-bold ${
                                edition.activeFeeVersionId ? 'text-[#479b7a]' : 'text-[#be8b46]'
                              }`}
                            >
                              {edition.activeFeeVersionId ? 'Active' : 'Not configured'}
                            </dd>
                          </div>
                        </dl>

                        <div className="mt-3.5">
                          <div className="mb-1.5 flex items-center justify-between text-[10px] text-[#8e849b]">
                            <span>Edition setup</span>
                            <b className="font-bold text-[#6f49b7] tabular-nums">
                              {readiness.percentage}%
                            </b>
                          </div>
                          <div className="h-1.5 w-full overflow-hidden rounded-full bg-[#eee8f4]">
                            <div
                              className="h-full rounded-full bg-gradient-to-r from-[#ae91df] to-[#8056c7]"
                              style={{ width: `${readiness.percentage}%` }}
                            />
                          </div>
                        </div>
                      </div>

                      <div className="relative z-10 mt-3.5 flex flex-wrap items-center justify-between gap-2 border-t border-[#f0eaf5] pt-3">
                        <PermissionGate capability="EVENT_CREATE">
                          <button
                            type="button"
                            onClick={() => openCreateFromTemplate(edition)}
                            className="inline-flex items-center gap-1.5 border-0 bg-transparent px-0 py-1 text-[10.5px] font-bold text-[#8a7ca0] transition-colors hover:text-[#6f49b7]"
                          >
                            <Copy className="h-3.5 w-3.5" aria-hidden="true" />
                            <span>Duplicate template</span>
                          </button>
                        </PermissionGate>
                        <Link
                          href={`/editions/${edition.id}`}
                          onClick={() => selectEdition(edition.id)}
                          className="ml-auto inline-flex items-center gap-1.5 rounded-[10px] bg-[#2a2035] px-3 py-2 text-[10.5px] font-bold text-white no-underline shadow-[0_5px_12px_rgba(42,32,53,0.12)] transition-colors hover:bg-[#3e2f50]"
                        >
                          <span>
                            {edition.state === 'COMPLETED' || edition.state === 'ARCHIVED'
                              ? 'View archive'
                              : 'Open workspace'}
                          </span>
                          <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
                        </Link>
                      </div>
                    </article>
                  );
                })}
              </div>
            )}
          </GlassPanel>
        )}
      </div>

      <ModalDialog
        open={modalOpen}
        onClose={() => {
          setModalOpen(false);
          createMutation.reset();
        }}
        title="Create Pageant Edition"
        eyebrow="EDITION SETUP"
        description="New editions start in DRAFT state until eligibility rules, fees, and schedule milestones are published."
      >
        <form
          onSubmit={form.handleSubmit((values) => createMutation.mutate(values))}
          className="space-y-4"
        >
          {createMutation.isError && (
            <AlertBanner tone="danger" title="Unable to create edition">
              {getErrorMessage(createMutation.error)}
            </AlertBanner>
          )}
          <FormField
            label="Edition title"
            htmlFor="ed-title"
            error={form.formState.errors.title?.message}
            required
          >
            <TextInput
              id="ed-title"
              placeholder="Miss Karnataka 2027"
              {...form.register('title', {
                onChange: (event) => {
                  const nextTitle = event.target.value as string;
                  if (!labelManuallyEditedRef.current) {
                    form.setValue('editionLabel', deriveEditionLabelFromTitle(nextTitle), {
                      shouldValidate: false,
                    });
                  }
                  if (!slugManuallyEditedRef.current) {
                    form.setValue('publicSlug', slugifyLabel(nextTitle), {
                      shouldValidate: false,
                    });
                  }
                },
              })}
            />
          </FormField>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <FormField
              label="Edition label"
              htmlFor="ed-label"
              hint="Auto-generated from title; editable."
              error={form.formState.errors.editionLabel?.message}
              required
            >
              <TextInput
                id="ed-label"
                placeholder="2027 Edition"
                {...form.register('editionLabel', {
                  onChange: () => {
                    labelManuallyEditedRef.current = true;
                  },
                })}
              />
            </FormField>
            <FormField
              label="Public URL slug"
              htmlFor="ed-slug"
              hint="Unique public web path identifier."
              error={form.formState.errors.publicSlug?.message}
              required
            >
              <TextInput
                id="ed-slug"
                placeholder="miss-karnataka-2027"
                {...form.register('publicSlug', {
                  onChange: () => {
                    slugManuallyEditedRef.current = true;
                  },
                })}
              />
            </FormField>
          </div>
          <FormField label="Tagline" htmlFor="ed-tagline">
             <TextInput id="ed-tagline" {...form.register('tagline')} />
          </FormField>
          <FormField label="Description" htmlFor="ed-description">
             <TextAreaField id="ed-description" {...form.register('description')} />
          </FormField>
          <FormField label="Public-facing information" htmlFor="ed-public-information">
             <TextAreaField id="ed-public-information" {...form.register('publicInformation')} />
          </FormField>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
             <FormField label="Contact email" htmlFor="ed-support-email">
               <TextInput id="ed-support-email" type="email" {...form.register('supportEmail')} />
             </FormField>
             <FormField label="Contact phone" htmlFor="ed-support-phone">
               <TextInput id="ed-support-phone" {...form.register('supportPhone')} />
             </FormField>
          </div>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <FormField
              label="Registration opens (IST)"
              htmlFor="ed-opens"
              error={form.formState.errors.registrationOpensAt?.message}
            >
              <DateField id="ed-opens" {...form.register('registrationOpensAt')} />
            </FormField>
            <FormField
              label="Registration closes (IST)"
              htmlFor="ed-closes"
              error={form.formState.errors.registrationClosesAt?.message}
            >
              <DateField id="ed-closes" {...form.register('registrationClosesAt')} />
            </FormField>
          </div>
          <label className="flex cursor-pointer items-start gap-2.5 rounded-xl border border-[#E5DCE8] bg-[#FAF7FB] px-3.5 py-3 text-xs">
            <input
              type="checkbox"
              {...form.register('initializeStarterSetup')}
              className="mt-0.5 h-3.5 w-3.5 rounded accent-[#7251ad]"
            />
            <span>
              <strong className="inline-flex items-center gap-1.5 font-semibold text-[var(--ink)]">
                <Sparkles className="h-3.5 w-3.5 text-[#8056c7]" />
                Initialize starter setup
              </strong>
              <span className="mt-0.5 block text-[11px] text-[var(--muted)]">
                Pre-creates Auditions, Bootcamp, and Grand Finale selection stages plus Title &amp;
                Gold sponsor tiers transactionally.
              </span>
            </span>
          </label>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={createMutation.isPending}>
              {createMutation.isPending ? 'Creating…' : 'Create Edition'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
