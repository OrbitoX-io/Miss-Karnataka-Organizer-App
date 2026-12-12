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
import {
  formatInrFromPaise,
  formatIstDateTime,
  formatIstDateTimeInput,
  parseIstDateTimeInput,
} from '../../lib/format';
import { MysorePalaceDecoration } from '../../components/branding/BrandMarks';
import { PanelCard } from '../../components/cards/Cards';
import { FeeConfigurationCard } from '../../components/finance/FeeConfigurationCard';
import { ConfirmDialog } from '../../components/dialogs/ConfirmDialog';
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
  TextInput,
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
  'ARCHIVED',
];

const updateSchema = z.object({
  title: z.string().trim().min(3),
  editionLabel: z.string().trim().min(2),
  registrationOpensAt: z.string().optional(),
  registrationClosesAt: z.string().optional(),
});

const NATIONALITY_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'INDIAN_CITIZEN', label: 'Indian Citizen' },
  { value: 'OCI_HOLDER', label: 'OCI Cardholder' },
  { value: 'NRI', label: 'Non-Resident Indian (NRI)' },
];

const DECLARATION_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'ELIGIBILITY_TRUE', label: 'Confirms all eligibility information is truthful' },
  { value: 'TERMS_AND_PRIVACY', label: 'Accepts terms, guidelines & privacy notice' },
  { value: 'ORIGINAL_PHOTOS', label: 'Confirms submitted photos are recent & unedited' },
];

const DOCUMENT_TYPE_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'AADHAAR', label: 'Aadhaar Card' },
  { value: 'PASSPORT', label: 'Indian Passport' },
  { value: 'VOTER_ID', label: 'Voter ID (EPIC)' },
  { value: 'DRIVING_LICENSE', label: 'Driving License' },
];

const KARNATAKA_RULE_OPTIONS: Array<{ value: string; label: string }> = [
  {
    value: 'BIRTH_OR_NATIVE_OR_RESIDENCE_OR_DOMICILE',
    label: 'Auto-qualify Karnataka birth, native, residence, or domicile',
  },
  {
    value: 'STRICT_OR_MANUAL_DOMICILE',
    label: 'Require manual verifier review for domicile-only evidence',
  },
];

const MARITAL_RULE_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'UNMARRIED', label: 'Unmarried only (UNMARRIED)' },
  { value: 'SINGLE', label: 'Single (SINGLE)' },
];

const eligibilitySchema = z.object({
  ageMinYears: z.coerce.number().int().min(16).max(40),
  ageMaxYears: z.coerce.number().int().min(18).max(50),
  ageCutoffDate: z.string().min(10, 'Select cutoff date'),
  minHeightCm: z.coerce.number().int().min(120).max(220),
  nationalityCategories: z.array(z.string()).min(1, 'Select at least one nationality category.'),
  maritalStatusRule: z.string().min(2, 'Select marital eligibility rule.'),
  karnatakaRule: z.string().min(2, 'Select Karnataka connection rule.'),
  requiredDeclarations: z.array(z.string()).min(1, 'Select at least one required declaration.'),
  requiredDocumentTypes: z.array(z.string()).min(1, 'Select at least one identity document type.'),
  rulesTextVersion: z.string().min(2, 'Version code is required.'),
});

export function EditionDetailWorkspace({ eventId }: { eventId: string }) {
  const { editions, selectEdition, isLoading, error, refetchEditions } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [activeTab, setActiveTab] = useState<TabKey>('overview');
  const [targetState, setTargetState] = useState<EditionState>('REGISTRATION_OPEN');
  const [draftEligibilityId, setDraftEligibilityId] = useState<string | null>(null);
  const [confirmState, setConfirmState] = useState<{
    open: boolean;
    title: string;
    description: string;
    confirmLabel: string;
    onConfirm: () => Promise<void>;
  } | null>(null);
  const [confirmBusy, setConfirmBusy] = useState(false);

  useEffect(() => {
    selectEdition(eventId);
  }, [eventId, selectEdition]);

  const edition = editions.find((e) => e.id === eventId) ?? null;

  const rulesQuery = useQuery({
    queryKey: ['public', 'eligibility-rules', eventId],
    queryFn: () => editionsService.getPublishedEligibilityRules(eventId),
    enabled: Boolean(eventId),
    retry: false,
  });

  const eligibilityHistoryQuery = useQuery({
    queryKey: ['admin', 'eligibility-versions', eventId],
    queryFn: () => editionsService.listEligibilityVersions(eventId),
    enabled: Boolean(eventId),
    retry: false,
  });

  const feeHistoryQuery = useQuery({
    queryKey: ['admin', 'fee-versions', eventId],
    queryFn: () => editionsService.listFeeVersions(eventId),
    enabled: Boolean(eventId),
    retry: false,
  });

  const configForm = useForm<z.infer<typeof updateSchema>>({
    resolver: zodResolver(updateSchema),
  });

  useEffect(() => {
    if (!edition) return;
    setTargetState(edition.state);
    configForm.reset({
      title: edition.title,
      editionLabel: edition.editionLabel,
      registrationOpensAt: formatIstDateTimeInput(edition.registrationOpensAt),
      registrationClosesAt: formatIstDateTimeInput(edition.registrationClosesAt),
    });
  }, [edition, configForm]);

  const eligForm = useForm<z.infer<typeof eligibilitySchema>>({
    resolver: zodResolver(eligibilitySchema),
    defaultValues: {
      ageMinYears: 18,
      ageMaxYears: 27,
      ageCutoffDate: '2027-01-01',
      minHeightCm: 160,
      nationalityCategories: ['INDIAN_CITIZEN', 'OCI_HOLDER'],
      maritalStatusRule: 'UNMARRIED',
      karnatakaRule: 'BIRTH_OR_NATIVE_OR_RESIDENCE_OR_DOMICILE',
      requiredDeclarations: ['ELIGIBILITY_TRUE', 'TERMS_AND_PRIVACY', 'ORIGINAL_PHOTOS'],
      requiredDocumentTypes: ['AADHAAR', 'PASSPORT', 'VOTER_ID'],
      rulesTextVersion: 'v2027.1',
    },
  });

  const latestEligibilitySnapshot =
    rulesQuery.data ?? eligibilityHistoryQuery.data?.items?.[0] ?? null;

  useEffect(() => {
    if (!latestEligibilitySnapshot || eligForm.formState.isDirty) return;
    eligForm.reset({
      ageMinYears: latestEligibilitySnapshot.ageMinYears,
      ageMaxYears: latestEligibilitySnapshot.ageMaxYears,
      ageCutoffDate: latestEligibilitySnapshot.ageCutoffDate.slice(0, 10),
      minHeightCm: latestEligibilitySnapshot.minHeightCm,
      nationalityCategories:
        latestEligibilitySnapshot.nationalityCategories.length > 0
          ? latestEligibilitySnapshot.nationalityCategories
          : ['INDIAN_CITIZEN'],
      maritalStatusRule: latestEligibilitySnapshot.maritalStatusRule || 'UNMARRIED',
      karnatakaRule:
        latestEligibilitySnapshot.karnatakaRule || 'BIRTH_OR_NATIVE_OR_RESIDENCE_OR_DOMICILE',
      requiredDeclarations:
        latestEligibilitySnapshot.requiredDeclarations.length > 0
          ? latestEligibilitySnapshot.requiredDeclarations
          : ['ELIGIBILITY_TRUE'],
      requiredDocumentTypes:
        latestEligibilitySnapshot.requiredDocumentTypes.length > 0
          ? latestEligibilitySnapshot.requiredDocumentTypes
          : ['AADHAAR'],
      rulesTextVersion: latestEligibilitySnapshot.rulesTextVersion || 'v2027.1',
    });
  }, [eligForm, latestEligibilitySnapshot]);

  const activeOrLatestFee =
    feeHistoryQuery.data?.items.find((f) => f.isActive) ?? feeHistoryQuery.data?.items?.[0] ?? null;

  const updateMutation = useMutation({
    mutationFn: (values: z.infer<typeof updateSchema>) =>
      editionsService.updateEvent(eventId, {
        title: values.title,
        editionLabel: values.editionLabel,
        registrationOpensAt: parseIstDateTimeInput(values.registrationOpensAt),
        registrationClosesAt: parseIstDateTimeInput(values.registrationClosesAt),
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] });
      notify({ title: 'Edition configuration saved', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const createEligMutation = useMutation({
    mutationFn: (values: z.infer<typeof eligibilitySchema>) =>
      editionsService.createEligibilityVersion(eventId, {
        ageMinYears: values.ageMinYears,
        ageMaxYears: values.ageMaxYears,
        ageCutoffDate: values.ageCutoffDate,
        minHeightCm: values.minHeightCm,
        nationalityCategories: values.nationalityCategories,
        maritalStatusRule: values.maritalStatusRule.trim(),
        karnatakaRule: values.karnatakaRule.trim(),
        requiredDeclarations: values.requiredDeclarations,
        requiredDocumentTypes: values.requiredDocumentTypes,
        rulesTextVersion: values.rulesTextVersion.trim(),
      }),
    onSuccess: async (created) => {
      setDraftEligibilityId(created.id);
      await queryClient.invalidateQueries({ queryKey: ['admin', 'eligibility-versions', eventId] });
      notify({
        title: `Eligibility v${created.versionNumber} drafted`,
        description: 'Click Publish to activate this rule snapshot for contestants.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Draft creation failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const watchedNationalities = eligForm.watch('nationalityCategories') ?? [];
  const watchedDeclarations = eligForm.watch('requiredDeclarations') ?? [];
  const watchedDocTypes = eligForm.watch('requiredDocumentTypes') ?? [];

  const toggleEligArrayItem = (
    field: 'nationalityCategories' | 'requiredDeclarations' | 'requiredDocumentTypes',
    value: string,
  ) => {
    const current = eligForm.getValues(field);
    const next = current.includes(value)
      ? current.filter((item) => item !== value)
      : [...current, value];
    eligForm.setValue(field, next, { shouldDirty: true, shouldValidate: true });
  };

  return (
    <OrganizerAppShell
      section="Pageant Editions"
      detail={edition?.editionLabel || eventId.slice(0, 8)}
    >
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
          <div
            role="tablist"
            aria-label="Edition workspace sections"
            className="flex flex-wrap gap-2 border-b border-[var(--line)] pb-3"
          >
            {(
              [
                ['overview', 'Overview & Lifecycle'],
                ['configuration', 'Configuration'],
                ['eligibility', 'Eligibility Rules'],
                ['fees', 'Registration Fees'],
                ['operations', 'Edition Modules'],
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
                subtitle="Transitioning edition state requires explicit confirmation under EVENT_PUBLISH."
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
                      <dd
                        className="m-0 mt-1 font-semibold text-[var(--ink)]"
                        title={edition.activeEligibilityVersionId || undefined}
                      >
                        {rulesQuery.data
                          ? `v${rulesQuery.data.versionNumber} (${rulesQuery.data.rulesTextVersion})`
                          : edition.activeEligibilityVersionId
                            ? 'Published'
                            : 'Not published'}
                      </dd>
                    </div>
                    <div>
                      <dt className="text-[var(--muted)]">Active fee version</dt>
                      <dd
                        className="m-0 mt-1 font-semibold text-[var(--ink)]"
                        title={edition.activeFeeVersionId || undefined}
                      >
                        {activeOrLatestFee
                          ? `v${activeOrLatestFee.versionNumber} · ${
                              activeOrLatestFee.totalAmountPaise === 0
                                ? 'Free · ₹0'
                                : formatInrFromPaise(activeOrLatestFee.totalAmountPaise)
                            }`
                          : edition.activeFeeVersionId
                            ? 'Configured'
                            : 'Not configured'}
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
                        setConfirmState({
                          open: true,
                          title: 'Confirm Publication State Transition',
                          description: `Transition "${edition.title}" from ${edition.state} to ${targetState}?`,
                          confirmLabel: `Apply ${targetState}`,
                          onConfirm: async () => {
                            await editionsService.publishAction(eventId, targetState);
                            await queryClient.invalidateQueries({
                              queryKey: ['admin', 'editions'],
                            });
                            notify({
                              title: 'Publication state updated',
                              description: `${edition.title} is now ${targetState}.`,
                              tone: 'success',
                            });
                          },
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
                  <FormField
                    label="Edition title"
                    htmlFor="cfg-title"
                    error={configForm.formState.errors.title?.message}
                    required
                  >
                    <TextInput id="cfg-title" {...configForm.register('title')} />
                  </FormField>
                  <FormField
                    label="Edition label"
                    htmlFor="cfg-label"
                    error={configForm.formState.errors.editionLabel?.message}
                    required
                  >
                    <TextInput id="cfg-label" {...configForm.register('editionLabel')} />
                  </FormField>
                </div>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <FormField
                    label="Registration opens (IST)"
                    htmlFor="cfg-opens"
                    error={configForm.formState.errors.registrationOpensAt?.message}
                  >
                    <DateField id="cfg-opens" {...configForm.register('registrationOpensAt')} />
                  </FormField>
                  <FormField
                    label="Registration closes (IST)"
                    htmlFor="cfg-closes"
                    error={configForm.formState.errors.registrationClosesAt?.message}
                  >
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
                    <p className="mt-1 text-[11px] text-[#356F52]">
                      Publishing activates this immutable rule snapshot for contestants.
                    </p>
                    <PrimaryButton
                      type="button"
                      className="mt-3"
                      onClick={async () => {
                        try {
                          await editionsService.publishEligibilityVersion(
                            eventId,
                            draftEligibilityId,
                          );
                          setDraftEligibilityId(null);
                          await Promise.all([
                            queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] }),
                            queryClient.invalidateQueries({
                              queryKey: ['public', 'eligibility-rules', eventId],
                            }),
                            queryClient.invalidateQueries({
                              queryKey: ['admin', 'eligibility-versions', eventId],
                            }),
                          ]);
                          notify({
                            title: 'Eligibility version published',
                            tone: 'success',
                          });
                        } catch (err) {
                          notify({
                            title: 'Publish failed',
                            description: getErrorMessage(err),
                            tone: 'error',
                          });
                        }
                      }}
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
                    Submitted applications remain bound to the snapshot version recorded at
                    submission.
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
                              Age {ver.ageMinYears}–{ver.ageMaxYears} · Min height {ver.minHeightCm}{' '}
                              cm ·{' '}
                              {ver.publishedAt
                                ? `Published ${formatIstDateTime(ver.publishedAt)}`
                                : 'Draft'}
                            </p>
                          </div>
                          <div className="flex items-center gap-2">
                            {ver.isActive ? (
                              <StatusBadge status="VERIFIED" label="Active" />
                            ) : ver.publishedAt ? (
                              <StatusBadge status="COMPLETED" label="Historical" />
                            ) : (
                              <>
                                <StatusBadge status="DRAFT" label="Draft" />
                                <SecondaryButton
                                  type="button"
                                  className="px-2.5 py-1 text-[11px]"
                                  onClick={async () => {
                                    try {
                                      await editionsService.publishEligibilityVersion(
                                        eventId,
                                        ver.id,
                                      );
                                      if (draftEligibilityId === ver.id) {
                                        setDraftEligibilityId(null);
                                      }
                                      await Promise.all([
                                        queryClient.invalidateQueries({
                                          queryKey: ['admin', 'editions'],
                                        }),
                                        queryClient.invalidateQueries({
                                          queryKey: ['public', 'eligibility-rules', eventId],
                                        }),
                                        queryClient.invalidateQueries({
                                          queryKey: ['admin', 'eligibility-versions', eventId],
                                        }),
                                      ]);
                                      notify({
                                        title: `Eligibility v${ver.versionNumber} published`,
                                        tone: 'success',
                                      });
                                    } catch (err) {
                                      notify({
                                        title: 'Publish failed',
                                        description: getErrorMessage(err),
                                        tone: 'error',
                                      });
                                    }
                                  }}
                                >
                                  Publish
                                </SecondaryButton>
                              </>
                            )}
                          </div>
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
                    <FormField
                      label="Min age"
                      htmlFor="el-min-age"
                      error={eligForm.formState.errors.ageMinYears?.message}
                      required
                    >
                      <TextInput
                        id="el-min-age"
                        type="number"
                        {...eligForm.register('ageMinYears')}
                      />
                    </FormField>
                    <FormField
                      label="Max age"
                      htmlFor="el-max-age"
                      error={eligForm.formState.errors.ageMaxYears?.message}
                      required
                    >
                      <TextInput
                        id="el-max-age"
                        type="number"
                        {...eligForm.register('ageMaxYears')}
                      />
                    </FormField>
                    <FormField
                      label="Min height (cm)"
                      htmlFor="el-height"
                      error={eligForm.formState.errors.minHeightCm?.message}
                      required
                    >
                      <TextInput
                        id="el-height"
                        type="number"
                        {...eligForm.register('minHeightCm')}
                      />
                    </FormField>
                  </div>

                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                    <FormField
                      label="Age cutoff date"
                      htmlFor="el-cutoff"
                      error={eligForm.formState.errors.ageCutoffDate?.message}
                      required
                    >
                      <DateField
                        id="el-cutoff"
                        type="date"
                        {...eligForm.register('ageCutoffDate')}
                      />
                    </FormField>
                    <FormField
                      label="Rules text version"
                      htmlFor="el-ver"
                      error={eligForm.formState.errors.rulesTextVersion?.message}
                      required
                    >
                      <TextInput id="el-ver" {...eligForm.register('rulesTextVersion')} />
                    </FormField>
                  </div>

                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                    <FormField
                      label="Marital status rule"
                      htmlFor="el-marital"
                      error={eligForm.formState.errors.maritalStatusRule?.message}
                      required
                    >
                      <SelectField id="el-marital" {...eligForm.register('maritalStatusRule')}>
                        {MARITAL_RULE_OPTIONS.map((opt) => (
                          <option key={opt.value} value={opt.value}>
                            {opt.label}
                          </option>
                        ))}
                      </SelectField>
                    </FormField>
                    <FormField
                      label="Karnataka connection rule"
                      htmlFor="el-ka"
                      error={eligForm.formState.errors.karnatakaRule?.message}
                      required
                    >
                      <SelectField id="el-ka" {...eligForm.register('karnatakaRule')}>
                        {KARNATAKA_RULE_OPTIONS.map((opt) => (
                          <option key={opt.value} value={opt.value}>
                            {opt.label}
                          </option>
                        ))}
                      </SelectField>
                    </FormField>
                  </div>

                  <div className="space-y-1.5">
                    <span className="block text-xs font-semibold tracking-wide text-[#49394F]">
                      Accepted nationality categories <span className="text-[#B3261E]">*</span>
                    </span>
                    <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
                      {NATIONALITY_OPTIONS.map((opt) => (
                        <label
                          key={opt.value}
                          className="flex cursor-pointer items-center gap-2 rounded-lg border border-[var(--line)] bg-white px-3 py-2 text-xs"
                        >
                          <input
                            type="checkbox"
                            checked={watchedNationalities.includes(opt.value)}
                            onChange={() => toggleEligArrayItem('nationalityCategories', opt.value)}
                            className="accent-[#28192F]"
                          />
                          <span>{opt.label}</span>
                        </label>
                      ))}
                    </div>
                    {eligForm.formState.errors.nationalityCategories?.message && (
                      <p role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
                        {eligForm.formState.errors.nationalityCategories.message}
                      </p>
                    )}
                  </div>

                  <div className="space-y-1.5">
                    <span className="block text-xs font-semibold tracking-wide text-[#49394F]">
                      Required contestant declarations <span className="text-[#B3261E]">*</span>
                    </span>
                    <div className="space-y-1.5">
                      {DECLARATION_OPTIONS.map((opt) => (
                        <label
                          key={opt.value}
                          className="flex cursor-pointer items-center gap-2 rounded-lg border border-[var(--line)] bg-white px-3 py-2 text-xs"
                        >
                          <input
                            type="checkbox"
                            checked={watchedDeclarations.includes(opt.value)}
                            onChange={() => toggleEligArrayItem('requiredDeclarations', opt.value)}
                            className="accent-[#28192F]"
                          />
                          <span>{opt.label}</span>
                        </label>
                      ))}
                    </div>
                    {eligForm.formState.errors.requiredDeclarations?.message && (
                      <p role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
                        {eligForm.formState.errors.requiredDeclarations.message}
                      </p>
                    )}
                  </div>

                  <div className="space-y-1.5">
                    <span className="block text-xs font-semibold tracking-wide text-[#49394F]">
                      Accepted identity documents <span className="text-[#B3261E]">*</span>
                    </span>
                    <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
                      {DOCUMENT_TYPE_OPTIONS.map((opt) => (
                        <label
                          key={opt.value}
                          className="flex cursor-pointer items-center gap-2 rounded-lg border border-[var(--line)] bg-white px-3 py-2 text-xs"
                        >
                          <input
                            type="checkbox"
                            checked={watchedDocTypes.includes(opt.value)}
                            onChange={() => toggleEligArrayItem('requiredDocumentTypes', opt.value)}
                            className="accent-[#28192F]"
                          />
                          <span>{opt.label}</span>
                        </label>
                      ))}
                    </div>
                    {eligForm.formState.errors.requiredDocumentTypes?.message && (
                      <p role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
                        {eligForm.formState.errors.requiredDocumentTypes.message}
                      </p>
                    )}
                  </div>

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
            <FeeConfigurationCard eventId={eventId} editionLabel={edition.editionLabel} />
          )}

          {activeTab === 'operations' && (
            <ResponsiveGrid cols={3}>
              {[
                {
                  label: 'Contestants & Applications',
                  href: '/contestants',
                  desc: 'Applicant roster, search, and assignments',
                },
                {
                  label: 'Events & Schedule',
                  href: '/events',
                  desc: 'Auditions, bootcamp, and finale calendar',
                },
                {
                  label: 'Sponsors & Partners',
                  href: '/sponsors',
                  desc: 'Tiers, sponsors, and partnership leads',
                },
                {
                  label: 'Notifications',
                  href: '/notifications',
                  desc: 'Segment campaigns and dual approval',
                },
                { label: 'Reports & Exports', href: '/reports', desc: 'Sanitized CSV export jobs' },
                {
                  label: 'Audit History',
                  href: '/audit',
                  desc: 'Immutable security & operational logs',
                },
              ].map((mod) => (
                <Link key={mod.href} href={mod.href} className="no-underline">
                  <PanelCard
                    title={mod.label}
                    subtitle={mod.desc}
                    className="h-full hover:border-[#D5AD6A]"
                  >
                    <span className="text-xs font-semibold text-[#7955A5]">Open module →</span>
                  </PanelCard>
                </Link>
              ))}
            </ResponsiveGrid>
          )}
        </div>
      )}

      {confirmState && (
        <ConfirmDialog
          open={confirmState.open}
          title={confirmState.title}
          description={confirmState.description}
          confirmLabel={confirmState.confirmLabel}
          loading={confirmBusy}
          onClose={() => setConfirmState(null)}
          onConfirm={async () => {
            setConfirmBusy(true);
            try {
              await confirmState.onConfirm();
              setConfirmState(null);
            } catch (err) {
              notify({
                title: 'Action failed',
                description: getErrorMessage(err),
                tone: 'error',
              });
            } finally {
              setConfirmBusy(false);
            }
          }}
        />
      )}
    </OrganizerAppShell>
  );
}
