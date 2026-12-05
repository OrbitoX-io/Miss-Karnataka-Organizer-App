'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Award, Crown, Plus, Search, Sparkles } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type {
  ApplicationListItem,
  SetStageResultDto
} from '../../services/api/types';
import { deriveStageCode, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

const createStageSchema = z.object({
  code: z.string().trim().min(2).max(64),
  name: z.string().trim().min(2).max(120),
  displayOrder: z.coerce.number().int().min(0),
  isFinalStage: z.boolean().optional()
});

type CreateStageForm = z.infer<typeof createStageSchema>;

const STAGE_RESULTS: SetStageResultDto['result'][] = [
  'PENDING',
  'INVITED',
  'ATTENDED',
  'ADVANCED',
  'NOT_ADVANCED',
  'WITHDRAWN'
];

const FINAL_OUTCOMES: NonNullable<SetStageResultDto['finalOutcome']>[] = [
  'NONE',
  'WINNER',
  'RUNNER_UP',
  'TITLE_HOLDER',
  'NOT_SELECTED'
];

const REASON_CODE_PRESETS = [
  'JURY_SHORTLIST',
  'HIGH_SCORES',
  'FINALIST_SELECTED',
  'PANEL_RECOMMENDED',
  'WAITLISTED',
  'ABSENT_NO_SHOW'
];

export function SelectionWorkspace() {
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [stageModalOpen, setStageModalOpen] = useState(false);
  const [selectedContestant, setSelectedContestant] = useState<ApplicationListItem | null>(null);
  const [stageFilter, setStageFilter] = useState<string>('ALL');
  const [searchTerm, setSearchTerm] = useState('');
  const [cursor, setCursor] = useState<string | undefined>(undefined);
  const [cursorHistory, setCursorHistory] = useState<Array<string | undefined>>([]);
  const stageCodeManuallyEditedRef = useRef(false);

  const [targetStageId, setTargetStageId] = useState('');
  const [stageResult, setStageResult] = useState<SetStageResultDto['result']>('INVITED');
  const [finalOutcome, setFinalOutcome] = useState<NonNullable<SetStageResultDto['finalOutcome']>>('NONE');
  const [reasonCode, setReasonCode] = useState('');
  const [notes, setNotes] = useState('');

  useEffect(() => {
    setCursor(undefined);
    setCursorHistory([]);
    setTargetStageId('');
    setSelectedContestant(null);
  }, [selectedEditionId]);

  const stageForm = useForm<CreateStageForm>({
    resolver: zodResolver(createStageSchema),
    defaultValues: {
      code: '',
      name: '',
      displayOrder: 1,
      isFinalStage: false
    }
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  const appsQuery = useQuery({
    queryKey: ['admin', 'applications', selectedEditionId, 'selection', searchTerm, cursor],
    queryFn: () =>
      applicationsService.listApplications(selectedEditionId!, {
        applicationState: 'SUBMITTED',
        search: searchTerm.trim() || undefined,
        cursor,
        limit: 50
      }),
    enabled: Boolean(selectedEditionId)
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
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Unable to create stage', description: getErrorMessage(err), tone: 'error' })
  });

  const setResultMutation = useMutation({
    mutationFn: () =>
      selectionService.setStageResult(selectedEditionId!, selectedContestant!.id, {
        stageId: targetStageId,
        result: stageResult,
        finalOutcome,
        reasonCode: reasonCode.trim() || undefined,
        notes: notes.trim() || undefined
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({
        queryKey: ['admin', 'applications', selectedEditionId]
      });
      setSelectedContestant(null);
      setReasonCode('');
      setNotes('');
      notify({ title: 'Selection decision recorded', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Selection update failed', description: getErrorMessage(err), tone: 'error' })
  });

  const stages = stagesQuery.data ?? [];
  const contestants = appsQuery.data?.items ?? [];
  const nextCursor = appsQuery.data?.nextCursor ?? null;

  const openAddStageModal = () => {
    const nextOrder =
      stages.length > 0 ? Math.max(...stages.map((s) => s.displayOrder)) + 1 : 1;
    stageCodeManuallyEditedRef.current = false;
    stageForm.reset({
      code: '',
      name: '',
      displayOrder: nextOrder,
      isFinalStage: false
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

  const openDecisionModal = (contestant: ApplicationListItem) => {
    setSelectedContestant(contestant);
    const preferredStage =
      contestant.currentSelectionStageId &&
      stages.some((s) => s.id === contestant.currentSelectionStageId)
        ? contestant.currentSelectionStageId
        : stages[0]?.id ?? '';
    setTargetStageId(preferredStage);
    setStageResult(
      (contestant.currentSelectionResult as SetStageResultDto['result']) || 'INVITED'
    );
    setFinalOutcome(
      (contestant.finalOutcome as NonNullable<SetStageResultDto['finalOutcome']>) || 'NONE'
    );
    setReasonCode('');
    setNotes('');
  };

  return (
    <OrganizerAppShell section="Selection & Shortlisting">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · SELECTION PIPELINE` : 'SELECTION'}
        title="Selection & Shortlisting"
        description="Configure edition selection rounds (auditions, bootcamp, finale) and record server-validated contestant progression."
        actions={
          <PermissionGate capability="EVENT_CONFIGURE">
            <PrimaryButton type="button" onClick={openAddStageModal}>
              <Plus className="h-4 w-4" />
              Add Selection Stage
            </PrimaryButton>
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
        <div className="space-y-6">
          {/* Configured Selection Stages Pipeline */}
          <PanelCard
            title="Configured selection stages"
            subtitle="Stages are loaded dynamically per pageant edition."
          >
            {stagesQuery.isLoading ? (
              <LoadingSkeleton className="h-24" />
            ) : stagesQuery.error ? (
              <ErrorState error={stagesQuery.error} onRetry={() => void stagesQuery.refetch()} />
            ) : stages.length === 0 ? (
              <EmptyState
                title="No selection stages defined yet"
                description="Create stages such as AUDITION_ROUND, BOOTCAMP, and GRAND_FINALE for this edition."
              />
            ) : (
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
                {stages.map((stage) => (
                  <div
                    key={stage.id}
                    className={`rounded-xl border p-4 ${
                      stage.isFinalStage
                        ? 'border-[#D5AD6A]/60 bg-[#FBF6EC]'
                        : 'border-[var(--line)] bg-[#FCFAFC]'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-2">
                      <span className="font-mono text-[10px] font-bold text-[#7955A5]">
                        #{stage.displayOrder} · {stage.code}
                      </span>
                      {stage.isFinalStage && (
                        <span className="inline-flex items-center gap-1 rounded-full bg-[#28192F] px-2 py-0.5 text-[10px] font-semibold text-[#F2DFB8]">
                          <Crown className="h-3 w-3" />
                          Finale
                        </span>
                      )}
                    </div>
                    <h3 className="font-editorial mt-2 mb-0 text-xl font-semibold text-[var(--ink)]">
                      {stage.name}
                    </h3>
                  </div>
                ))}
              </div>
            )}
          </PanelCard>

          {/* Contestant Progression Board */}
          <PanelCard
            title="Submitted contestants progression"
            subtitle="All selection changes follow server-validated state transitions."
            action={
              <div className="flex flex-wrap items-center gap-2">
                <div className="relative">
                  <Search
                    className="pointer-events-none absolute top-2.5 left-2.5 h-3.5 w-3.5 text-[var(--muted)]"
                    aria-hidden="true"
                  />
                  <TextInput
                    aria-label="Search contestants by name or code"
                    value={searchTerm}
                    onChange={(e) => {
                      setSearchTerm(e.target.value);
                      setCursor(undefined);
                      setCursorHistory([]);
                    }}
                    placeholder="Search contestant…"
                    className="h-9 w-44 py-1 pl-8 text-xs"
                  />
                </div>
                <SelectField
                  aria-label="Filter contestants by selection result"
                  value={stageFilter}
                  onChange={(e) => setStageFilter(e.target.value)}
                  className="h-9 w-44 py-1 text-xs"
                >
                  <option value="ALL">All results</option>
                  <option value="UNASSIGNED">Not yet evaluated</option>
                  {STAGE_RESULTS.map((r) => (
                    <option key={r} value={r}>
                      {r}
                    </option>
                  ))}
                </SelectField>
              </div>
            }
            noPadding
          >
            {appsQuery.isLoading ? (
              <div className="space-y-3 p-5">
                <LoadingSkeleton className="h-12" />
                <LoadingSkeleton className="h-12" />
                <LoadingSkeleton className="h-12" />
              </div>
            ) : appsQuery.error ? (
              <div className="p-5">
                <ErrorState error={appsQuery.error} onRetry={() => void appsQuery.refetch()} />
              </div>
            ) : filteredContestants.length === 0 ? (
              <div className="p-6">
                <EmptyState
                  showPalace
                  title="No submitted contestants in this view"
                  description="Submitted and paid contestants will appear here for audition invitation, bootcamp shortlisting, and finale decisions."
                />
              </div>
            ) : (
              <div className="overflow-x-auto px-5 pb-4">
                <table className="w-full min-w-[660px] border-collapse text-left">
                  <thead>
                    <tr className="border-b border-[var(--line)] bg-[#F8F5F9] text-[10px] font-bold tracking-[0.09em] text-[#8E8193] uppercase">
                      <th className="rounded-l-lg px-3 py-3">Contestant</th>
                      <th className="px-3 py-3">Review State</th>
                      <th className="px-3 py-3">Identity</th>
                      <th className="px-3 py-3">Stage Result</th>
                      <th className="px-3 py-3">Final Outcome</th>
                      <th className="rounded-r-lg px-3 py-3 text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#F0ECF1]">
                    {filteredContestants.map((c) => (
                      <tr key={c.id} className="hover:bg-[#FCFAFC]">
                        <td className="px-3 py-3">
                          <div className="flex items-center gap-2.5">
                            <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#F1EBF7] text-[11px] font-bold text-[#6E4A97]">
                              {getInitials(c.fullName, 'MK')}
                            </span>
                            <div>
                              <Link
                                href={`/contestants/${c.id}`}
                                className="font-semibold text-[var(--ink)] no-underline hover:underline"
                              >
                                {c.fullName || 'Unnamed Applicant'}
                              </Link>
                              <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
                                {c.contestantCode || c.id.slice(0, 8)}
                              </p>
                            </div>
                          </div>
                        </td>
                        <td className="px-3 py-3">
                          <StatusBadge status={c.reviewState} />
                        </td>
                        <td className="px-3 py-3">
                          <StatusBadge status={c.identityVerificationState} />
                        </td>
                        <td className="px-3 py-3">
                          {c.currentSelectionResult ? (
                            <StatusBadge status={c.currentSelectionResult} />
                          ) : (
                            <span className="text-[11px] text-[var(--muted)]">Pending</span>
                          )}
                        </td>
                        <td className="px-3 py-3">
                          {c.finalOutcome && c.finalOutcome !== 'NONE' ? (
                            <StatusBadge status={c.finalOutcome} />
                          ) : (
                            <span className="text-[11px] text-[var(--muted)]">—</span>
                          )}
                        </td>
                        <td className="px-3 py-3 text-right">
                          <PermissionGate capability="SELECTION_MANAGE">
                            <SecondaryButton
                              type="button"
                              disabled={stages.length === 0}
                              onClick={() => openDecisionModal(c)}
                              className="px-3 py-1.5 text-[11px]"
                            >
                              <Sparkles className="h-3.5 w-3.5 text-[#7955A5]" />
                              Record Result
                            </SecondaryButton>
                          </PermissionGate>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
                {(cursorHistory.length > 0 || nextCursor) && (
                  <div className="mt-3 flex items-center justify-end gap-2 border-t border-[var(--line)] pt-3">
                    <SecondaryButton
                      type="button"
                      disabled={cursorHistory.length === 0}
                      onClick={() => {
                        const prev = [...cursorHistory];
                        const previousCursor = prev.pop();
                        setCursorHistory(prev);
                        setCursor(previousCursor);
                      }}
                      className="px-3 py-1.5 text-[11px]"
                    >
                      Previous
                    </SecondaryButton>
                    <SecondaryButton
                      type="button"
                      disabled={!nextCursor}
                      onClick={() => {
                        if (!nextCursor) return;
                        setCursorHistory((prev) => [...prev, cursor]);
                        setCursor(nextCursor);
                      }}
                      className="px-3 py-1.5 text-[11px]"
                    >
                      Next page
                    </SecondaryButton>
                  </div>
                )}
              </div>
            )}
          </PanelCard>
        </div>
      )}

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
                      shouldValidate: false
                    });
                  }
                }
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
                  }
                })}
              />
            </FormField>
            <FormField
              label="Display order"
              htmlFor="st-order"
              error={stageForm.formState.errors.displayOrder?.message}
              required
            >
              <TextInput
                id="st-order"
                type="number"
                {...stageForm.register('displayOrder')}
              />
            </FormField>
          </div>
          <label className="flex items-center gap-2 text-xs font-medium text-[var(--ink)]">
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
          <FormField label="Selection stage" htmlFor="sel-stage" required>
            <SelectField
              id="sel-stage"
              value={targetStageId}
              onChange={(e) => setTargetStageId(e.target.value)}
            >
              {stages.map((s) => (
                <option key={s.id} value={s.id}>
                  #{s.displayOrder} — {s.name} ({s.code})
                </option>
              ))}
            </SelectField>
          </FormField>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <FormField label="Stage result" htmlFor="sel-result" required>
              <SelectField
                id="sel-result"
                value={stageResult}
                onChange={(e) => setStageResult(e.target.value as SetStageResultDto['result'])}
              >
                {STAGE_RESULTS.map((r) => (
                  <option key={r} value={r}>
                    {r}
                  </option>
                ))}
              </SelectField>
            </FormField>

            <FormField label="Final title outcome" htmlFor="sel-final">
              <SelectField
                id="sel-final"
                value={finalOutcome}
                onChange={(e) =>
                  setFinalOutcome(
                    e.target.value as NonNullable<SetStageResultDto['finalOutcome']>
                  )
                }
              >
                {FINAL_OUTCOMES.map((o) => (
                  <option key={o} value={o}>
                    {o}
                  </option>
                ))}
              </SelectField>
            </FormField>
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
                    ? 'border-[#7955A5] bg-[#28192F] text-[#FFF7E8]'
                    : 'border-[var(--line)] bg-[#FAF7FB] text-[#5E4A68] hover:border-[#CBB4DF]'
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
              <Award className="h-4 w-4" />
              {setResultMutation.isPending ? 'Saving…' : 'Record Decision'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
