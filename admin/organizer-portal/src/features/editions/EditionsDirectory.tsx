'use client';

import React, { useRef, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Copy, Crown, ExternalLink, Plus, Sparkles } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { editionsService } from '../../services/editions.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { PageantEdition } from '../../services/api/types';
import {
  deriveEditionLabelFromTitle,
  formatIstDateTime,
  parseIstDateTimeInput,
  slugifyLabel,
} from '../../lib/format';
import { EditionBranding } from '../../components/branding/BrandMarks';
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
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

const createEditionSchema = z.object({
  title: z.string().trim().min(3, 'Title must be at least 3 characters.'),
  editionLabel: z.string().trim().min(2, 'Edition label is required.'),
  publicSlug: z
    .string()
    .trim()
    .min(3, 'Slug must be at least 3 characters.')
    .regex(/^[a-z0-9-]+$/, 'Use lowercase letters, numbers, and hyphens only.'),
  registrationOpensAt: z.string().optional(),
  registrationClosesAt: z.string().optional(),
  initializeStarterSetup: z.boolean().optional(),
});

type CreateEditionForm = z.infer<typeof createEditionSchema>;

export function EditionsDirectory() {
  const { editions, isLoading, error, refetchEditions, selectEdition } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();
  const [modalOpen, setModalOpen] = useState(false);
  const labelManuallyEditedRef = useRef(false);
  const slugManuallyEditedRef = useRef(false);

  const form = useForm<CreateEditionForm>({
    resolver: zodResolver(createEditionSchema),
    defaultValues: {
      title: '',
      editionLabel: '',
      publicSlug: '',
      registrationOpensAt: '',
      registrationClosesAt: '',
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
    labelManuallyEditedRef.current = Boolean(source);
    slugManuallyEditedRef.current = Boolean(source);
    if (source) {
      form.reset({
        title: `${source.title} (Next)`,
        editionLabel: `${source.editionLabel} Copy`,
        publicSlug: `${source.publicSlug}-copy`,
        registrationOpensAt: '',
        registrationClosesAt: '',
        initializeStarterSetup: true,
      });
    } else {
      form.reset({
        title: '',
        editionLabel: '',
        publicSlug: '',
        registrationOpensAt: '',
        registrationClosesAt: '',
        initializeStarterSetup: true,
      });
    }
    setModalOpen(true);
  };

  return (
    <OrganizerAppShell section="Pageant Editions">
      <PageHeader
        eyebrow="ANNUAL EDITION LIFECYCLE"
        title="Pageant Editions"
        description="Create, configure, publish, and archive annual Miss Karnataka editions with immutable eligibility and fee snapshots."
        actions={
          <PermissionGate capability="EVENT_CREATE">
            <PrimaryButton type="button" onClick={() => openCreateFromTemplate()}>
              <Plus className="h-4 w-4" />
              Create Edition
            </PrimaryButton>
          </PermissionGate>
        }
      />

      {error ? (
        <ErrorState error={error} onRetry={refetchEditions} />
      ) : isLoading ? (
        <ResponsiveGrid cols={3}>
          <LoadingSkeleton className="h-52" />
          <LoadingSkeleton className="h-52" />
          <LoadingSkeleton className="h-52" />
        </ResponsiveGrid>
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
        <ResponsiveGrid cols={3}>
          {editions.map((edition) => (
            <PanelCard key={edition.id} className="flex flex-col justify-between">
              <div className="space-y-3">
                <div className="flex items-start justify-between gap-2">
                  <EditionBranding title={edition.title} editionLabel={edition.editionLabel} />
                  <StatusBadge status={edition.state} />
                </div>
                <div>
                  <h2 className="font-editorial m-0 text-2xl font-semibold text-[var(--ink)]">
                    {edition.title}
                  </h2>
                  <p className="mt-1 font-mono text-[11px] text-[var(--muted)]">
                    /{edition.publicSlug} · {edition.timezone}
                  </p>
                </div>

                <dl className="grid grid-cols-2 gap-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3 text-[11px]">
                  <div>
                    <dt className="text-[var(--muted)]">Opens (IST)</dt>
                    <dd className="m-0 mt-0.5 font-semibold text-[var(--ink)]">
                      {formatIstDateTime(edition.registrationOpensAt)}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Closes (IST)</dt>
                    <dd className="m-0 mt-0.5 font-semibold text-[var(--ink)]">
                      {formatIstDateTime(edition.registrationClosesAt)}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Eligibility Rule</dt>
                    <dd className="m-0 mt-0.5 font-semibold text-[var(--ink)]">
                      {edition.activeEligibilityVersionId ? 'Published' : 'Unpublished'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Fee Version</dt>
                    <dd className="m-0 mt-0.5 font-semibold text-[var(--ink)]">
                      {edition.activeFeeVersionId ? 'Active' : 'Not configured'}
                    </dd>
                  </div>
                </dl>
              </div>

              <div className="mt-5 flex flex-wrap items-center justify-between gap-2 border-t border-[var(--line)] pt-4">
                <PermissionGate capability="EVENT_CREATE">
                  <SecondaryButton
                    type="button"
                    onClick={() => openCreateFromTemplate(edition)}
                    className="px-3 py-2 text-[11px]"
                  >
                    <Copy className="h-3.5 w-3.5" />
                    Duplicate template
                  </SecondaryButton>
                </PermissionGate>
                <Link href={`/editions/${edition.id}`} className="no-underline">
                  <PrimaryButton
                    type="button"
                    onClick={() => selectEdition(edition.id)}
                    className="px-3.5 py-2 text-[11px]"
                  >
                    <Crown className="h-3.5 w-3.5 text-[#D5AD6A]" />
                    Open Workspace
                    <ExternalLink className="h-3 w-3" />
                  </PrimaryButton>
                </Link>
              </div>
            </PanelCard>
          ))}
        </ResponsiveGrid>
      )}

      <ModalDialog
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title="Create Pageant Edition"
        eyebrow="EDITION SETUP"
        description="New editions start in DRAFT state until eligibility rules, fees, and schedule milestones are published."
      >
        <form
          onSubmit={form.handleSubmit((values) => createMutation.mutate(values))}
          className="space-y-4"
        >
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
              className="mt-0.5 h-3.5 w-3.5 rounded accent-[#28192F]"
            />
            <span>
              <strong className="inline-flex items-center gap-1.5 font-semibold text-[var(--ink)]">
                <Sparkles className="h-3.5 w-3.5 text-[#A2865A]" />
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
