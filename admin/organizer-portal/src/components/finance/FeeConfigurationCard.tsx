'use client';

import React, { useEffect, useMemo, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { CheckCircle2, CreditCard, Lock, Pencil, Sparkles } from 'lucide-react';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { editionsService } from '../../services/editions.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { FeeVersionItem } from '../../services/api/types';
import { formatInrFromPaise, formatIstDateTime } from '../../lib/format';
import { calculateFeeBreakdown, formatPaiseToRupeeInput, type GstFeeMode } from '../../lib/money';
import { AlertBanner, LoadingSkeleton } from '../feedback/States';
import { StatusBadge } from '../feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextInput,
} from '../forms/FormFields';
import { GlassPanel, StudioDropdown } from '../studio/StudioPrimitives';

const GST_MODE_OPTIONS = [
  { value: 'GST_18_EXCLUSIVE', label: '18% GST added on top (+18%)' },
  { value: 'GST_18_INCLUSIVE', label: 'Total includes 18% GST' },
  { value: 'EXEMPT', label: 'No GST / Exempt (0%)' },
  { value: 'CUSTOM', label: 'Custom base + custom tax' },
];

const FEE_PRESETS: Array<{ label: string; mode: 'FREE' | 'PAID'; amountRupees: string }> = [
  { label: 'Free (₹0)', mode: 'FREE', amountRupees: '0' },
  { label: '₹499', mode: 'PAID', amountRupees: '499' },
  { label: '₹999', mode: 'PAID', amountRupees: '999' },
  { label: '₹1,499', mode: 'PAID', amountRupees: '1499' },
  { label: '₹2,500', mode: 'PAID', amountRupees: '2500' },
];

const feeSchema = z.object({
  paymentMode: z.enum(['PAID', 'FREE']),
  gstMode: z.enum(['GST_18_EXCLUSIVE', 'GST_18_INCLUSIVE', 'EXEMPT', 'CUSTOM']),
  amountRupees: z
    .string()
    .trim()
    .regex(/^\d+(?:\.\d{1,2})?$/, 'Enter a valid non-negative INR amount (e.g. 1499 or 999.50).'),
  customTaxRupees: z.string().optional(),
  legalIssuerName: z.string().trim().min(2, 'Enter the legal issuer / entity name.'),
  gstNumber: z.string().trim().optional(),
});

type FeeFormValues = z.infer<typeof feeSchema>;

function mapVersionToFormValues(version: FeeVersionItem): FeeFormValues {
  const isFree = version.totalAmountPaise === 0;
  const gstMode: GstFeeMode =
    version.taxTreatment === 'GST_18_INCLUSIVE' ||
    version.taxTreatment === 'GST_18_EXCLUSIVE' ||
    version.taxTreatment === 'EXEMPT' ||
    version.taxTreatment === 'CUSTOM'
      ? version.taxTreatment
      : version.taxAmountPaise === 0
        ? 'EXEMPT'
        : 'CUSTOM';

  const primaryRupees =
    gstMode === 'GST_18_INCLUSIVE'
      ? formatPaiseToRupeeInput(version.totalAmountPaise)
      : formatPaiseToRupeeInput(version.baseAmountPaise);

  return {
    paymentMode: isFree ? 'FREE' : 'PAID',
    gstMode,
    amountRupees: primaryRupees,
    customTaxRupees: formatPaiseToRupeeInput(version.taxAmountPaise),
    legalIssuerName: version.legalIssuerName,
    gstNumber: version.gstNumber ?? '',
  };
}

function buildPayload(values: FeeFormValues) {
  if (values.paymentMode === 'FREE') {
    return {
      baseAmountPaise: 0,
      taxAmountPaise: 0,
      taxTreatment: 'NO_GST',
      legalIssuerName: values.legalIssuerName.trim(),
      ...(values.gstNumber?.trim() ? { gstNumber: values.gstNumber.trim() } : {}),
    };
  }

  const breakdown = calculateFeeBreakdown({
    mode: values.gstMode,
    amountRupees: values.amountRupees,
    customTaxRupees: values.customTaxRupees,
  });

  return {
    baseAmountPaise: breakdown.baseAmountPaise,
    taxAmountPaise: breakdown.taxAmountPaise,
    taxTreatment: values.gstMode === 'EXEMPT' ? 'NO_GST' : values.gstMode,
    legalIssuerName: values.legalIssuerName.trim(),
    ...(values.gstNumber?.trim() ? { gstNumber: values.gstNumber.trim() } : {}),
  };
}

export function FeeConfigurationCard({
  eventId,
  editionLabel,
}: {
  eventId: string;
  editionLabel?: string;
}) {
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const [selectedVersionId, setSelectedVersionId] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  const feeHistoryQuery = useQuery({
    queryKey: ['admin', 'fee-versions', eventId],
    queryFn: () => editionsService.listFeeVersions(eventId),
    enabled: Boolean(eventId),
  });

  const feeForm = useForm<FeeFormValues>({
    resolver: zodResolver(feeSchema),
    defaultValues: {
      paymentMode: 'PAID',
      gstMode: 'GST_18_EXCLUSIVE',
      amountRupees: '2500',
      customTaxRupees: '0',
      legalIssuerName: 'Miss Karnataka Official',
      gstNumber: '',
    },
  });

  const feeItems = feeHistoryQuery.data?.items ?? [];
  const activeFee = useMemo(
    () => feeItems.find((f) => f.isActive) ?? feeItems[0] ?? null,
    [feeItems],
  );

  const selectedVersion = useMemo(
    () => feeItems.find((f) => f.id === selectedVersionId) ?? activeFee,
    [feeItems, selectedVersionId, activeFee],
  );

  useEffect(() => {
    setSelectedVersionId(null);
  }, [eventId]);

  useEffect(() => {
    if (!selectedVersion || feeForm.formState.isDirty) return;
    feeForm.reset(mapVersionToFormValues(selectedVersion));
  }, [selectedVersion, feeForm]);

  const invalidateFeeQueries = async () => {
    await Promise.all([
      queryClient.invalidateQueries({ queryKey: ['admin', 'fee-versions', eventId] }),
      queryClient.invalidateQueries({ queryKey: ['admin', 'payments', eventId] }),
      queryClient.invalidateQueries({ queryKey: ['admin', 'editions'] }),
    ]);
  };

  const runFeeMutation = async (action: () => Promise<void>) => {
    setSaving(true);
    try {
      await action();
    } catch (err) {
      notify({ title: 'Fee update failed', description: getErrorMessage(err), tone: 'error' });
    } finally {
      setSaving(false);
    }
  };

  const watchedPaymentMode = feeForm.watch('paymentMode');
  const watchedGstMode = feeForm.watch('gstMode');
  const watchedAmountRupees = feeForm.watch('amountRupees');
  const watchedCustomTaxRupees = feeForm.watch('customTaxRupees');

  const liveFeePreview = useMemo(() => {
    if (watchedPaymentMode === 'FREE') {
      return { baseAmountPaise: 0, taxAmountPaise: 0, totalAmountPaise: 0 };
    }
    try {
      return calculateFeeBreakdown({
        mode: watchedGstMode,
        amountRupees: watchedAmountRupees || '0',
        customTaxRupees: watchedCustomTaxRupees,
      });
    } catch {
      return null;
    }
  }, [watchedPaymentMode, watchedGstMode, watchedAmountRupees, watchedCustomTaxRupees]);

  const canEditSelectedVersion = Boolean(selectedVersion && selectedVersion.isEditable !== false);

  const handleSaveSelected = (values: FeeFormValues) => {
    if (!selectedVersion || !canEditSelectedVersion || saving) return;
    let payload: ReturnType<typeof buildPayload>;
    try {
      payload = buildPayload(values);
    } catch (err) {
      notify({ title: 'Invalid fee amount', description: getErrorMessage(err), tone: 'error' });
      return;
    }

    void runFeeMutation(async () => {
      const updated = await editionsService.updateFeeVersion(eventId, selectedVersion.id, payload);
      feeForm.reset(mapVersionToFormValues(updated));
      await invalidateFeeQueries();
      notify({
        title: `Fee v${updated.versionNumber} updated`,
        description:
          updated.totalAmountPaise === 0
            ? 'Free / fee-waived registration saved.'
            : `Total payable updated to ${formatInrFromPaise(updated.totalAmountPaise)}.`,
        tone: 'success',
      });
    });
  };

  const handleCreateAndActivate = (values: FeeFormValues) => {
    if (saving) return;
    let payload: ReturnType<typeof buildPayload>;
    try {
      payload = buildPayload(values);
    } catch (err) {
      notify({ title: 'Invalid fee amount', description: getErrorMessage(err), tone: 'error' });
      return;
    }

    void runFeeMutation(async () => {
      const created = await editionsService.createFeeVersion(eventId, payload);
      setSelectedVersionId(created.id);
      feeForm.reset(
        mapVersionToFormValues({
          ...created,
          currency: 'INR',
          createdAt: created.publishedAt ?? new Date().toISOString(),
          isActive: true,
          paymentOrdersCount: 0,
          isEditable: true,
        }),
      );
      await invalidateFeeQueries();
      notify({
        title: `Fee v${created.versionNumber} created & activated`,
        description:
          created.totalAmountPaise === 0
            ? 'Edition is now Free / Fee-Waived (₹0 · Direct Submission).'
            : `New payable registration fee: ${formatInrFromPaise(created.totalAmountPaise)}.`,
        tone: 'success',
      });
    });
  };

  const handleActivateVersion = (version: FeeVersionItem) => {
    if (saving) return;
    void runFeeMutation(async () => {
      await editionsService.activateFeeVersion(eventId, version.id);
      setSelectedVersionId(version.id);
      feeForm.reset(mapVersionToFormValues({ ...version, isActive: true }));
      await invalidateFeeQueries();
      notify({
        title: `Fee v${version.versionNumber} activated`,
        description:
          version.totalAmountPaise === 0
            ? 'New submissions now bypass Razorpay checkout (₹0 fee-waived).'
            : `New submissions require ${formatInrFromPaise(version.totalAmountPaise)} via Razorpay.`,
        tone: 'success',
      });
    });
  };

  const selectPreset = (preset: (typeof FEE_PRESETS)[number]) => {
    feeForm.setValue('paymentMode', preset.mode, { shouldDirty: true, shouldValidate: true });
    feeForm.setValue('amountRupees', preset.amountRupees, {
      shouldDirty: true,
      shouldValidate: true,
    });
    if (preset.mode === 'FREE') {
      feeForm.setValue('gstMode', 'EXEMPT', { shouldDirty: true, shouldValidate: true });
      feeForm.setValue('customTaxRupees', '0', { shouldDirty: true });
    }
  };

  return (
    <div className="space-y-6">
      <div className="grid gap-6 lg:grid-cols-[1.15fr_0.85fr]">
        {/* Left: Fee & Payment Option Editor */}
        <GlassPanel
          className="overflow-visible"
          title="Registration Fee & Payment Control"
          subtitle="Configure whether contestants pay online via Razorpay or submit free (₹0 fee-waived). Unused fee versions can be edited directly; active orders lock prior versions for audit integrity."
          action={
            selectedVersion ? (
              <span
                className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-[11px] font-semibold ${
                  canEditSelectedVersion
                    ? 'border-[#C9B3D6] bg-[#FAF5FD] text-[#5B3D70]'
                    : 'border-[#E6C79C] bg-[#FDF7EC] text-[#8B5D1A]'
                }`}
              >
                {canEditSelectedVersion ? (
                  <Pencil className="h-3 w-3" />
                ) : (
                  <Lock className="h-3 w-3" />
                )}
                v{selectedVersion.versionNumber} ·{' '}
                {canEditSelectedVersion
                  ? 'Editable'
                  : `Locked (${selectedVersion.paymentOrdersCount ?? 0} orders)`}
              </span>
            ) : null
          }
        >
          <form className="space-y-5" onSubmit={(e) => e.preventDefault()}>
            {/* Payment Mode Selector */}
            <div className="space-y-2">
              <div className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[var(--muted)]">
                Payment Requirement Mode
              </div>
              <div className="grid gap-3 sm:grid-cols-2">
                <button
                  type="button"
                  onClick={() => {
                    feeForm.setValue('paymentMode', 'PAID', {
                      shouldDirty: true,
                      shouldValidate: true,
                    });
                    if (feeForm.getValues('amountRupees') === '0') {
                      feeForm.setValue('amountRupees', '2500', { shouldDirty: true });
                      feeForm.setValue('gstMode', 'GST_18_EXCLUSIVE', { shouldDirty: true });
                    }
                  }}
                  className={`flex items-start gap-3 rounded-xl border p-3.5 text-left transition ${
                    watchedPaymentMode === 'PAID'
                      ? 'border-[#5B3D70] bg-[#FAF5FD] ring-1 ring-[#5B3D70]'
                      : 'border-[var(--line)] bg-white hover:bg-[#FAF7FB]'
                  }`}
                >
                  <CreditCard
                    className={`mt-0.5 h-4 w-4 shrink-0 ${
                      watchedPaymentMode === 'PAID' ? 'text-[#5B3D70]' : 'text-[var(--muted)]'
                    }`}
                  />
                  <div>
                    <div className="text-xs font-semibold text-[var(--ink)]">Paid Registration</div>
                    <div className="mt-0.5 text-[11px] text-[var(--muted)]">
                      Razorpay online checkout before review
                    </div>
                  </div>
                </button>

                <button
                  type="button"
                  onClick={() => selectPreset(FEE_PRESETS[0])}
                  className={`flex items-start gap-3 rounded-xl border p-3.5 text-left transition ${
                    watchedPaymentMode === 'FREE'
                      ? 'border-[#2D6A4F] bg-[#F2FBF6] ring-1 ring-[#2D6A4F]'
                      : 'border-[var(--line)] bg-white hover:bg-[#F7FBF9]'
                  }`}
                >
                  <Sparkles
                    className={`mt-0.5 h-4 w-4 shrink-0 ${
                      watchedPaymentMode === 'FREE' ? 'text-[#2D6A4F]' : 'text-[var(--muted)]'
                    }`}
                  />
                  <div>
                    <div className="text-xs font-semibold text-[var(--ink)]">
                      Free / Fee-Waived (₹0)
                    </div>
                    <div className="mt-0.5 text-[11px] text-[var(--muted)]">
                      Bypass Razorpay &amp; submit directly
                    </div>
                  </div>
                </button>
              </div>
            </div>

            {/* Quick Presets */}
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[var(--muted)]">
                Quick presets:
              </span>
              {FEE_PRESETS.map((preset) => (
                <button
                  key={preset.label}
                  type="button"
                  onClick={() => selectPreset(preset)}
                  className="rounded-full border border-[#E2D6EA] bg-[#FAF7FB] px-3 py-1 text-[11px] font-semibold text-[#5B3D70] transition hover:border-[#8D69AE] hover:bg-[#F3EBF8]"
                >
                  {preset.label}
                </button>
              ))}
            </div>

            {watchedPaymentMode === 'FREE' ? (
              <AlertBanner tone="success" title="Direct Free Submission Enabled (₹0)">
                Contestants will not see Razorpay checkout. Submitting a completed application
                immediately assigns a contestant code and enters review.
              </AlertBanner>
            ) : (
              <>
                <div className="grid gap-4 sm:grid-cols-2">
                  <div className="space-y-1.5">
                    <label
                      htmlFor="fee-gst-mode"
                      className="block text-xs font-semibold tracking-wide text-[#49394F]"
                    >
                      GST calculation mode
                    </label>
                    <StudioDropdown
                      id="fee-gst-mode"
                      ariaLabel="GST calculation mode"
                      value={watchedGstMode}
                      onChange={(val) =>
                        feeForm.setValue('gstMode', val as GstFeeMode, {
                          shouldDirty: true,
                          shouldValidate: true,
                        })
                      }
                      options={GST_MODE_OPTIONS}
                    />
                    {feeForm.formState.errors.gstMode?.message && (
                      <p role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
                        {feeForm.formState.errors.gstMode.message}
                      </p>
                    )}
                  </div>

                  <FormField
                    label={
                      watchedGstMode === 'GST_18_INCLUSIVE'
                        ? 'Total payable amount (INR ₹)'
                        : 'Base registration fee (INR ₹)'
                    }
                    htmlFor="fee-amount-inr"
                    required
                    error={feeForm.formState.errors.amountRupees?.message}
                  >
                    <TextInput
                      id="fee-amount-inr"
                      type="text"
                      inputMode="decimal"
                      placeholder="2500"
                      {...feeForm.register('amountRupees')}
                    />
                  </FormField>
                </div>

                {watchedGstMode === 'CUSTOM' && (
                  <FormField
                    label="Custom GST / tax amount (INR ₹)"
                    htmlFor="fee-custom-tax"
                    error={feeForm.formState.errors.customTaxRupees?.message}
                  >
                    <TextInput
                      id="fee-custom-tax"
                      type="text"
                      inputMode="decimal"
                      placeholder="0"
                      {...feeForm.register('customTaxRupees')}
                    />
                  </FormField>
                )}
              </>
            )}

            <div className="grid gap-4 sm:grid-cols-2">
              <FormField
                label="Legal issuer name"
                htmlFor="fee-issuer"
                required
                error={feeForm.formState.errors.legalIssuerName?.message}
              >
                <TextInput id="fee-issuer" {...feeForm.register('legalIssuerName')} />
              </FormField>
              <FormField
                label="GSTIN (optional)"
                htmlFor="fee-gstin"
                error={feeForm.formState.errors.gstNumber?.message}
              >
                <TextInput
                  id="fee-gstin"
                  placeholder="29AAACM1234F1Z5"
                  {...feeForm.register('gstNumber')}
                />
              </FormField>
            </div>

            {liveFeePreview && (
              <div className="rounded-xl border border-[#DFD2E8] bg-[#FAF6FC] p-4 text-xs">
                <div className="mb-2 flex items-center justify-between gap-2 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#5B3D70]">
                  <span>Live Contestant Checkout Preview</span>
                  <span>
                    {liveFeePreview.totalAmountPaise === 0
                      ? 'Direct Submit · No Payment'
                      : 'Razorpay Online Checkout'}
                  </span>
                </div>
                <div className="grid grid-cols-3 gap-3 text-xs">
                  <div>
                    <div className="text-[var(--muted)]">Base fee</div>
                    <div className="mt-0.5 font-semibold text-[var(--ink)]">
                      {formatInrFromPaise(liveFeePreview.baseAmountPaise)}
                    </div>
                  </div>
                  <div>
                    <div className="text-[var(--muted)]">GST / Tax</div>
                    <div className="mt-0.5 font-semibold text-[var(--ink)]">
                      {formatInrFromPaise(liveFeePreview.taxAmountPaise)}
                    </div>
                  </div>
                  <div>
                    <div className="text-[var(--muted)]">Total payable</div>
                    <div className="mt-0.5 font-bold text-[#3D2550]">
                      {liveFeePreview.totalAmountPaise === 0
                        ? '₹0 (Waived)'
                        : formatInrFromPaise(liveFeePreview.totalAmountPaise)}
                    </div>
                  </div>
                </div>
                <div className="mt-2 font-mono text-[10px] text-[var(--muted)]">
                  Persisted paise: {liveFeePreview.baseAmountPaise} base +{' '}
                  {liveFeePreview.taxAmountPaise} tax = {liveFeePreview.totalAmountPaise} paise
                </div>
              </div>
            )}

            {selectedVersion && !canEditSelectedVersion && (
              <AlertBanner tone="warning" title={`Fee v${selectedVersion.versionNumber} is locked`}>
                {selectedVersion.paymentOrdersCount} Razorpay payment order(s) reference v
                {selectedVersion.versionNumber}. Existing orders stay immutable — click{' '}
                <strong>Create &amp; Activate New Version</strong> to apply updated pricing going
                forward.
              </AlertBanner>
            )}

            <PermissionGate
              capability="EVENT_CONFIGURE"
              fallback={
                <p className="m-0 text-xs text-[var(--muted)]">
                  You have read-only access to fee schedules (<code>EVENT_CONFIGURE</code> required
                  to edit).
                </p>
              }
            >
              <FormActions>
                {canEditSelectedVersion && selectedVersion && (
                  <PrimaryButton
                    type="button"
                    onClick={() => void feeForm.handleSubmit(handleSaveSelected)()}
                  >
                    <CheckCircle2 className="h-4 w-4" />
                    Save Changes to v{selectedVersion.versionNumber}
                  </PrimaryButton>
                )}
                {canEditSelectedVersion ? (
                  <SecondaryButton
                    type="button"
                    onClick={() => void feeForm.handleSubmit(handleCreateAndActivate)()}
                  >
                    Create &amp; Activate New Version
                  </SecondaryButton>
                ) : (
                  <PrimaryButton
                    type="button"
                    onClick={() => void feeForm.handleSubmit(handleCreateAndActivate)()}
                  >
                    <CheckCircle2 className="h-4 w-4" />
                    Create &amp; Activate New Version
                  </PrimaryButton>
                )}
              </FormActions>
            </PermissionGate>
          </form>
        </GlassPanel>

        {/* Right: Fee Version History & Quick Switcher */}
        <GlassPanel
          title="Fee Version History"
          subtitle="Select any unused version to edit it, or activate a prior schedule in one click."
        >
          {feeHistoryQuery.isLoading ? (
            <LoadingSkeleton className="h-36" />
          ) : feeItems.length === 0 ? (
            <p className="m-0 text-xs text-[var(--muted)]">
              No fee version published yet. Create your first schedule on the left.
            </p>
          ) : (
            <div className="space-y-2.5">
              {feeItems.map((f) => {
                const isSelectedForEdit = selectedVersion?.id === f.id;
                const editable = f.isEditable !== false;
                return (
                  <div
                    key={f.id}
                    className={`rounded-xl border p-3.5 text-xs transition ${
                      isSelectedForEdit
                        ? 'border-[#8D69AE] bg-[#FAF6FC]'
                        : f.isActive
                          ? 'border-[#C6DFD2] bg-[#F7FCF9]'
                          : 'border-[var(--line)] bg-white'
                    }`}
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div className="flex flex-wrap items-center gap-2">
                        <strong className="text-[var(--ink)]">v{f.versionNumber}</strong>
                        <span className="font-semibold text-[#3D2550]">
                          {f.totalAmountPaise === 0
                            ? 'Free · ₹0'
                            : formatInrFromPaise(f.totalAmountPaise)}
                        </span>
                        {f.isActive && <StatusBadge status="ACTIVE" />}
                      </div>

                      <span className="inline-flex items-center gap-1 rounded-full border border-[var(--line)] bg-white px-2 py-0.5 text-[10px] font-medium text-[var(--muted)]">
                        {editable ? (
                          '0 orders · Editable'
                        ) : (
                          <>
                            <Lock className="h-2.5 w-2.5" />
                            {f.paymentOrdersCount} orders · Locked
                          </>
                        )}
                      </span>
                    </div>

                    <div className="mt-1.5 text-[11px] text-[var(--muted)]">
                      Base {formatInrFromPaise(f.baseAmountPaise)} + Tax{' '}
                      {formatInrFromPaise(f.taxAmountPaise)} ({f.taxTreatment})
                    </div>
                    <div className="mt-1 text-[11px] text-[var(--muted)]">
                      Issuer: {f.legalIssuerName}
                      {f.gstNumber ? ` · GSTIN ${f.gstNumber}` : ''}
                    </div>
                    <div className="mt-1 text-[11px] text-[var(--muted)]">
                      Published {formatIstDateTime(f.publishedAt || f.createdAt)}
                    </div>

                    <PermissionGate capability="EVENT_CONFIGURE">
                      <div className="mt-3 flex flex-wrap gap-2">
                        {editable && (
                          <SecondaryButton
                            type="button"
                            className="px-2.5 py-1 text-[11px]"
                            onClick={() => {
                              setSelectedVersionId(f.id);
                              feeForm.reset(mapVersionToFormValues(f));
                            }}
                          >
                            <Pencil className="h-3 w-3" />
                            {isSelectedForEdit ? 'Editing' : 'Edit'}
                          </SecondaryButton>
                        )}
                        {!f.isActive && (
                          <SecondaryButton
                            type="button"
                            className="px-2.5 py-1 text-[11px]"
                            onClick={() => handleActivateVersion(f)}
                          >
                            <CheckCircle2 className="h-3 w-3" />
                            Activate v{f.versionNumber}
                          </SecondaryButton>
                        )}
                      </div>
                    </PermissionGate>
                  </div>
                );
              })}
            </div>
          )}
        </GlassPanel>
      </div>
    </div>
  );
}
