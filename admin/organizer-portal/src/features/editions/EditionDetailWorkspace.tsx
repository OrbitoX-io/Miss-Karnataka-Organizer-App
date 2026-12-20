'use client';

import React, { Suspense, useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  ArrowLeft,
  ArrowRight,
  Bell,
  CalendarDays,
  Check,
  CheckCircle2,
  Clock,
  FileSpreadsheet,
  Handshake,
  History,
  ShieldCheck,
  Trophy,
  Users,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { editionsService } from '../../services/editions.service';
import { eventsService } from '../../services/events.service';
import { selectionService } from '../../services/selection.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { EditionMediaSlot, EditionState, UpdateEventDto } from '../../services/api/types';
import {
  formatInrFromPaise,
  formatIstDateTime,
  formatIstDateTimeInput,
  parseIstDateTimeInput,
} from '../../lib/format';
import { CrownMark, MysorePalaceDecoration } from '../../components/branding/BrandMarks';
import { FeeConfigurationCard } from '../../components/finance/FeeConfigurationCard';
import { ConfirmDialog } from '../../components/dialogs/ConfirmDialog';
import { AlertBanner, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DateField,
  FormActions,
  FormField,
  PrimaryButton,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import {
  GlassPanel,
  StudioDropdown,
  StudioPageHeader,
} from '../../components/studio/StudioPrimitives';
import { computeEditionReadiness } from '../overview/overview-utils';
import { humanizeEnum } from '../contestants/contestant-labels';
import { EditionMediaField } from './EditionMediaField';
import {
  EDITION_MEDIA_OPTIONS,
  emptyEditionMediaFiles,
  editionMediaUpdate,
  uploadSelectedEditionMedia,
  type EditionMediaAssetIds,
  type EditionMediaErrors,
  type EditionMediaFiles,
  type EditionMediaStatuses,
} from './edition-media';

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
  publicSlug: z.string().trim().min(3),
  description: z.string().optional(),
  tagline: z.string().optional(),
  publicInformation: z.string().optional(),
  supportEmail: z.string().optional(),
  supportPhone: z.string().optional(),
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

const VALID_TABS: TabKey[] = ['overview', 'configuration', 'eligibility', 'fees', 'operations'];

function EditionDetailWorkspaceInner({ eventId }: { eventId: string }) {
  const searchParams = useSearchParams();
  const tabParam = searchParams.get('tab') as TabKey | null;
  const initialTab: TabKey = tabParam && VALID_TABS.includes(tabParam) ? tabParam : 'overview';

  const { hasCapability } = useAuth();
  const { editions, selectEdition, isLoading, error, refetchEditions } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const canReadStages = hasCapability('SELECTION_READ');
  const canReadSchedules = hasCapability('EVENT_READ') || hasCapability('SCHEDULE_MANAGE');

  const [activeTab, setActiveTab] = useState<TabKey>(initialTab);

  useEffect(() => {
    if (tabParam && VALID_TABS.includes(tabParam)) {
      setActiveTab(tabParam);
    }
  }, [tabParam]);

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
  const [mediaFiles, setMediaFiles] = useState<EditionMediaFiles>(emptyEditionMediaFiles);
  const [mediaAssetIds, setMediaAssetIds] = useState<EditionMediaAssetIds>({});
  const [mediaErrors, setMediaErrors] = useState<EditionMediaErrors>({});
  const [mediaStatuses, setMediaStatuses] = useState<EditionMediaStatuses>({});
  const [removedMediaSlots, setRemovedMediaSlots] = useState<Record<EditionMediaSlot, boolean>>({
    logo: false,
    cover: false,
    hero: false,
  });
  const mediaEditionIdRef = useRef<string | null>(null);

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

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', eventId],
    queryFn: () => selectionService.listStages(eventId),
    enabled: Boolean(eventId) && canReadStages,
    retry: false,
  });

  const schedulesQuery = useQuery({
    queryKey: ['admin', 'schedules', eventId],
    queryFn: () => eventsService.listSchedules(eventId),
    enabled: Boolean(eventId) && canReadSchedules,
    retry: false,
  });

  const configForm = useForm<z.infer<typeof updateSchema>>({
    resolver: zodResolver(updateSchema),
  });

  useEffect(() => {
    if (!edition) return;
    if (mediaEditionIdRef.current !== edition.id) {
      mediaEditionIdRef.current = edition.id;
      setMediaFiles(emptyEditionMediaFiles());
      setMediaAssetIds({});
      setMediaErrors({});
      setMediaStatuses({});
      setRemovedMediaSlots({ logo: false, cover: false, hero: false });
    }
    setTargetState(edition.state);
    const supportConfig =
      edition.supportConfigJson && typeof edition.supportConfigJson === 'object'
        ? edition.supportConfigJson
        : {};
    configForm.reset({
      title: edition.title,
      editionLabel: edition.editionLabel,
      publicSlug: edition.publicSlug,
      description: typeof supportConfig.description === 'string' ? supportConfig.description : '',
      tagline: typeof supportConfig.tagline === 'string' ? supportConfig.tagline : '',
      publicInformation:
        typeof supportConfig.publicInformation === 'string' ? supportConfig.publicInformation : '',
      supportEmail:
        typeof supportConfig.supportEmail === 'string' ? supportConfig.supportEmail : '',
      supportPhone:
        typeof supportConfig.supportPhone === 'string' ? supportConfig.supportPhone : '',
      registrationOpensAt: formatIstDateTimeInput(edition.registrationOpensAt),
      registrationClosesAt: formatIstDateTimeInput(edition.registrationClosesAt),
    });
  }, [edition, configForm]);

  useEffect(() => {
    if (!edition) return;
    const clearedSlots = EDITION_MEDIA_OPTIONS.filter(
      ({ slot, assetField }) => removedMediaSlots[slot] && edition[assetField] == null,
    );
    if (clearedSlots.length === 0) return;
    setRemovedMediaSlots((previous) => {
      const next = { ...previous };
      clearedSlots.forEach(({ slot }) => {
        next[slot] = false;
      });
      return next;
    });
  }, [edition, removedMediaSlots]);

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

  const readiness = useMemo(() => {
    if (!edition) return null;
    const stageCount = stagesQuery.data?.length ?? edition.selectionStageCount ?? 0;
    const publishedScheduleCount = schedulesQuery.data?.items
      ? schedulesQuery.data.items.filter((s) => s.published).length
      : (edition.publishedScheduleCount ?? 0);
    return computeEditionReadiness(edition, stageCount, publishedScheduleCount);
  }, [edition, stagesQuery.data, schedulesQuery.data]);

  const updateMutation = useMutation({
    mutationFn: async (values: z.infer<typeof updateSchema>) => {
      const uploadResult = await uploadSelectedEditionMedia(
        eventId,
        mediaFiles,
        mediaAssetIds,
        (slot, status) => setMediaStatuses((previous) => ({ ...previous, [slot]: status })),
      );
      setMediaAssetIds(uploadResult.assetIds);
      setMediaErrors(uploadResult.errors);

      const mediaUpdate = EDITION_MEDIA_OPTIONS.reduce<Partial<UpdateEventDto>>(
        (payload, { slot }) => {
          if (removedMediaSlots[slot]) {
            Object.assign(payload, editionMediaUpdate(slot, null));
          } else if (
            mediaFiles[slot] &&
            uploadResult.assetIds[slot] &&
            !uploadResult.errors[slot]
          ) {
            Object.assign(payload, editionMediaUpdate(slot, uploadResult.assetIds[slot] ?? null));
          }
          return payload;
        },
        {},
      );
      const saved = await editionsService.updateEvent(eventId, {
        title: values.title,
        editionLabel: values.editionLabel,
        publicSlug: values.publicSlug,
        description: values.description?.trim() ?? '',
        tagline: values.tagline?.trim() ?? '',
        publicInformation: values.publicInformation?.trim() ?? '',
        supportEmail: values.supportEmail?.trim() ?? '',
        supportPhone: values.supportPhone?.trim() ?? '',
        registrationOpensAt: parseIstDateTimeInput(values.registrationOpensAt),
        registrationClosesAt: parseIstDateTimeInput(values.registrationClosesAt),
        ...mediaUpdate,
      });
      return { saved, uploadResult };
    },
    onSuccess: async ({ uploadResult }) => {
      const successfulSlots = EDITION_MEDIA_OPTIONS.map(({ slot }) => slot).filter(
        (slot) => mediaFiles[slot] && !uploadResult.errors[slot],
      );
      setMediaFiles((previous) => {
        const next = { ...previous };
        successfulSlots.forEach((slot) => {
          next[slot] = null;
        });
        return next;
      });
      setMediaStatuses((previous) => {
        const next = { ...previous };
        successfulSlots.forEach((slot) => {
          next[slot] = 'Saved';
        });
        return next;
      });
      await queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] });
      if (Object.keys(uploadResult.errors).length > 0) {
        notify({
          title: 'Edition details saved; some images need attention',
          description: 'Review the image upload errors and retry the save.',
          tone: 'error',
        });
      } else {
        notify({ title: 'Edition configuration saved', tone: 'success' });
      }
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
  const watchedMaritalRule = eligForm.watch('maritalStatusRule');
  const watchedKarnatakaRule = eligForm.watch('karnatakaRule');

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
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={edition ? `EDITION WORKSPACE · ${edition.editionLabel}` : 'EDITION WORKSPACE'}
          title={edition?.title || 'Edition Workspace'}
          description="Manage this edition's identity, eligibility rules, registration fees, and operational readiness."
          actions={
            <div className="flex flex-wrap items-center gap-2">
              {edition && <StatusBadge status={edition.state} />}
              <Link
                href="/editions"
                className="inline-flex h-9 items-center gap-1.5 rounded-[11px] border border-white/95 bg-white/85 px-3 text-[11px] font-bold text-[#6f5d85] no-underline shadow-[0_5px_14px_rgba(92,72,130,0.04)] transition-colors hover:bg-white hover:text-[#211b2b]"
              >
                <ArrowLeft className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                <span>All Editions</span>
              </Link>
            </div>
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
          <>
            {/* Edition Hero & Official Seal */}
            <section
              aria-label="Edition showcase"
              className="grid grid-cols-1 gap-3.5 md:grid-cols-[1.5fr_0.72fr]"
            >
              <div className="rounded-[22px] border border-white bg-gradient-to-br from-[#f3eafa] via-[#eeebfb] to-[#faedf7] p-5 shadow-[0_12px_32px_rgba(102,81,139,0.07)]">
                <div className="text-[9.5px] font-extrabold tracking-[0.16em] text-[#a28db4] uppercase">
                  YOUR PAGEANT, YOUR NEXT CHAPTER
                </div>
                <h2 className="mt-1.5 mb-0 text-[19px] font-bold tracking-[-0.02em] text-[#241d30]">
                  Edition control center
                </h2>
                <p className="mt-1 mb-0 text-[11.5px] text-[#8d829b]">
                  Everything required to prepare {edition.title}, organized in one workspace.
                </p>

                <div className="mt-4 flex flex-wrap gap-6 text-[9.5px] font-semibold tracking-wider text-[#978ba2] uppercase">
                  <div>
                    <span>PUBLIC URL</span>
                    <b className="mt-1 block font-mono text-[11.5px] font-bold tracking-normal text-[#493d55] normal-case">
                      /{edition.publicSlug}
                    </b>
                  </div>
                  <div>
                    <span>TIMEZONE</span>
                    <b className="mt-1 block text-[11.5px] font-bold tracking-normal text-[#493d55] normal-case">
                      {edition.timezone}
                    </b>
                  </div>
                  <div>
                    <span>EDITION LABEL</span>
                    <b className="mt-1 block text-[11.5px] font-bold tracking-normal text-[#493d55] normal-case">
                      {edition.editionLabel}
                    </b>
                  </div>
                </div>
              </div>

              <div className="hidden flex-col items-center justify-center rounded-[22px] border border-white bg-white/75 p-5 text-center shadow-[0_12px_32px_rgba(102,81,139,0.06)] md:flex">
                <CrownMark className="h-9 w-12" />
                <strong className="font-editorial mt-2 text-[20px] font-semibold text-[#5b4475]">
                  Miss Karnataka
                </strong>
                <small className="mt-1 text-[9.5px] font-bold tracking-[0.14em] text-[#9b8fae] uppercase">
                  OFFICIAL EDITION · {edition.editionLabel}
                </small>
              </div>
            </section>

            {/* Workspace Pill Tabs */}
            <div
              role="tablist"
              aria-label="Edition workspace sections"
              className="flex flex-wrap gap-1.5 rounded-[16px] border border-white bg-[#f8f5fc]/90 p-1.5 shadow-[0_6px_18px_rgba(92,72,130,0.04)]"
            >
              {(
                [
                  ['overview', 'Overview & Lifecycle'],
                  ['configuration', 'Configuration'],
                  ['eligibility', 'Eligibility Rules'],
                  ['fees', 'Registration Fees'],
                  ['operations', 'Edition Modules'],
                ] as Array<[TabKey, string]>
              ).map(([key, label]) => {
                const active = activeTab === key;
                return (
                  <button
                    key={key}
                    type="button"
                    role="tab"
                    aria-selected={active}
                    onClick={() => setActiveTab(key)}
                    className={`rounded-[11px] px-3.5 py-2 text-[11px] font-bold transition-all ${
                      active
                        ? 'bg-white text-[#6f49b7] shadow-[0_4px_14px_rgba(119,97,138,0.12)]'
                        : 'text-[#897e96] hover:bg-white/60 hover:text-[#241d30]'
                    }`}
                  >
                    {label}
                  </button>
                );
              })}
            </div>

            {activeTab === 'overview' && (
              <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1.35fr_0.85fr] lg:items-start">
                <GlassPanel
                  className="overflow-visible"
                  title="Edition lifecycle & publication"
                  subtitle="Review configuration readiness before changing edition publication state."
                  action={<StatusBadge status={edition.state} />}
                >
                  <div className="space-y-4">
                    <dl className="m-0 grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">
                          Registration opens · IST
                        </dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          {edition.registrationOpensAt
                            ? formatIstDateTime(edition.registrationOpensAt)
                            : 'Not scheduled'}
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">
                          Registration closes · IST
                        </dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          {edition.registrationClosesAt
                            ? formatIstDateTime(edition.registrationClosesAt)
                            : 'Not scheduled'}
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">
                          Active eligibility version
                        </dt>
                        <dd
                          className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]"
                          title={edition.activeEligibilityVersionId || undefined}
                        >
                          {rulesQuery.data
                            ? `v${rulesQuery.data.versionNumber} (${rulesQuery.data.rulesTextVersion})`
                            : edition.activeEligibilityVersionId
                              ? 'Published'
                              : 'Not published'}
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">
                          Active fee version
                        </dt>
                        <dd
                          className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]"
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

                    <div className="flex flex-col gap-2.5 pt-1 sm:flex-row sm:items-end">
                      <div className="min-w-[210px] flex-1 space-y-1.5">
                        <label
                          htmlFor="target-edition-state"
                          className="block text-[10.5px] font-bold text-[#7c708a]"
                        >
                          Target publication state
                        </label>
                        <StudioDropdown
                          id="target-edition-state"
                          ariaLabel="Target publication state"
                          value={targetState}
                          onChange={(val) => setTargetState(val as EditionState)}
                          options={EDITION_STATES.map((st) => ({
                            value: st,
                            label: humanizeEnum(st),
                            description: st,
                          }))}
                        />
                      </div>

                      <button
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
                        className="inline-flex h-9 shrink-0 items-center justify-center gap-1.5 rounded-[11px] bg-[#211a2b] px-4 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
                      >
                        <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
                        <span>Apply State Transition</span>
                      </button>
                    </div>

                    <p className="m-0 text-[10.5px] text-[#9c92a8]">
                      State transitions require explicit confirmation and <code>EVENT_PUBLISH</code>{' '}
                      permission.
                    </p>
                  </div>
                </GlassPanel>

                <GlassPanel
                  title="Edition readiness"
                  subtitle={
                    readiness
                      ? `${readiness.completedCount} of ${readiness.totalCount} milestones ready`
                      : 'Launch setup status'
                  }
                  action={
                    readiness ? (
                      <span className="rounded-full bg-[#f1eaff] px-2.5 py-0.5 text-[10px] font-bold text-[#6f49b7] tabular-nums">
                        {readiness.percentage}%
                      </span>
                    ) : undefined
                  }
                >
                  {readiness && (
                    <div className="space-y-2.5">
                      {readiness.steps.map((step) => (
                        <Link
                          key={step.id}
                          href={step.href}
                          className="flex items-center gap-2.5 rounded-[11px] px-2 py-1.5 text-[11.5px] font-medium text-[#6f647d] no-underline transition-colors hover:bg-[#f7f3fc] hover:text-[#241d30]"
                        >
                          <span
                            className={`flex h-5 w-5 shrink-0 items-center justify-center rounded-[7px] ${
                              step.done
                                ? 'bg-[#e9f6f0] text-[#458a6d]'
                                : 'bg-[#f1eaff] text-[#8d63d7]'
                            }`}
                          >
                            {step.done ? (
                              <Check className="h-3 w-3" strokeWidth={2.5} aria-hidden="true" />
                            ) : (
                              <Clock className="h-3 w-3" aria-hidden="true" />
                            )}
                          </span>
                          <span className="min-w-0 flex-1 truncate">{step.label}</span>
                          <ArrowRight
                            className="h-3 w-3 shrink-0 text-[#a59ab0]"
                            aria-hidden="true"
                          />
                        </Link>
                      ))}
                    </div>
                  )}

                  <div className="mt-4 rounded-[17px] bg-gradient-to-br from-[#28192f] via-[#34213d] to-[#463156] p-5 text-center text-[#f6e8c7]">
                    <CrownMark className="mx-auto h-7 w-9" />
                    <h3 className="font-editorial mt-2 mb-0 text-[21px] font-semibold text-[#f2dfb8]">
                      {edition.title}
                    </h3>
                    <p className="mt-1 mb-0 text-[10px] tracking-[0.12em] text-[#d7c8df] uppercase">
                      {edition.editionLabel}
                    </p>
                    <div className="mt-3">
                      <MysorePalaceDecoration opacity={0.44} />
                    </div>
                  </div>
                </GlassPanel>
              </div>
            )}

            {activeTab === 'configuration' && (
              <GlassPanel
                title="Edition configuration"
                subtitle="Update display metadata and registration intake windows. Historical application snapshots remain unchanged."
              >
                <form
                  onSubmit={configForm.handleSubmit((values) => updateMutation.mutate(values))}
                  className="max-w-4xl space-y-4"
                >
                  <fieldset
                    disabled={updateMutation.isPending}
                    className="m-0 min-w-0 space-y-4 border-0 p-0"
                  >
                    <section className="rounded-[20px] border border-[#e6dcc9] bg-[#fffdf8] p-4 sm:p-5">
                      <div className="mb-4 flex items-center gap-3 border-b border-[#eee5d5] pb-3">
                        <span className="font-editorial text-[19px] font-semibold text-[#9b7a3d]">
                          01
                        </span>
                        <div>
                          <h3 className="m-0 text-[13px] font-semibold text-[#302536]">
                            Edition identity &amp; story
                          </h3>
                          <p className="mb-0 mt-0.5 text-[10px] text-[#82766d]">
                            Public name, URL, and information for this edition.
                          </p>
                        </div>
                      </div>
                      <div className="space-y-4">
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
                        <FormField label="Public URL slug" htmlFor="cfg-slug" required>
                          <TextInput id="cfg-slug" {...configForm.register('publicSlug')} />
                        </FormField>
                        <FormField label="Tagline" htmlFor="cfg-tagline">
                          <TextInput id="cfg-tagline" {...configForm.register('tagline')} />
                        </FormField>
                        <FormField label="Description" htmlFor="cfg-description">
                          <TextAreaField
                            id="cfg-description"
                            {...configForm.register('description')}
                          />
                        </FormField>
                        <FormField
                          label="Public-facing information"
                          htmlFor="cfg-public-information"
                        >
                          <TextAreaField
                            id="cfg-public-information"
                            {...configForm.register('publicInformation')}
                          />
                        </FormField>
                        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                          <FormField label="Contact email" htmlFor="cfg-support-email">
                            <TextInput
                              id="cfg-support-email"
                              type="email"
                              {...configForm.register('supportEmail')}
                            />
                          </FormField>
                          <FormField label="Contact phone" htmlFor="cfg-support-phone">
                            <TextInput
                              id="cfg-support-phone"
                              {...configForm.register('supportPhone')}
                            />
                          </FormField>
                        </div>
                      </div>
                    </section>

                    <section className="rounded-[20px] border border-[#e6dcc9] bg-[#faf6ed] p-4 sm:p-5">
                      <div className="mb-4 flex items-center gap-3 border-b border-[#e9deca] pb-3">
                        <span className="font-editorial text-[19px] font-semibold text-[#9b7a3d]">
                          02
                        </span>
                        <div>
                          <h3 className="m-0 text-[13px] font-semibold text-[#302536]">
                            Edition imagery
                          </h3>
                          <p className="mb-0 mt-0.5 text-[10px] text-[#82766d]">
                            Drop images here or choose a file. Replacements are security-checked
                            before they are saved.
                          </p>
                        </div>
                      </div>
                      <div className="grid grid-cols-1 gap-4 lg:grid-cols-3">
                        {EDITION_MEDIA_OPTIONS.map(({ slot, assetField, label, hint }) => (
                          <EditionMediaField
                            key={slot}
                            eventId={edition.id}
                            mediaSlot={slot}
                            label={label}
                            hint={hint}
                            assetId={
                              removedMediaSlots[slot]
                                ? null
                                : (mediaAssetIds[slot] ?? edition[assetField])
                            }
                            file={mediaFiles[slot]}
                            status={mediaStatuses[slot]}
                            error={mediaErrors[slot]}
                            disabled={updateMutation.isPending}
                            onFileChange={(file) => {
                              setMediaFiles((previous) => ({ ...previous, [slot]: file }));
                              setMediaAssetIds((previous) => {
                                const next = { ...previous };
                                delete next[slot];
                                return next;
                              });
                              setRemovedMediaSlots((previous) => ({ ...previous, [slot]: false }));
                              setMediaErrors((previous) => ({ ...previous, [slot]: undefined }));
                              setMediaStatuses((previous) => ({ ...previous, [slot]: undefined }));
                            }}
                            onRemove={() => {
                              const hasExistingAsset = Boolean(
                                mediaAssetIds[slot] ?? edition[assetField],
                              );
                              if (mediaFiles[slot]) {
                                setMediaFiles((previous) => ({ ...previous, [slot]: null }));
                                setRemovedMediaSlots((previous) => ({
                                  ...previous,
                                  [slot]: hasExistingAsset,
                                }));
                              } else {
                                setRemovedMediaSlots((previous) => ({ ...previous, [slot]: true }));
                              }
                              setMediaAssetIds((previous) => {
                                const next = { ...previous };
                                delete next[slot];
                                return next;
                              });
                              setMediaErrors((previous) => ({ ...previous, [slot]: undefined }));
                              setMediaStatuses((previous) => ({ ...previous, [slot]: undefined }));
                            }}
                            onError={(message) =>
                              setMediaErrors((previous) => ({
                                ...previous,
                                [slot]: message ?? undefined,
                              }))
                            }
                          />
                        ))}
                      </div>
                    </section>

                    <section className="rounded-[20px] border border-[#e6dcc9] bg-[#fffdf8] p-4 sm:p-5">
                      <div className="mb-4 flex items-center gap-3 border-b border-[#eee5d5] pb-3">
                        <span className="font-editorial text-[19px] font-semibold text-[#9b7a3d]">
                          03
                        </span>
                        <div>
                          <h3 className="m-0 text-[13px] font-semibold text-[#302536]">
                            Registration window
                          </h3>
                          <p className="mb-0 mt-0.5 text-[10px] text-[#82766d]">
                            Set application dates in Indian Standard Time.
                          </p>
                        </div>
                      </div>
                      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                        <FormField
                          label="Registration opens (IST)"
                          htmlFor="cfg-opens"
                          error={configForm.formState.errors.registrationOpensAt?.message}
                        >
                          <DateField
                            id="cfg-opens"
                            {...configForm.register('registrationOpensAt')}
                          />
                        </FormField>
                        <FormField
                          label="Registration closes (IST)"
                          htmlFor="cfg-closes"
                          error={configForm.formState.errors.registrationClosesAt?.message}
                        >
                          <DateField
                            id="cfg-closes"
                            {...configForm.register('registrationClosesAt')}
                          />
                        </FormField>
                      </div>
                    </section>
                  </fieldset>
                  <FormActions>
                    <PrimaryButton type="submit" disabled={updateMutation.isPending}>
                      {updateMutation.isPending ? 'Saving…' : 'Save Configuration'}
                    </PrimaryButton>
                  </FormActions>
                </form>
              </GlassPanel>
            )}

            {activeTab === 'eligibility' && (
              <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1fr_1.2fr] lg:items-start">
                <GlassPanel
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
                    <dl className="m-0 grid grid-cols-1 gap-2.5 text-xs sm:grid-cols-2">
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">Version</dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          v{rulesQuery.data.versionNumber} ({rulesQuery.data.rulesTextVersion})
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">Age window</dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          {rulesQuery.data.ageMinYears} – {rulesQuery.data.ageMaxYears} years
                          (cutoff {rulesQuery.data.ageCutoffDate.slice(0, 10)})
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">Minimum height</dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          {rulesQuery.data.minHeightCm} cm
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">Marital rule</dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          {rulesQuery.data.maritalStatusRule}
                        </dd>
                      </div>
                      <div className="rounded-[13px] border border-[#f0eaf5] bg-[#faf7fc]/90 p-3 sm:col-span-2">
                        <dt className="text-[9.5px] font-bold text-[#a197aa]">Karnataka rule</dt>
                        <dd className="m-0 mt-1 text-[11.5px] font-bold text-[#241d30]">
                          {rulesQuery.data.karnatakaRule}
                        </dd>
                      </div>
                    </dl>
                  )}

                  {draftEligibilityId && (
                    <div className="mt-4 rounded-[14px] border border-[#C9E2D4] bg-[#E9F3ED] p-4 text-xs">
                      <p className="m-0 font-bold text-[#2C5B44]">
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
                        <CheckCircle2 className="h-4 w-4" aria-hidden="true" />
                        Publish Version
                      </PrimaryButton>
                    </div>
                  )}

                  <div className="mt-5 border-t border-[var(--lav-line)] pt-4">
                    <h4 className="m-0 text-xs font-bold text-[#241d30]">
                      Version history ({eligibilityHistoryQuery.data?.items.length ?? 0})
                    </h4>
                    <p className="mt-0.5 text-[11px] text-[#91889d]">
                      Submitted applications remain bound to the snapshot version recorded at
                      submission.
                    </p>
                    {eligibilityHistoryQuery.isLoading ? (
                      <LoadingSkeleton className="mt-2 h-20" />
                    ) : (eligibilityHistoryQuery.data?.items.length ?? 0) === 0 ? (
                      <p className="mt-2 text-xs text-[#91889d]">No versions recorded yet.</p>
                    ) : (
                      <div className="mt-2.5 space-y-2">
                        {eligibilityHistoryQuery.data!.items.map((ver) => (
                          <div
                            key={ver.id}
                            className="flex flex-wrap items-center justify-between gap-2 rounded-[12px] border border-[#f0eaf5] bg-[#faf7fc]/90 px-3 py-2.5 text-xs"
                          >
                            <div>
                              <strong className="font-bold text-[#241d30]">
                                v{ver.versionNumber} · {ver.rulesTextVersion}
                              </strong>
                              <p className="m-0 mt-0.5 text-[10px] text-[#91889d]">
                                Age {ver.ageMinYears}–{ver.ageMaxYears} · Min height{' '}
                                {ver.minHeightCm} cm ·{' '}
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
                                  <button
                                    type="button"
                                    className="inline-flex h-7 items-center rounded-[9px] border border-[#e3d6f2] bg-white px-2.5 text-[10.5px] font-bold text-[#6f49b7] hover:bg-[#f4effb]"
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
                                  </button>
                                </>
                              )}
                            </div>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                </GlassPanel>

                <GlassPanel
                  className="overflow-visible"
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
                      <div className="space-y-1.5">
                        <label
                          htmlFor="el-marital"
                          className="block text-xs font-semibold tracking-wide text-[#49394F]"
                        >
                          Marital status rule <span className="text-[#B3261E]">*</span>
                        </label>
                        <StudioDropdown
                          id="el-marital"
                          ariaLabel="Marital status rule"
                          value={watchedMaritalRule}
                          onChange={(val) =>
                            eligForm.setValue('maritalStatusRule', val, {
                              shouldDirty: true,
                              shouldValidate: true,
                            })
                          }
                          options={MARITAL_RULE_OPTIONS}
                        />
                        {eligForm.formState.errors.maritalStatusRule?.message && (
                          <p role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
                            {eligForm.formState.errors.maritalStatusRule.message}
                          </p>
                        )}
                      </div>

                      <div className="space-y-1.5">
                        <label
                          htmlFor="el-ka"
                          className="block text-xs font-semibold tracking-wide text-[#49394F]"
                        >
                          Karnataka connection rule <span className="text-[#B3261E]">*</span>
                        </label>
                        <StudioDropdown
                          id="el-ka"
                          ariaLabel="Karnataka connection rule"
                          value={watchedKarnatakaRule}
                          onChange={(val) =>
                            eligForm.setValue('karnatakaRule', val, {
                              shouldDirty: true,
                              shouldValidate: true,
                            })
                          }
                          options={KARNATAKA_RULE_OPTIONS}
                          menuAlign="right"
                        />
                        {eligForm.formState.errors.karnatakaRule?.message && (
                          <p role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
                            {eligForm.formState.errors.karnatakaRule.message}
                          </p>
                        )}
                      </div>
                    </div>

                    <div className="space-y-1.5">
                      <span className="block text-xs font-semibold tracking-wide text-[#49394F]">
                        Accepted nationality categories <span className="text-[#B3261E]">*</span>
                      </span>
                      <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
                        {NATIONALITY_OPTIONS.map((opt) => {
                          const checked = watchedNationalities.includes(opt.value);
                          return (
                            <label
                              key={opt.value}
                              className={`flex cursor-pointer items-center gap-2 rounded-[11px] border px-3 py-2 text-[11px] font-semibold transition-colors ${
                                checked
                                  ? 'border-[#d6c2ef] bg-[#f3eef9] text-[#5d3e94]'
                                  : 'border-[#ebe2f4] bg-white text-[#6f647d] hover:bg-[#faf7fc]'
                              }`}
                            >
                              <input
                                type="checkbox"
                                checked={checked}
                                onChange={() =>
                                  toggleEligArrayItem('nationalityCategories', opt.value)
                                }
                                className="accent-[#7955A5]"
                              />
                              <span>{opt.label}</span>
                            </label>
                          );
                        })}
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
                        {DECLARATION_OPTIONS.map((opt) => {
                          const checked = watchedDeclarations.includes(opt.value);
                          return (
                            <label
                              key={opt.value}
                              className={`flex cursor-pointer items-center gap-2 rounded-[11px] border px-3 py-2 text-[11px] font-semibold transition-colors ${
                                checked
                                  ? 'border-[#d6c2ef] bg-[#f3eef9] text-[#5d3e94]'
                                  : 'border-[#ebe2f4] bg-white text-[#6f647d] hover:bg-[#faf7fc]'
                              }`}
                            >
                              <input
                                type="checkbox"
                                checked={checked}
                                onChange={() =>
                                  toggleEligArrayItem('requiredDeclarations', opt.value)
                                }
                                className="accent-[#7955A5]"
                              />
                              <span>{opt.label}</span>
                            </label>
                          );
                        })}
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
                        {DOCUMENT_TYPE_OPTIONS.map((opt) => {
                          const checked = watchedDocTypes.includes(opt.value);
                          return (
                            <label
                              key={opt.value}
                              className={`flex cursor-pointer items-center gap-2 rounded-[11px] border px-3 py-2 text-[11px] font-semibold transition-colors ${
                                checked
                                  ? 'border-[#d6c2ef] bg-[#f3eef9] text-[#5d3e94]'
                                  : 'border-[#ebe2f4] bg-white text-[#6f647d] hover:bg-[#faf7fc]'
                              }`}
                            >
                              <input
                                type="checkbox"
                                checked={checked}
                                onChange={() =>
                                  toggleEligArrayItem('requiredDocumentTypes', opt.value)
                                }
                                className="accent-[#7955A5]"
                              />
                              <span>{opt.label}</span>
                            </label>
                          );
                        })}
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
                </GlassPanel>
              </div>
            )}

            {activeTab === 'fees' && (
              <FeeConfigurationCard eventId={eventId} editionLabel={edition.editionLabel} />
            )}

            {activeTab === 'operations' && (
              <GlassPanel
                title="Edition modules"
                subtitle="Jump into the operational workspaces scoped to this edition."
              >
                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                  {[
                    {
                      label: 'Contestants & Applications',
                      href: '/contestants',
                      desc: 'Applicant roster, search, and assignments',
                      icon: Users,
                    },
                    {
                      label: 'Events & Schedule',
                      href: '/events',
                      desc: 'Auditions, bootcamp, and finale calendar',
                      icon: CalendarDays,
                    },
                    {
                      label: 'Titleholders',
                      href: '/titleholders',
                      desc: 'Past titleholders, portraits, and Reigning Court',
                      icon: Trophy,
                    },
                    {
                      label: 'Sponsors & Partners',
                      href: '/sponsors',
                      desc: 'Tiers, sponsors, and partnership leads',
                      icon: Handshake,
                    },
                    {
                      label: 'Notifications',
                      href: '/notifications',
                      desc: 'Segment campaigns and dual approval',
                      icon: Bell,
                    },
                    {
                      label: 'Reports & Exports',
                      href: '/reports',
                      desc: 'Sanitized CSV export jobs',
                      icon: FileSpreadsheet,
                    },
                    {
                      label: 'Audit History',
                      href: '/audit',
                      desc: 'Immutable security & operational logs',
                      icon: History,
                    },
                  ].map((mod) => {
                    const Icon = mod.icon;
                    return (
                      <Link
                        key={mod.href}
                        href={mod.href}
                        className="group flex flex-col justify-between rounded-[16px] border border-[#eee8f4] bg-white/90 p-4 no-underline transition-all hover:border-[#d6c2ef] hover:bg-white hover:shadow-[0_10px_24px_rgba(92,72,130,0.08)]"
                      >
                        <div>
                          <span className="flex h-8 w-8 items-center justify-center rounded-[11px] bg-[#f1eaff] text-[#7c56c7]">
                            <Icon className="h-4 w-4" aria-hidden="true" />
                          </span>
                          <b className="mt-3 block text-[12px] font-bold text-[#241d30]">
                            {mod.label}
                          </b>
                          <p className="mt-1 mb-0 text-[10.5px] leading-relaxed text-[#91889d]">
                            {mod.desc}
                          </p>
                        </div>
                        <span className="mt-3 inline-flex items-center gap-1 text-[10.5px] font-bold text-[#7c56c7] group-hover:underline">
                          <span>Open module</span>
                          <ArrowRight className="h-3 w-3" aria-hidden="true" />
                        </span>
                      </Link>
                    );
                  })}
                </div>
              </GlassPanel>
            )}
          </>
        )}
      </div>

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

export function EditionDetailWorkspace({ eventId }: { eventId: string }) {
  return (
    <Suspense fallback={<LoadingSkeleton className="h-96" />}>
      <EditionDetailWorkspaceInner eventId={eventId} />
    </Suspense>
  );
}
