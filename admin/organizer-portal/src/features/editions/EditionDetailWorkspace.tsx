'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { ArrowLeft, CheckCircle2, Crown, ShieldCheck } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { editionsService } from '../../services/editions.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { EditionState } from '../../services/api/types';
import { formatInrFromPaise, formatIstDateTime } from '../../lib/format';
import { MysorePalaceDecoration } from '../../components/branding/BrandMarks';
import { PanelCard } from '../../components/cards/Cards';
import { StepUpDialog, type StepUpScope } from '../../components/dialogs/StepUpDialog';
import { AlertBanner, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DateField,
  FormActions,
  FormField,
  FormSection,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextInput
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

type TabKey = 'overview' | 'configuration' | 'eligibility' | 'fees' | 'operations';

const EDITION_STATES: EditionState[] = [
  'DRAFT',
  'SCHEDULED',
  'REGISTRATION_OPEN',
  'REGISTRATION_CLOSED',
  'IN_PROGRESS',
  'COMPLETED',
  'ARCHIVED'
];

const updateSchema = z.object({
  title: z.string().trim().min(3),
  editionLabel: z.string().trim().min(2),
  registrationOpensAt: z.string().optional(),
  registrationClosesAt: z.string().optional()
});

const eligibilitySchema = z.object({
  ageMinYears: z.coerce.number().int().min(16).max(40),
  ageMaxYears: z.coerce.number().int().min(18).max(50),
  ageCutoffDate: z.string().min(10, 'Select cutoff date'),
  minHeightCm: z.coerce.number().int().min(120).max(220),
  nationalityCategories: z.string().min(2),
  maritalStatusRule: z.string().min(2),
  karnatakaRule: z.string().min(2),
  requiredDeclarations: z.string().min(2),
  requiredDocumentTypes: z.string().min(2),
  rulesTextVersion: z.string().min(2)
});

const feeSchema = z.object({
  baseAmountPaise: z.coerce.number().int().min(0),
  taxAmountPaise: z.coerce.number().int().min(0),
  taxTreatment: z.string().trim().min(2),
  legalIssuerName: z.string().trim().min(2),
  gstNumber: z.string().optional()
});

function toDateTimeLocal(iso: string | null): string {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function EditionDetailWorkspace({ eventId }: { eventId: string }) {
  const { editions, selectEdition, isLoading, error, refetchEditions } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [activeTab, setActiveTab] = useState<TabKey>('overview');
  const [targetState, setTargetState] = useState<EditionState>('REGISTRATION_OPEN');
  const [draftEligibilityId, setDraftEligibilityId] = useState<string | null>(null);
  const [stepUpState, setStepUpState] = useState<{
    open: boolean;
    scope: StepUpScope;
    description: string;
    onVerified: (token: string) => Promise<void>;
  } | null>(null);

  useEffect(() => {
    selectEdition(eventId);
  }, [eventId, selectEdition]);

  const edition = editions.find((e) => e.id === eventId) ?? null;

  const rulesQuery = useQuery({
    queryKey: ['public', 'eligibility-rules', eventId],
    queryFn: () => editionsService.getPublishedEligibilityRules(eventId),
    enabled: Boolean(eventId),
    retry: false
  });

  const eligibilityHistoryQuery = useQuery({
    queryKey: ['admin', 'eligibility-versions', eventId],
    queryFn: () => editionsService.listEligibilityVersions(eventId),
    enabled: Boolean(eventId),
    retry: false
  });

  const feeHistoryQuery = useQuery({
    queryKey: ['admin', 'fee-versions', eventId],
    queryFn: () => editionsService.listFeeVersions(eventId),
    enabled: Boolean(eventId),
    retry: false
  });

  const configForm = useForm<z.infer<typeof updateSchema>>({
    resolver: zodResolver(updateSchema)
  });

  useEffect(() => {
    if (!edition) return;
    setTargetState(edition.state);
    configForm.reset({
      title: edition.title,
      editionLabel: edition.editionLabel,
      registrationOpensAt: toDateTimeLocal(edition.registrationOpensAt),
      registrationClosesAt: toDateTimeLocal(edition.registrationClosesAt)
    });
  }, [edition, configForm]);

  const eligForm = useForm<z.infer<typeof eligibilitySchema>>({
    resolver: zodResolver(eligibilitySchema),
    defaultValues: {
      ageMinYears: 18,
      ageMaxYears: 27,
      ageCutoffDate: '2027-01-01',
      minHeightCm: 160,
      nationalityCategories: 'INDIAN_CITIZEN, OCI_HOLDER',
      maritalStatusRule: 'UNMARRIED',
      karnatakaRule: 'BIRTH_OR_NATIVE_OR_RESIDENCE_OR_DOMICILE',
      requiredDeclarations: 'ELIGIBILITY_TRUE, TERMS_AND_PRIVACY, ORIGINAL_PHOTOS',
      requiredDocumentTypes: 'AADHAAR, PASSPORT, VOTER_ID',
      rulesTextVersion: 'v2027.1'
    }
  });

  const feeForm = useForm<z.infer<typeof feeSchema>>({
    resolver: zodResolver(feeSchema),
    defaultValues: {
      baseAmountPaise: 250000,
      taxAmountPaise: 45000,
      taxTreatment: 'GST_18_EXCLUSIVE',
      legalIssuerName: 'Miss Karnataka Pageant Operations',
      gstNumber: ''
    }
  });

  const updateMutation = useMutation({
    mutationFn: (values: z.infer<typeof updateSchema>) =>
      editionsService.updateEvent(eventId, {
        title: values.title,
        editionLabel: values.editionLabel,
        registrationOpensAt: values.registrationOpensAt
          ? new Date(values.registrationOpensAt).toISOString()
          : undefined,
        registrationClosesAt: values.registrationClosesAt
          ? new Date(values.registrationClosesAt).toISOString()
          : undefined
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] });
      notify({ title: 'Edition configuration saved', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' })
  });

  const createEligMutation = useMutation({
    mutationFn: (values: z.infer<typeof eligibilitySchema>) =>
      editionsService.createEligibilityVersion(eventId, {
        ageMinYears: values.ageMinYears,
        ageMaxYears: values.ageMaxYears,
        ageCutoffDate: values.ageCutoffDate,
        minHeightCm: values.minHeightCm,
        nationalityCategories: values.nationalityCategories.split(',').map((s) => s.trim()).filter(Boolean),
        maritalStatusRule: values.maritalStatusRule.trim(),
        karnatakaRule: values.karnatakaRule.trim(),
        requiredDeclarations: values.requiredDeclarations.split(',').map((s) => s.trim()).filter(Boolean),
        requiredDocumentTypes: values.requiredDocumentTypes.split(',').map((s) => s.trim()).filter(Boolean),
        rulesTextVersion: values.rulesTextVersion.trim()
      }),
    onSuccess: (created) => {
      setDraftEligibilityId(created.id);
      notify({
        title: `Eligibility v${created.versionNumber} drafted`,
        description: 'Publish this snapshot with step-up verification to activate it for contestants.',
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Draft creation failed', description: getErrorMessage(err), tone: 'error' })
  });

  const watchedBase = feeForm.watch('baseAmountPaise') || 0;
  const watchedTax = feeForm.watch('taxAmountPaise') || 0;

  return (
    <OrganizerAppShell section="Pageant Editions" detail={edition?.editionLabel || eventId.slice(0, 8)}>
      <PageHeader
        eyebrow="EDITION WORKSPACE"
        title={edition?.title || 'Edition Workspace'}
        description={
          edition
            ? `Slug: /${edition.publicSlug} · Current state: ${edition.state} · Timezone: ${edition.timezone}`
            : 'Loading edition details…'
        }
        actions={
          <Link href="/editions" className="no-underline">
            <SecondaryButton type="button">
              <ArrowLeft className="h-3.5 w-3.5" />
              All Editions
            </SecondaryButton>
          </Link>
        }
      />

      {error ? (
        <ErrorState error={error} onRetry={refetchEditions} />
      ) : isLoading ? (
        <LoadingSkeleton className="h-64" />
      ) : !edition ? (
        <AlertBanner tone="warning" title="Edition not found">
          The requested edition ID could not be loaded from your authorized editions list.
        </AlertBanner>
      ) : (
        <div className="space-y-5">
          {/* Tab navigation */}
          <div role="tablist" aria-label="Edition workspace sections" className="flex flex-wrap gap-2 border-b border-[var(--line)] pb-3">
            {(
              [
                ['overview', 'Overview & Lifecycle'],
                ['configuration', 'Configuration'],
                ['eligibility', 'Eligibility Rules'],
                ['fees', 'Registration Fees'],
                ['operations', 'Edition Modules']
              ] as Array<[TabKey, string]>
            ).map(([key, label]) => (
              <button
                key={key}
                type="button"
                role="tab"
                aria-selected={activeTab === key}
                onClick={() => setActiveTab(key)}
                className={`rounded-xl px-4 py-2 text-xs font-semibold transition-colors ${
                  activeTab === key
                    ? 'bg-[#28192F] text-[#FFF7E8]'
                    : 'border border-[var(--line)] bg-white text-[#5E4A68] hover:bg-[#FAF7FB]'
                }`}
              >
                {label}
              </button>
            ))}
          </div>

          {activeTab === 'overview' && (
            <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1.4fr_1fr]">
              <PanelCard
                title="Edition lifecycle & publication"
                subtitle="Transitioning edition state requires step-up TOTP verification under EVENT_PUBLISH."
                action={<StatusBadge status={edition.state} />}
              >
                <div className="space-y-4">
                  <dl className="grid grid-cols-1 gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4 text-xs sm:grid-cols-2">
                    <div>
                      <dt className="text-[var(--muted)]">Registration opens</dt>
                      <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                        {formatIstDateTime(edition.registrationOpensAt)}
                      </dd>
                    </div>
                    <div>
                      <dt className="text-[var(--muted)]">Registration closes</dt>
                      <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                        {formatIstDateTime(edition.registrationClosesAt)}
                      </dd>
                    </div>
                    <div>
                      <dt className="text-[var(--muted)]">Active eligibility version</dt>
                      <dd className="m-0 mt-1 font-mono text-[11px] text-[var(--ink)]">
                        {edition.activeEligibilityVersionId || 'Not published'}
                      </dd>
                    </div>
                    <div>
                      <dt className="text-[var(--muted)]">Active fee version</dt>
                      <dd className="m-0 mt-1 font-mono text-[11px] text-[var(--ink)]">
                        {edition.activeFeeVersionId || 'Not configured'}
                      </dd>
                    </div>
                  </dl>

                  <div className="flex flex-wrap items-end gap-3 pt-2">
                    <div className="min-w-[220px] flex-1">
                      <FormField label="Target publication state" htmlFor="target-edition-state">
                        <SelectField
                          id="target-edition-state"
                          value={targetState}
                          onChange={(e) => setTargetState(e.target.value as EditionState)}
                        >
                          {EDITION_STATES.map((st) => (
                            <option key={st} value={st}>
                              {st}
                            </option>
                          ))}
                        </SelectField>
                      </FormField>
                    </div>
                    <PrimaryButton
                      type="button"
                      onClick={() =>
                        setStepUpState({
                          open: true,
                          scope: 'EVENT_PUBLISH',
                          description: `Authorize transitioning ${edition.title} to ${targetState}.`,
                          onVerified: async (token) => {
                            await editionsService.publishAction(eventId, targetState, token);
                            await queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] });
                            notify({
                              title: 'Publication state updated',
                              description: `${edition.title} is now ${targetState}.`,
                              tone: 'success'
                            });
                          }
                        })
                      }
                    >
                      <ShieldCheck className="h-4 w-4" />
                      Apply State Transition
                    </PrimaryButton>
                  </div>
                </div>
              </PanelCard>

              <PanelCard title="Heritage identity" subtitle="Official edition showcase banner">
                <div className="rounded-xl border border-[#D5AD6A]/35 bg-gradient-to-b from-[#28192F] to-[#34213D] p-5 text-center text-[#F6EFF8]">
                  <Crown className="mx-auto h-7 w-7 text-[#D5AD6A]" />
                  <h3 className="font-editorial mt-2 text-2xl font-semibold text-[#F2DFB8]">
                    {edition.title}
                  </h3>
                  <p className="mt-1 text-xs text-[#C8BDCE]">{edition.editionLabel}</p>
                  <div className="mt-4">
                    <MysorePalaceDecoration opacity={0.48} />
                  </div>
                </div>
              </PanelCard>
            </div>
          )}

          {activeTab === 'configuration' && (
            <PanelCard
              title="Edit edition metadata"
              subtitle="Changes update display metadata and registration intake windows without altering historical application snapshots."
            >
              <form
                onSubmit={configForm.handleSubmit((values) => updateMutation.mutate(values))}
                className="max-w-2xl space-y-4"
              >
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <FormField label="Edition title" htmlFor="cfg-title" required>
                    <TextInput id="cfg-title" {...configForm.register('title')} />
                  </FormField>
                  <FormField label="Edition label" htmlFor="cfg-label" required>
                    <TextInput id="cfg-label" {...configForm.register('editionLabel')} />
                  </FormField>
                </div>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <FormField label="Registration opens (IST)" htmlFor="cfg-opens">
                    <DateField id="cfg-opens" {...configForm.register('registrationOpensAt')} />
                  </FormField>
                  <FormField label="Registration closes (IST)" htmlFor="cfg-closes">
                    <DateField id="cfg-closes" {...configForm.register('registrationClosesAt')} />
                  </FormField>
                </div>
                <FormActions>
                  <PrimaryButton type="submit" disabled={updateMutation.isPending}>
                    {updateMutation.isPending ? 'Saving…' : 'Save Configuration'}
                  </PrimaryButton>
                </FormActions>
              </form>
            </PanelCard>
          )}

          {activeTab === 'eligibility' && (
            <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1fr_1.2fr]">
              <PanelCard
                title="Currently published eligibility rules"
                subtitle="Immutable rule snapshot used by contestant self-evaluation."
              >
                {rulesQuery.isLoading ? (
                  <LoadingSkeleton className="h-44" />
                ) : !rulesQuery.data ? (
                  <AlertBanner tone="warning" title="No published eligibility version">
                    Draft and publish an eligibility version to enable contestant self-evaluation.
                  </AlertBanner>
                ) : (
                  <dl className="space-y-2.5 text-xs">
                    <div className="flex justify-between border-b border-[var(--line)] pb-2">
                      <dt className="text-[var(--muted)]">Version</dt>
                      <dd className="m-0 font-semibold">
                        v{rulesQuery.data.versionNumber} ({rulesQuery.data.rulesTextVersion})
                      </dd>
                    </div>
                    <div className="flex justify-between border-b border-[var(--line)] pb-2">
                      <dt className="text-[var(--muted)]">Age window</dt>
                      <dd className="m-0 font-semibold">
                        {rulesQuery.data.ageMinYears} – {rulesQuery.data.ageMaxYears} years (cutoff{' '}
                        {rulesQuery.data.ageCutoffDate.slice(0, 10)})
                      </dd>
                    </div>
                    <div className="flex justify-between border-b border-[var(--line)] pb-2">
                      <dt className="text-[var(--muted)]">Minimum height</dt>
                      <dd className="m-0 font-semibold">{rulesQuery.data.minHeightCm} cm</dd>
                    </div>
                    <div className="flex justify-between border-b border-[var(--line)] pb-2">
                      <dt className="text-[var(--muted)]">Marital rule</dt>
                      <dd className="m-0 font-semibold">{rulesQuery.data.maritalStatusRule}</dd>
                    </div>
                    <div className="flex justify-between">
                      <dt className="text-[var(--muted)]">Karnataka rule</dt>
                      <dd className="m-0 font-semibold">{rulesQuery.data.karnatakaRule}</dd>
                    </div>
                  </dl>
                )}

                {draftEligibilityId && (
                  <div className="mt-4 rounded-xl border border-[#C9E2D4] bg-[#E9F3ED] p-4 text-xs">
                    <p className="m-0 font-semibold text-[#2C5B44]">
                      New draft version ready to publish
                    </p>
                    <p className="mt-1 font-mono text-[11px] text-[#356F52]">
                      Version ID: {draftEligibilityId}
                    </p>
                    <PrimaryButton
                      type="button"
                      className="mt-3"
                      onClick={() =>
                        setStepUpState({
                          open: true,
                          scope: 'EVENT_CONFIGURE',
                          description: 'Publish this immutable eligibility rule version for contestants.',
                          onVerified: async (token) => {
                            await editionsService.publishEligibilityVersion(
                              eventId,
                              draftEligibilityId,
                              token
                            );
                            setDraftEligibilityId(null);
                            await Promise.all([
                              queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] }),
                              queryClient.invalidateQueries({
                                queryKey: ['public', 'eligibility-rules', eventId]
                              }),
                              queryClient.invalidateQueries({
                                queryKey: ['admin', 'eligibility-versions', eventId]
                              })
                            ]);
                            notify({
                              title: 'Eligibility version published',
                              tone: 'success'
                            });
                          }
                        })
                      }
                    >
                      <CheckCircle2 className="h-4 w-4" />
                      Publish Version
                    </PrimaryButton>
                  </div>
                )}

                <div className="mt-5 border-t border-[var(--line)] pt-4">
                  <h4 className="m-0 text-xs font-semibold text-[var(--ink)]">
                    Version history ({eligibilityHistoryQuery.data?.items.length ?? 0})
                  </h4>
                  <p className="mt-0.5 text-[11px] text-[var(--muted)]">
                    Submitted applications remain bound to the snapshot version recorded at submission.
                  </p>
                  {eligibilityHistoryQuery.isLoading ? (
                    <LoadingSkeleton className="mt-2 h-20" />
                  ) : (eligibilityHistoryQuery.data?.items.length ?? 0) === 0 ? (
                    <p className="mt-2 text-xs text-[var(--muted)]">No versions recorded yet.</p>
                  ) : (
                    <div className="mt-2.5 space-y-2">
                      {eligibilityHistoryQuery.data!.items.map((ver) => (
                        <div
                          key={ver.id}
                          className="flex items-center justify-between gap-2 rounded-xl border border-[var(--line)] bg-[#FCFAFC] px-3 py-2 text-xs"
                        >
                          <div>
                            <strong>
                              v{ver.versionNumber} · {ver.rulesTextVersion}
                            </strong>
                            <p className="m-0 text-[10px] text-[var(--muted)]">
                              Age {ver.ageMinYears}–{ver.ageMaxYears} · Min height {ver.minHeightCm} cm ·{' '}
                              {ver.publishedAt
                                ? `Published ${formatIstDateTime(ver.publishedAt)}`
                                : 'Draft'}
                            </p>
                          </div>
                          {ver.isActive ? (
                            <StatusBadge status="VERIFIED" label="Active" />
                          ) : ver.publishedAt ? (
                            <StatusBadge status="COMPLETED" label="Historical" />
                          ) : (
                            <StatusBadge status="DRAFT" label="Draft" />
                          )}
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </PanelCard>

              <PanelCard
                title="Create new eligibility version"
                subtitle="Previously submitted applications preserve their original snapshot."
              >
                <form
                  onSubmit={eligForm.handleSubmit((values) => createEligMutation.mutate(values))}
                  className="space-y-4"
                >
                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
                    <FormField label="Min age" htmlFor="el-min-age" required>
                      <TextInput id="el-min-age" type="number" {...eligForm.register('ageMinYears')} />
                    </FormField>
                    <FormField label="Max age" htmlFor="el-max-age" required>
                      <TextInput id="el-max-age" type="number" {...eligForm.register('ageMaxYears')} />
                    </FormField>
                    <FormField label="Min height (cm)" htmlFor="el-height" required>
                      <TextInput id="el-height" type="number" {...eligForm.register('minHeightCm')} />
                    </FormField>
                  </div>

                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                    <FormField label="Age cutoff date" htmlFor="el-cutoff" required>
                      <DateField id="el-cutoff" type="date" {...eligForm.register('ageCutoffDate')} />
                    </FormField>
                    <FormField label="Rules text version" htmlFor="el-ver" required>
                      <TextInput id="el-ver" {...eligForm.register('rulesTextVersion')} />
                    </FormField>
                  </div>

                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                    <FormField label="Marital status rule" htmlFor="el-marital" required>
                      <TextInput id="el-marital" {...eligForm.register('maritalStatusRule')} />
                    </FormField>
                    <FormField label="Karnataka connection rule" htmlFor="el-ka" required>
                      <TextInput id="el-ka" {...eligForm.register('karnatakaRule')} />
                    </FormField>
                  </div>

                  <FormField
                    label="Nationality categories (comma-separated)"
                    htmlFor="el-nat"
                    required
                  >
                    <TextInput id="el-nat" {...eligForm.register('nationalityCategories')} />
                  </FormField>
                  <FormField
                    label="Required declarations (comma-separated)"
                    htmlFor="el-decl"
                    required
                  >
                    <TextInput id="el-decl" {...eligForm.register('requiredDeclarations')} />
                  </FormField>
                  <FormField
                    label="Required ID document types (comma-separated)"
                    htmlFor="el-docs"
                    required
                  >
                    <TextInput id="el-docs" {...eligForm.register('requiredDocumentTypes')} />
                  </FormField>

                  <FormActions>
                    <PrimaryButton type="submit" disabled={createEligMutation.isPending}>
                      {createEligMutation.isPending ? 'Creating draft…' : 'Create Draft Version'}
                    </PrimaryButton>
                  </FormActions>
                </form>
              </PanelCard>
            </div>
          )}

          {activeTab === 'fees' && (
            <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1.15fr_1fr]">
              <PanelCard
                title="Registration fee snapshot"
                subtitle="Creates and activates a new immutable INR registration fee version. Existing paid orders retain their historical snapshot."
              >
                <form
                  onSubmit={feeForm.handleSubmit((values) => {
                    setStepUpState({
                      open: true,
                      scope: 'EVENT_CONFIGURE',
                      description: `Create and activate registration fee (${formatInrFromPaise(
                        values.baseAmountPaise + values.taxAmountPaise
                      )}) for ${edition.title}.`,
                      onVerified: async (token) => {
                        const created = await editionsService.createFeeVersion(
                          eventId,
                          {
                            baseAmountPaise: values.baseAmountPaise,
                            taxAmountPaise: values.taxAmountPaise,
                            taxTreatment: values.taxTreatment,
                            legalIssuerName: values.legalIssuerName,
                            gstNumber: values.gstNumber?.trim() || undefined
                          },
                          token
                        );
                        await Promise.all([
                          queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] }),
                          queryClient.invalidateQueries({ queryKey: ['admin', 'fee-versions', eventId] })
                        ]);
                        notify({
                          title: `Fee v${created.versionNumber} activated`,
                          description: `Total payable: ${formatInrFromPaise(created.totalAmountPaise)}`,
                          tone: 'success'
                        });
                      }
                    });
                  })}
                  className="max-w-2xl space-y-4"
                >
                  <FormSection title="Fee breakdown (in Paise)">
                    <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                      <FormField label="Base amount (paise)" htmlFor="fee-base" required>
                        <TextInput id="fee-base" type="number" {...feeForm.register('baseAmountPaise')} />
                      </FormField>
                      <FormField label="Tax / GST (paise)" htmlFor="fee-tax" required>
                        <TextInput id="fee-tax" type="number" {...feeForm.register('taxAmountPaise')} />
                      </FormField>
                    </div>
                    <div className="rounded-xl border border-[var(--line)] bg-white px-4 py-3 text-xs">
                      Total registration fee:{' '}
                      <strong className="font-editorial text-lg text-[var(--ink)]">
                        {formatInrFromPaise(Number(watchedBase) + Number(watchedTax))}
                      </strong>
                    </div>
                    <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                      <FormField label="Tax treatment" htmlFor="fee-treat" required>
                        <TextInput id="fee-treat" {...feeForm.register('taxTreatment')} />
                      </FormField>
                      <FormField label="Legal issuer name" htmlFor="fee-issuer" required>
                        <TextInput id="fee-issuer" {...feeForm.register('legalIssuerName')} />
                      </FormField>
                    </div>
                    <FormField label="GSTIN (optional)" htmlFor="fee-gst">
                      <TextInput id="fee-gst" placeholder="29AAAAA0000A1Z5" {...feeForm.register('gstNumber')} />
                    </FormField>
                  </FormSection>

                  <FormActions>
                    <PrimaryButton type="submit">
                      <ShieldCheck className="h-4 w-4" />
                      Create & Activate Fee Version
                    </PrimaryButton>
                  </FormActions>
                </form>
              </PanelCard>

              <PanelCard
                title="Fee version history"
                subtitle="Previously paid Razorpay orders preserve the fee version locked at checkout."
              >
                {feeHistoryQuery.isLoading ? (
                  <LoadingSkeleton className="h-36" />
                ) : (feeHistoryQuery.data?.items.length ?? 0) === 0 ? (
                  <p className="m-0 text-xs text-[var(--muted)]">No fee versions created yet.</p>
                ) : (
                  <div className="space-y-2.5">
                    {feeHistoryQuery.data!.items.map((fee) => (
                      <div
                        key={fee.id}
                        className="flex items-start justify-between gap-2 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3 text-xs"
                      >
                        <div className="space-y-0.5">
                          <div className="flex items-center gap-2">
                            <strong>v{fee.versionNumber}</strong>
                            <span>·</span>
                            <strong className="text-[var(--ink)]">
                              {formatInrFromPaise(fee.totalAmountPaise)}
                            </strong>
                          </div>
                          <p className="m-0 text-[11px] text-[var(--muted)]">
                            Base {formatInrFromPaise(fee.baseAmountPaise)} + Tax{' '}
                            {formatInrFromPaise(fee.taxAmountPaise)} ({fee.taxTreatment})
                          </p>
                          <p className="m-0 text-[10px] text-[var(--muted)]">
                            Issuer: {fee.legalIssuerName}
                            {fee.gstNumber ? ` · GSTIN ${fee.gstNumber}` : ''} ·{' '}
                            {formatIstDateTime(fee.publishedAt || fee.createdAt)}
                          </p>
                        </div>
                        <StatusBadge
                          status={fee.isActive ? 'VERIFIED' : 'COMPLETED'}
                          label={fee.isActive ? 'Active' : 'Historical'}
                        />
                      </div>
                    ))}
                  </div>
                )}
              </PanelCard>
            </div>
          )}

          {activeTab === 'operations' && (
            <ResponsiveGrid cols={3}>
              {[
                { label: 'Contestants & Applications', href: '/applications', desc: 'Applicant roster, search, and assignments' },
                { label: 'Events & Schedule', href: '/events', desc: 'Auditions, bootcamp, and finale calendar' },
                { label: 'Sponsors & Partners', href: '/sponsors', desc: 'Tiers, sponsors, and partnership leads' },
                { label: 'Notifications', href: '/notifications', desc: 'Segment campaigns and dual approval' },
                { label: 'Reports & Exports', href: '/reports', desc: 'Sanitized CSV export jobs' },
                { label: 'Audit History', href: '/audit', desc: 'Immutable security & operational logs' }
              ].map((mod) => (
                <Link key={mod.href} href={mod.href} className="no-underline">
                  <PanelCard title={mod.label} subtitle={mod.desc} className="h-full hover:border-[#D5AD6A]">
                    <span className="text-xs font-semibold text-[#7955A5]">Open module →</span>
                  </PanelCard>
                </Link>
              ))}
            </ResponsiveGrid>
          )}
        </div>
      )}

      {stepUpState && (
        <StepUpDialog
          open={stepUpState.open}
          scope={stepUpState.scope}
          description={stepUpState.description}
          onClose={() => setStepUpState(null)}
          onVerified={stepUpState.onVerified}
        />
      )}
    </OrganizerAppShell>
  );
}
