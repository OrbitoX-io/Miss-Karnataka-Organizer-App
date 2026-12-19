'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Award, Crown, Info, Layers, Plus, Search, Sparkles, Users } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { ApplicationListItem, SetStageResultDto } from '../../services/api/types';
import { deriveStageCode, getInitials } from '../../lib/format';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { KycStatusBadge, toCanonicalKycStatus } from '../../components/kyc/KycStatusBadge';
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
import { getContestantCodeSummary, humanizeEnum } from '../contestants/contestant-labels';

const createStageSchema = z.object({
  code: z.string().trim().min(2).max(64),
  name: z.string().trim().min(2).max(120),
  displayOrder: z.coerce.number().int().min(0),
  isFinalStage: z.boolean().optional(),
});

type CreateStageForm = z.infer<typeof createStageSchema>;

const STAGE_RESULTS: SetStageResultDto['result'][] = [
  'PENDING',
  'INVITED',
  'ATTENDED',
  'ADVANCED',
  'NOT_ADVANCED',
  'WITHDRAWN',
];

const FINAL_OUTCOMES: NonNullable<SetStageResultDto['finalOutcome']>[] = [
  'NONE',
  'WINNER',
  'RUNNER_UP',
  'TITLE_HOLDER',
  'NOT_SELECTED',
];

const REASON_CODE_PRESETS = [
  'JURY_SHORTLIST',
  'HIGH_SCORES',
  'FINALIST_SELECTED',
  'PANEL_RECOMMENDED',
  'WAITLISTED',
  'ABSENT_NO_SHOW',
];

const AVATAR_TONES = [
  'bg-gradient-to-br from-[#e7dafb] to-[#f6e1f2] text-[#654b8d]',
  'bg-gradient-to-br from-[#f7e3ef] to-[#f8e8d7] text-[#a16a8b]',
  'bg-gradient-to-br from-[#dfeafb] to-[#eee7fb] text-[#637cae]',
  'bg-gradient-to-br from-[#e1f2ec] to-[#f1edff] text-[#5d927d]',
  'bg-gradient-to-br from-[#f8e7d8] to-[#f7e5f0] text-[#a07862]',
  'bg-gradient-to-br from-[#e4e2fa] to-[#e0effa] text-[#6b70a7]',
] as const;

export function SelectionWorkspace() {
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const canReadDashboard = hasCapability('DASHBOARD_READ');
  const canConfigureEvent = hasCapability('EVENT_CONFIGURE');

  const [stageModalOpen, setStageModalOpen] = useState(false);
  const [selectedContestant, setSelectedContestant] = useState<ApplicationListItem | null>(null);
  const [stageFilter, setStageFilter] = useState<string>('ALL');
  const [stageIdFilter, setStageIdFilter] = useState<string>('');
  const [searchTerm, setSearchTerm] = useState('');
  const [cursor, setCursor] = useState<string | undefined>(undefined);
  const [cursorHistory, setCursorHistory] = useState<Array<string | undefined>>([]);
  const stageCodeManuallyEditedRef = useRef(false);

  const [targetStageId, setTargetStageId] = useState('');
  const [stageResult, setStageResult] = useState<SetStageResultDto['result']>('INVITED');
  const [finalOutcome, setFinalOutcome] =
    useState<NonNullable<SetStageResultDto['finalOutcome']>>('NONE');
  const [reasonCode, setReasonCode] = useState('');
  const [notes, setNotes] = useState('');

  useEffect(() => {
    setCursor(undefined);
    setCursorHistory([]);
    setTargetStageId('');
    setStageIdFilter('');
    setSelectedContestant(null);
  }, [selectedEditionId]);

  const stageForm = useForm<CreateStageForm>({
    resolver: zodResolver(createStageSchema),
    defaultValues: {
      code: '',
      name: '',
      displayOrder: 1,
      isFinalStage: false,
    },
  });

  const dashboardQuery = useQuery({
    queryKey: ['admin', 'dashboard', selectedEditionId],
    queryFn: () => applicationsService.getDashboard(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadDashboard,
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
  });

  const appsQuery = useQuery({
    queryKey: [
      'admin',
      'applications',
      selectedEditionId,
      'selection',
      searchTerm,
      stageIdFilter,
      cursor,
    ],
    queryFn: () =>
      applicationsService.listApplications(selectedEditionId!, {
        applicationState: 'SUBMITTED',
        selectionStageId: stageIdFilter || undefined,
        search: searchTerm.trim() || undefined,
        cursor,
        limit: 50,
      }),
    enabled: Boolean(selectedEditionId),
  });

  const createStageMutation = useMutation({
    mutationFn: (values: CreateStageForm) =>
      selectionService.createStage(selectedEditionId!, values),
    onSuccess: async (created) => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'stages', selectedEditionId] });
      setStageModalOpen(false);
      stageCodeManuallyEditedRef.current = false;
      stageForm.reset();
      notify({
        title: 'Selection stage added',
        description: `${created.name} (${created.code}) is now active for this edition.`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Unable to create stage', description: getErrorMessage(err), tone: 'error' }),
  });

  const setResultMutation = useMutation({
    mutationFn: () =>
      selectionService.setStageResult(selectedEditionId!, selectedContestant!.id, {
        stageId: targetStageId,
        result: stageResult,
        finalOutcome,
        reasonCode: reasonCode.trim() || undefined,
        notes: notes.trim() || undefined,
      }),
    onSuccess: async () => {
      await Promise.all([
        queryClient.invalidateQueries({
          queryKey: ['admin', 'applications', selectedEditionId],
        }),
        queryClient.invalidateQueries({
          queryKey: ['admin', 'dashboard', selectedEditionId],
        }),
      ]);
      setSelectedContestant(null);
      setReasonCode('');
      setNotes('');
      notify({ title: 'Selection decision recorded', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Selection update failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const stages = stagesQuery.data ?? [];
  const contestants = appsQuery.data?.items ?? [];
  const nextCursor = appsQuery.data?.nextCursor ?? null;

  const openAddStageModal = () => {
    const nextOrder = stages.length > 0 ? Math.max(...stages.map((s) => s.displayOrder)) + 1 : 1;
    stageCodeManuallyEditedRef.current = false;
    stageForm.reset({
      code: '',
      name: '',
      displayOrder: nextOrder,
      isFinalStage: false,
    });
    setStageModalOpen(true);
  };

  const filteredContestants = useMemo(() => {
    if (stageFilter === 'ALL') return contestants;
    if (stageFilter === 'UNASSIGNED') {
      return contestants.filter((c) => !c.currentSelectionResult);
    }
    return contestants.filter((c) => c.currentSelectionResult === stageFilter);
  }, [contestants, stageFilter]);

  const progressedCount = useMemo(
    () =>
      contestants.filter(
        (c) =>
          c.currentSelectionResult === 'INVITED' ||
          c.currentSelectionResult === 'ATTENDED' ||
          c.currentSelectionResult === 'ADVANCED',
      ).length,
    [contestants],
  );

  const finalOutcomeCount = useMemo(
    () => contestants.filter((c) => Boolean(c.finalOutcome && c.finalOutcome !== 'NONE')).length,
    [contestants],
  );

  const submittedTotal = dashboardQuery.data?.submittedCount ?? contestants.length;
  const statsLoading = stagesQuery.isLoading || appsQuery.isLoading;

  const openDecisionModal = (contestant: ApplicationListItem) => {
    setSelectedContestant(contestant);
    const preferredStage =
      contestant.currentSelectionStageId &&
      stages.some((s) => s.id === contestant.currentSelectionStageId)
        ? contestant.currentSelectionStageId
        : (stages[0]?.id ?? '');
    setTargetStageId(preferredStage);
    setStageResult((contestant.currentSelectionResult as SetStageResultDto['result']) || 'INVITED');
    setFinalOutcome(
      (contestant.finalOutcome as NonNullable<SetStageResultDto['finalOutcome']>) || 'NONE',
    );
    setReasonCode('');
    setNotes('');
  };

  return (
    <OrganizerAppShell section="Selection & Shortlisting">
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={
            selectedEdition
              ? `${selectedEdition.editionLabel} · SELECTION PIPELINE`
              : 'SELECTION PIPELINE'
          }
          title="Selection & Shortlisting"
          description="Shape each round and record server-validated contestant progression through the pageant journey."
          actions={
            <PermissionGate capability="EVENT_CONFIGURE">
              <button
                type="button"
                onClick={openAddStageModal}
                className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
              >
                <Plus className="h-3.5 w-3.5" aria-hidden="true" />
                <span>Add selection stage</span>
              </button>
            </PermissionGate>
          }
        />

        {!selectedEditionId ? (
          <EmptyState
            showPalace
            title="Select an edition"
            description="Choose a Miss Karnataka edition from the top bar to manage selection stages."
          />
        ) : (
          <>
            {/* 4 Selection Summary Cards */}
            <section
              aria-label="Selection summary"
              className="grid grid-cols-2 gap-2.5 lg:grid-cols-4"
            >
              <StudioStatCard
                label="Configured stages"
                value={stages.length.toLocaleString('en-IN')}
                note="For this edition"
                icon={<Layers className="h-4 w-4" />}
                tone="violet"
                loading={stagesQuery.isLoading}
              />
              <StudioStatCard
                label="Submitted contestants"
                value={submittedTotal.toLocaleString('en-IN')}
                note="Eligible for selection"
                icon={<Users className="h-4 w-4" />}
                tone="green"
                loading={appsQuery.isLoading && dashboardQuery.isLoading}
              />
              <StudioStatCard
                label="Invited / advanced"
                value={progressedCount.toLocaleString('en-IN')}
                note="In current roster view"
                icon={<Sparkles className="h-4 w-4" />}
                tone="rose"
                loading={statsLoading}
              />
              <StudioStatCard
                label="Final title outcomes"
                value={finalOutcomeCount.toLocaleString('en-IN')}
                note="Titles assigned"
                icon={<Award className="h-4 w-4" />}
                tone="amber"
                loading={statsLoading}
              />
            </section>

            {/* Configured Selection Stages Pipeline */}
            <GlassPanel
              title="Configured selection stages"
              subtitle="Ordered rounds configured for the selected edition."
              action={
                <PermissionGate capability="EVENT_CONFIGURE">
                  <button
                    type="button"
                    onClick={openAddStageModal}
                    className="inline-flex h-8 items-center gap-1.5 rounded-[10px] border border-white/95 bg-white/85 px-3 text-[11px] font-bold text-[#6f5d85] shadow-[0_5px_14px_rgba(92,72,130,0.04)] transition-colors hover:bg-white hover:text-[#211b2b]"
                  >
                    <Plus className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                    <span>New stage</span>
                  </button>
                </PermissionGate>
              }
            >
              {stagesQuery.isLoading ? (
                <LoadingSkeleton className="h-28" />
              ) : stagesQuery.error ? (
                <ErrorState error={stagesQuery.error} onRetry={() => void stagesQuery.refetch()} />
              ) : stages.length === 0 ? (
                <EmptyState
                  title="No selection stages defined yet"
                  description="Create stages such as AUDITION_ROUND, BOOTCAMP, and GRAND_FINALE for this edition."
                />
              ) : (
                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                  {stages.map((stage) => {
                    const isFiltered = stageIdFilter === stage.id;
                    return (
                      <article
                        key={stage.id}
                        className={`relative flex flex-col justify-between overflow-hidden rounded-[17px] border p-3.5 transition-all ${
                          stage.isFinalStage
                            ? 'border-[#efe1c7] bg-gradient-to-br from-[#fffaf1] to-[#fbf5eb]'
                            : isFiltered
                              ? 'border-[#c6b0ea] bg-gradient-to-br from-[#f8f4ff] to-white shadow-[0_8px_20px_rgba(111,73,183,0.1)]'
                              : 'border-[#eee8f5] bg-gradient-to-br from-white to-[#fbf9fe]'
                        }`}
                      >
                        <span
                          aria-hidden="true"
                          className={`pointer-events-none absolute -right-6 -bottom-8 h-20 w-20 rounded-full opacity-55 ${
                            stage.isFinalStage ? 'bg-[#f2e3c5]' : 'bg-[#eee5fa]'
                          }`}
                        />

                        <div className="relative z-10">
                          <div className="flex items-center justify-between gap-2">
                            <span className="text-[9.5px] font-extrabold tracking-[0.11em] text-[#9d8bae] uppercase">
                              Stage {String(stage.displayOrder).padStart(2, '0')}
                            </span>
                            {stage.isFinalStage ? (
                              <span className="inline-flex items-center gap-1 rounded-full bg-[#f4e8ce] px-2.5 py-0.5 text-[9.5px] font-extrabold text-[#97733b]">
                                <Crown className="h-3 w-3" aria-hidden="true" />
                                Finale
                              </span>
                            ) : (
                              <span className="rounded-full bg-[#f0eafd] px-2.5 py-0.5 text-[9.5px] font-extrabold text-[#7b5bb4]">
                                Active round
                              </span>
                            )}
                          </div>

                          <h3 className="mt-2.5 mb-1 text-[16px] font-bold tracking-[-0.015em] text-[#241d30]">
                            {stage.name}
                          </h3>
                          <p className="m-0 font-mono text-[10px] font-bold tracking-wide text-[#9f95ab] break-all">
                            {stage.code}
                          </p>
                        </div>

                        <div className="relative z-10 mt-3 flex items-center justify-between gap-2 border-t border-[#f0ebf5] pt-2.5 text-[10px]">
                          <span className="text-[#9991a3]">
                            {stage.isFinalStage ? 'Title-awarding round' : 'Progression round'}
                          </span>
                          <button
                            type="button"
                            onClick={() => {
                              setStageIdFilter((prev) => (prev === stage.id ? '' : stage.id));
                              setCursor(undefined);
                              setCursorHistory([]);
                            }}
                            className="font-bold text-[#7854b8] hover:underline"
                          >
                            {isFiltered ? 'Showing stage' : 'Filter roster'}
                          </button>
                        </div>
                      </article>
                    );
                  })}

                  {canConfigureEvent && stages.length < 3 && (
                    <button
                      type="button"
                      onClick={openAddStageModal}
                      className="flex min-h-[126px] flex-col items-center justify-center gap-1.5 rounded-[17px] border border-dashed border-[#d9cbe9] bg-[#fbf9fe] p-4 text-center text-[#8f79b0] transition-colors hover:border-[#b79ae6] hover:bg-[#f6f1fd]"
                    >
                      <Plus className="h-5 w-5" aria-hidden="true" />
                      <b className="text-[11px] font-bold">Add next stage</b>
                      <small className="text-[9.5px] text-[#a59ab0]">
                        Extend this edition&apos;s journey
                      </small>
                    </button>
                  )}
                </div>
              )}
            </GlassPanel>

            {/* Submitted Contestants Progression Board */}
            <GlassPanel noPadding className="overflow-visible pb-0">
              <div className="flex flex-wrap items-start justify-between gap-3 rounded-t-[21px] border-b border-[var(--lav-line)] px-4 py-3.5">
                <div className="min-w-0">
                  <div className="text-[9px] font-extrabold tracking-[0.13em] text-[#a58dbe] uppercase">
                    Contestant progression
                  </div>
                  <h2 className="m-0 mt-0.5 text-[14px] font-bold tracking-[-0.015em] text-[#211b2b]">
                    Submitted contestants
                  </h2>
                  <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">
                    Record a stage result and optional final title outcome for each contestant.
                  </p>
                </div>

                <span className="rounded-full border border-[#e6dcf0] bg-[#f0eaf8] px-2.5 py-1 text-[9px] font-extrabold tracking-[0.08em] text-[#7c5cb3] uppercase">
                  Server-validated transitions
                </span>
              </div>

              <div className="flex flex-wrap items-center gap-2 border-b border-[var(--lav-line)] px-4 py-3">
                <div className="relative w-full sm:w-56">
                  <Search
                    className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-[#9d92aa]"
                    aria-hidden="true"
                  />
                  <input
                    type="search"
                    aria-label="Search contestants by name or code"
                    value={searchTerm}
                    onChange={(e) => {
                      setSearchTerm(e.target.value);
                      setCursor(undefined);
                      setCursorHistory([]);
                    }}
                    placeholder="Search name or contestant code…"
                    className="h-8 w-full rounded-[10px] border border-[#eee8f3] bg-[#f8f5fb] pr-2.5 pl-8 text-[11px] font-medium text-[#3b304c] placeholder-[#a89eb4] outline-none transition-colors focus:border-[#d6c2ef] focus:bg-white"
                  />
                </div>

                <StudioDropdown
                  ariaLabel="Filter contestants by selection result"
                  value={stageFilter}
                  onChange={(val) => setStageFilter(val)}
                  options={[
                    { value: 'ALL', label: 'Result · All' },
                    { value: 'UNASSIGNED', label: 'Not yet evaluated' },
                    ...STAGE_RESULTS.map((r) => ({ value: r, label: humanizeEnum(r) })),
                  ]}
                  className="w-full sm:w-44"
                />

                {stages.length > 0 && (
                  <StudioDropdown
                    ariaLabel="Filter by selection stage"
                    value={stageIdFilter}
                    onChange={(val) => {
                      setStageIdFilter(val);
                      setCursor(undefined);
                      setCursorHistory([]);
                    }}
                    options={[
                      { value: '', label: 'Stage · All' },
                      ...stages.map((s) => ({
                        value: s.id,
                        label: s.name,
                        description: `#${s.displayOrder} · ${s.code}`,
                      })),
                    ]}
                    className="w-full sm:w-44"
                  />
                )}

                <span className="ml-auto text-[10.5px] font-medium text-[#a097a8] tabular-nums">
                  Showing {filteredContestants.length} contestant
                  {filteredContestants.length === 1 ? '' : 's'}
                </span>
              </div>

              {appsQuery.isLoading ? (
                <div className="space-y-3 p-4">
                  <LoadingSkeleton className="h-12" />
                  <LoadingSkeleton className="h-12" />
                  <LoadingSkeleton className="h-12" />
                </div>
              ) : appsQuery.error ? (
                <div className="p-4">
                  <ErrorState error={appsQuery.error} onRetry={() => void appsQuery.refetch()} />
                </div>
              ) : filteredContestants.length === 0 ? (
                <div className="p-5">
                  <EmptyState
                    showPalace
                    title="No submitted contestants in this view"
                    description="Submitted and paid contestants will appear here for audition invitation, bootcamp shortlisting, and finale decisions."
                  />
                </div>
              ) : (
                <div>
                  <div className="hidden lg:grid lg:grid-cols-[minmax(160px,1.4fr)_minmax(90px,0.8fr)_minmax(100px,0.88fr)_minmax(88px,0.8fr)_minmax(88px,0.8fr)_118px] items-center gap-2 px-4 py-2 text-[9px] font-bold tracking-[0.1em] text-[#a69cab] uppercase">
                    <span>Contestant</span>
                    <span>Review state</span>
                    <span>Identity</span>
                    <span>Stage result</span>
                    <span>Final outcome</span>
                    <span className="text-right">Action</span>
                  </div>

                  <div>
                    {filteredContestants.map((c, idx) => {
                      const codeSummary = getContestantCodeSummary(c);
                      const toneClass = AVATAR_TONES[idx % AVATAR_TONES.length];
                      const kycStatus =
                        c.kycStatus ?? toCanonicalKycStatus(c.identityVerificationState);
                      return (
                        <div
                          key={c.id}
                          className="grid grid-cols-2 items-center gap-2.5 border-t border-[var(--lav-line)] px-4 py-2.5 transition-colors hover:bg-[#f7f3fc]/85 sm:grid-cols-3 lg:grid-cols-[minmax(160px,1.4fr)_minmax(90px,0.8fr)_minmax(100px,0.88fr)_minmax(88px,0.8fr)_minmax(88px,0.8fr)_118px] lg:gap-2"
                        >
                          <div className="col-span-2 flex min-w-0 items-center gap-2.5 sm:col-span-3 lg:col-span-1">
                            <span
                              className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-[13px] text-[11px] font-extrabold shadow-[inset_0_1px_0_rgba(255,255,255,0.85)] ${toneClass}`}
                            >
                              {getInitials(c.fullName, 'MK')}
                            </span>
                            <div className="min-w-0 flex-1">
                              <Link
                                href={`/contestants/${c.id}`}
                                className="block truncate text-[12px] font-bold text-[#241d30] no-underline hover:text-[#6f49b7] hover:underline"
                              >
                                {c.fullName || 'Unnamed Applicant'}
                              </Link>
                              <p className="m-0 mt-0.5 truncate text-[10.5px] text-[#91889d]">
                                <span
                                  className={
                                    codeSummary.isCode
                                      ? 'font-mono font-bold text-[#6f49b7]'
                                      : 'font-medium'
                                  }
                                >
                                  {codeSummary.label}
                                </span>
                              </p>
                            </div>
                          </div>

                          <div className="min-w-0">
                            <StatusBadge status={c.reviewState} />
                          </div>

                          <div className="min-w-0">
                            <KycStatusBadge status={kycStatus} />
                          </div>

                          <div className="min-w-0">
                            {c.currentSelectionResult ? (
                              <StatusBadge status={c.currentSelectionResult} />
                            ) : (
                              <span className="text-[11px] font-medium text-[#9b91a8]">
                                Pending
                              </span>
                            )}
                          </div>

                          <div className="min-w-0">
                            {c.finalOutcome && c.finalOutcome !== 'NONE' ? (
                              <StatusBadge status={c.finalOutcome} />
                            ) : (
                              <span className="text-[11px] text-[#b8afc2]">—</span>
                            )}
                          </div>

                          <div className="flex justify-end">
                            <PermissionGate capability="SELECTION_MANAGE">
                              <button
                                type="button"
                                disabled={stages.length === 0}
                                onClick={() => openDecisionModal(c)}
                                className="inline-flex h-7 items-center gap-1.5 rounded-[9px] border border-[#e7dff1] bg-white px-2.5 text-[10.5px] font-bold whitespace-nowrap text-[#6f49b7] transition-colors hover:border-[#d5c3ee] hover:bg-[#f4effb] disabled:cursor-not-allowed disabled:opacity-45"
                              >
                                <Sparkles className="h-3 w-3" aria-hidden="true" />
                                <span>Record Result</span>
                              </button>
                            </PermissionGate>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}

              {(cursorHistory.length > 0 || nextCursor) && (
                <DirectoryPagination
                  pageLabel={`Page ${cursorHistory.length + 1} · Showing ${filteredContestants.length} contestant${filteredContestants.length === 1 ? '' : 's'}`}
                  hasPrevious={cursorHistory.length > 0}
                  hasNext={Boolean(nextCursor)}
                  onPrevious={() => {
                    const prev = [...cursorHistory];
                    const previousCursor = prev.pop();
                    setCursorHistory(prev);
                    setCursor(previousCursor);
                  }}
                  onNext={() => {
                    if (!nextCursor) return;
                    setCursorHistory((prev) => [...prev, cursor]);
                    setCursor(nextCursor);
                  }}
                />
              )}

              <div className="flex items-center gap-2 rounded-b-[21px] border-t border-[var(--lav-line)] bg-[#fdfbff]/85 px-4 py-2.5 text-[10px] text-[#9b91a8]">
                <Info className="h-3.5 w-3.5 shrink-0 text-[#8d63d7]" aria-hidden="true" />
                <span>
                  Only submitted applications appear in the selection list. Stage transitions and
                  permission checks are enforced by the live backend.
                </span>
              </div>
            </GlassPanel>
          </>
        )}
      </div>

      {/* Create Selection Stage Modal */}
      <ModalDialog
        open={stageModalOpen}
        onClose={() => setStageModalOpen(false)}
        title="Add Selection Stage"
        eyebrow="EDITION PIPELINE"
      >
        <form
          onSubmit={stageForm.handleSubmit((values) => createStageMutation.mutate(values))}
          className="space-y-4"
        >
          <FormField
            label="Stage display name"
            htmlFor="st-name"
            error={stageForm.formState.errors.name?.message}
            required
          >
            <TextInput
              id="st-name"
              placeholder="Bootcamp & Mentorship"
              {...stageForm.register('name', {
                onChange: (event) => {
                  const nextName = event.target.value as string;
                  if (!stageCodeManuallyEditedRef.current) {
                    stageForm.setValue('code', deriveStageCode(nextName), {
                      shouldValidate: false,
                    });
                  }
                },
              })}
            />
          </FormField>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <FormField
              label="Stage code"
              htmlFor="st-code"
              hint="Auto-generated from name; editable."
              error={stageForm.formState.errors.code?.message}
              required
            >
              <TextInput
                id="st-code"
                placeholder="BOOTCAMP"
                {...stageForm.register('code', {
                  onChange: () => {
                    stageCodeManuallyEditedRef.current = true;
                  },
                })}
              />
            </FormField>
            <FormField
              label="Display order"
              htmlFor="st-order"
              error={stageForm.formState.errors.displayOrder?.message}
              required
            >
              <TextInput id="st-order" type="number" {...stageForm.register('displayOrder')} />
            </FormField>
          </div>
          <label className="flex items-center gap-2 rounded-[11px] border border-[var(--lav-line)] bg-[#faf8fd] px-3 py-2.5 text-xs font-medium text-[var(--ink)]">
            <input
              type="checkbox"
              {...stageForm.register('isFinalStage')}
              className="accent-[#7955A5]"
            />
            <span>Mark as Grand Finale / title-awarding stage</span>
          </label>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setStageModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={createStageMutation.isPending}>
              {createStageMutation.isPending ? 'Creating…' : 'Create Stage'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Set Stage Result Modal */}
      <ModalDialog
        open={Boolean(selectedContestant)}
        onClose={() => setSelectedContestant(null)}
        title="Record Selection Decision"
        eyebrow={selectedContestant?.contestantCode || 'CONTESTANT'}
        description={`Updating stage progression for ${selectedContestant?.fullName || 'contestant'}.`}
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            setResultMutation.mutate();
          }}
          className="space-y-4"
        >
          <div className="space-y-1.5">
            <label htmlFor="sel-stage" className="block text-xs font-semibold text-[#49394F]">
              Selection stage <span className="text-[#B3261E]">*</span>
            </label>
            <StudioDropdown
              id="sel-stage"
              ariaLabel="Selection stage"
              value={targetStageId}
              onChange={(val) => setTargetStageId(val)}
              options={stages.map((s) => ({
                value: s.id,
                label: `#${s.displayOrder} — ${s.name}`,
                description: s.code,
              }))}
            />
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div className="space-y-1.5">
              <label htmlFor="sel-result" className="block text-xs font-semibold text-[#49394F]">
                Stage result <span className="text-[#B3261E]">*</span>
              </label>
              <StudioDropdown
                id="sel-result"
                ariaLabel="Stage result"
                value={stageResult}
                onChange={(val) => setStageResult(val as SetStageResultDto['result'])}
                options={STAGE_RESULTS.map((r) => ({ value: r, label: humanizeEnum(r) }))}
              />
            </div>

            <div className="space-y-1.5">
              <label htmlFor="sel-final" className="block text-xs font-semibold text-[#49394F]">
                Final title outcome
              </label>
              <StudioDropdown
                id="sel-final"
                ariaLabel="Final title outcome"
                value={finalOutcome}
                onChange={(val) =>
                  setFinalOutcome(val as NonNullable<SetStageResultDto['finalOutcome']>)
                }
                options={FINAL_OUTCOMES.map((o) => ({ value: o, label: humanizeEnum(o) }))}
                menuAlign="right"
              />
            </div>
          </div>

          <FormField
            label="Reason code (optional)"
            htmlFor="sel-reason"
            hint="Tap a quick preset below or enter a custom code."
          >
            <TextInput
              id="sel-reason"
              placeholder="e.g. JURY_SHORTLIST"
              value={reasonCode}
              onChange={(e) => setReasonCode(e.target.value)}
            />
          </FormField>
          <div className="flex flex-wrap gap-1.5">
            {REASON_CODE_PRESETS.map((preset) => (
              <button
                key={preset}
                type="button"
                onClick={() => setReasonCode(preset)}
                className={`rounded-full border px-2.5 py-1 font-mono text-[10px] font-medium transition-colors ${
                  reasonCode === preset
                    ? 'border-[#d6c2ef] bg-[#eee6fb] font-bold text-[#6f49b7]'
                    : 'border-[#ece5f3] bg-[#faf8fd] text-[#6d5f7d] hover:border-[#d6c2ef]'
                }`}
              >
                {preset}
              </button>
            ))}
          </div>

          <FormField label="Jury / selection notes (optional)" htmlFor="sel-notes">
            <TextAreaField
              id="sel-notes"
              placeholder="Panel notes recorded in selection history…"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
            />
          </FormField>

          <FormActions>
            <SecondaryButton type="button" onClick={() => setSelectedContestant(null)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={setResultMutation.isPending || !targetStageId}>
              <Award className="h-4 w-4" aria-hidden="true" />
              {setResultMutation.isPending ? 'Saving…' : 'Record Decision'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
