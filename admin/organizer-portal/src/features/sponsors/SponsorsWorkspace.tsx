'use client';

import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Eye, Globe, Handshake, Plus, Share2, Sparkles } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { sponsorsService } from '../../services/sponsors.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { PartnerInquiryRecord, SponsorRecord } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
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
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

const tierSchema = z.object({
  name: z.string().trim().min(2),
  displayOrder: z.coerce.number().int().min(0)
});

const sponsorSchema = z.object({
  tierId: z.string().uuid('Select or enter a valid tier UUID'),
  brandName: z.string().trim().min(2),
  description: z.string().optional(),
  websiteUrl: z.string().optional(),
  instagramUrl: z.string().optional(),
  displayOrder: z.coerce.number().int().min(0).optional()
});

const LEAD_STATES: PartnerInquiryRecord['state'][] = [
  'NEW',
  'CONTACTED',
  'QUALIFIED',
  'PROPOSAL_SENT',
  'WON',
  'LOST',
  'CLOSED'
];

export function SponsorsWorkspace() {
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [tab, setTab] = useState<'sponsors' | 'inquiries' | 'preview'>('sponsors');
  const [tierModalOpen, setTierModalOpen] = useState(false);
  const [sponsorModalOpen, setSponsorModalOpen] = useState(false);
  const [sessionTiers, setSessionTiers] = useState<Array<{ id: string; name: string; displayOrder: number }>>([]);
  const [sessionSponsors, setSessionSponsors] = useState<SponsorRecord[]>([]);
  const [editingLead, setEditingLead] = useState<PartnerInquiryRecord | null>(null);
  const [leadState, setLeadState] = useState<PartnerInquiryRecord['state']>('CONTACTED');
  const [leadNotes, setLeadNotes] = useState('');

  const sponsorsQuery = useQuery({
    queryKey: ['public', 'sponsors', selectedEditionId],
    queryFn: () => sponsorsService.listPublishedSponsors(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  const inquiriesQuery = useQuery({
    queryKey: ['admin', 'partner-inquiries', selectedEditionId],
    queryFn: () => sponsorsService.listPartnerInquiries(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  const tierForm = useForm<z.infer<typeof tierSchema>>({
    resolver: zodResolver(tierSchema),
    defaultValues: { name: 'Title Sponsor', displayOrder: 0 }
  });

  const sponsorForm = useForm<z.infer<typeof sponsorSchema>>({
    resolver: zodResolver(sponsorSchema),
    defaultValues: { tierId: '', brandName: '', description: '', websiteUrl: '', instagramUrl: '', displayOrder: 0 }
  });

  const createTierMutation = useMutation({
    mutationFn: (v: z.infer<typeof tierSchema>) =>
      sponsorsService.createSponsorTier(selectedEditionId!, v),
    onSuccess: (created) => {
      setSessionTiers((prev) => [...prev, created]);
      sponsorForm.setValue('tierId', created.id);
      setTierModalOpen(false);
      tierForm.reset();
      notify({ title: `Tier "${created.name}" created`, tone: 'success' });
    },
    onError: (err) => notify({ title: 'Failed to create tier', description: getErrorMessage(err), tone: 'error' })
  });

  const createSponsorMutation = useMutation({
    mutationFn: (v: z.infer<typeof sponsorSchema>) =>
      sponsorsService.createSponsor(selectedEditionId!, {
        tierId: v.tierId,
        brandName: v.brandName,
        description: v.description?.trim() || undefined,
        websiteUrl: v.websiteUrl?.trim() || undefined,
        instagramUrl: v.instagramUrl?.trim() || undefined,
        displayOrder: v.displayOrder ?? 0
      }),
    onSuccess: async (created) => {
      setSessionSponsors((prev) => [created, ...prev.filter((s) => s.id !== created.id)]);
      await queryClient.invalidateQueries({ queryKey: ['public', 'sponsors', selectedEditionId] });
      setSponsorModalOpen(false);
      sponsorForm.reset();
      notify({
        title: `Sponsor "${created.brandName}" saved`,
        description: 'Toggle Publish when ready to showcase in the contestant app.',
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Failed to create sponsor', description: getErrorMessage(err), tone: 'error' })
  });

  const publishMutation = useMutation({
    mutationFn: ({ sponsorId, published }: { sponsorId: string; published: boolean }) =>
      sponsorsService.publishSponsor(selectedEditionId!, sponsorId, published),
    onSuccess: async (updated) => {
      setSessionSponsors((prev) => prev.map((s) => (s.id === updated.id ? { ...s, published: updated.published } : s)));
      await queryClient.invalidateQueries({ queryKey: ['public', 'sponsors', selectedEditionId] });
      notify({
        title: updated.published ? 'Sponsor published' : 'Sponsor unpublished',
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Publication update failed', description: getErrorMessage(err), tone: 'error' })
  });

  const updateLeadMutation = useMutation({
    mutationFn: () =>
      sponsorsService.updatePartnerInquiry(selectedEditionId!, editingLead!.id, {
        state: leadState,
        internalNotes: leadNotes
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'partner-inquiries', selectedEditionId] });
      setEditingLead(null);
      notify({ title: 'Partner inquiry updated', tone: 'success' });
    },
    onError: (err) => notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' })
  });

  const publishedSponsors = sponsorsQuery.data ?? [];
  const mergedSponsors = [
    ...publishedSponsors,
    ...sessionSponsors.filter((s) => !publishedSponsors.some((p) => p.id === s.id))
  ];

  const discoveredTiers = [
    ...sessionTiers,
    ...publishedSponsors
      .map((s) => s.tier)
      .filter((t): t is NonNullable<SponsorRecord['tier']> => Boolean(t))
  ].filter((t, idx, arr) => arr.findIndex((x) => x.id === t.id) === idx);

  return (
    <OrganizerAppShell section="Sponsors & Partners">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · BRAND PARTNERSHIPS` : 'SPONSORS'}
        title="Sponsors & Partners"
        description="Manage pageant sponsor tiers, publication state, contestant-app showcase, and incoming partner inquiries."
        actions={
          <PermissionGate capability="SPONSOR_MANAGE">
            <>
              <SecondaryButton type="button" onClick={() => setTierModalOpen(true)}>
                <Plus className="h-3.5 w-3.5" />
                Add Tier
              </SecondaryButton>
              <PrimaryButton type="button" onClick={() => setSponsorModalOpen(true)}>
                <Plus className="h-3.5 w-3.5" />
                Add Sponsor
              </PrimaryButton>
            </>
          </PermissionGate>
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to manage sponsors and leads."
        />
      ) : (
        <div className="space-y-5">
          <div role="tablist" className="flex flex-wrap gap-2 border-b border-[var(--line)] pb-3">
            {(
              [
                ['sponsors', `Sponsors (${mergedSponsors.length})`],
                ['inquiries', `Partner Inquiries (${inquiriesQuery.data?.length ?? 0})`],
                ['preview', 'Contestant App Preview']
              ] as const
            ).map(([key, label]) => (
              <button
                key={key}
                type="button"
                role="tab"
                aria-selected={tab === key}
                onClick={() => setTab(key)}
                className={`rounded-xl px-4 py-2 text-xs font-semibold transition-colors ${
                  tab === key
                    ? 'bg-[#28192F] text-[#FFF7E8]'
                    : 'border border-[var(--line)] bg-white text-[#5E4A68] hover:bg-[#FAF7FB]'
                }`}
              >
                {label}
              </button>
            ))}
          </div>

          {tab === 'sponsors' && (
            <>
              {sponsorsQuery.isLoading ? (
                <LoadingSkeleton className="h-48" />
              ) : sponsorsQuery.error ? (
                <ErrorState error={sponsorsQuery.error} onRetry={() => void sponsorsQuery.refetch()} />
              ) : mergedSponsors.length === 0 ? (
                <EmptyState
                  showPalace
                  title="No sponsors published for this edition"
                  description="Create a sponsor tier (e.g. Title Sponsor, Powered By, Associate Partners) and add brand partners."
                />
              ) : (
                <ResponsiveGrid cols={3}>
                  {mergedSponsors.map((sp) => (
                    <PanelCard key={sp.id} className="flex flex-col justify-between">
                      <div className="space-y-2.5">
                        <div className="flex items-start justify-between gap-2">
                          <span className="rounded-full bg-[#F7EFDF] px-2.5 py-0.5 text-[10px] font-bold tracking-wide text-[#8A6E3F] uppercase">
                            {sp.tier?.name || 'Partner'}
                          </span>
                          <StatusBadge status={sp.published ? 'VERIFIED' : 'DRAFT'} label={sp.published ? 'Published' : 'Draft'} />
                        </div>
                        <h3 className="font-editorial m-0 text-2xl font-semibold text-[var(--ink)]">
                          {sp.brandName}
                        </h3>
                        {sp.description && (
                          <p className="m-0 text-xs leading-relaxed text-[var(--muted)]">
                            {sp.description}
                          </p>
                        )}
                        <div className="flex flex-wrap gap-3 pt-1 text-[11px] text-[#7955A5]">
                          {sp.websiteUrl && (
                            <span className="inline-flex items-center gap-1">
                              <Globe className="h-3 w-3" />
                              {sp.websiteUrl}
                            </span>
                          )}
                          {sp.instagramUrl && (
                            <span className="inline-flex items-center gap-1">
                              <Share2 className="h-3 w-3" />
                              Instagram
                            </span>
                          )}
                        </div>
                      </div>

                      <div className="mt-4 flex items-center justify-between border-t border-[var(--line)] pt-3">
                        <span className="text-[11px] text-[var(--muted)]">
                          Display order #{sp.displayOrder}
                        </span>
                        <PermissionGate capability="SPONSOR_PUBLISH">
                          <SecondaryButton
                            type="button"
                            disabled={publishMutation.isPending}
                            onClick={() =>
                              publishMutation.mutate({
                                sponsorId: sp.id,
                                published: !sp.published
                              })
                            }
                            className="px-3 py-1.5 text-[11px]"
                          >
                            {sp.published ? 'Unpublish' : 'Publish'}
                          </SecondaryButton>
                        </PermissionGate>
                      </div>
                    </PanelCard>
                  ))}
                </ResponsiveGrid>
              )}
            </>
          )}

          {tab === 'inquiries' && (
            <PanelCard
              title="Incoming sponsor & partnership leads"
              subtitle="Submitted via /public/partner-inquiries and triaged by organizer staff."
            >
              {inquiriesQuery.isLoading ? (
                <LoadingSkeleton className="h-44" />
              ) : inquiriesQuery.error ? (
                <ErrorState error={inquiriesQuery.error} onRetry={() => void inquiriesQuery.refetch()} />
              ) : (inquiriesQuery.data?.length ?? 0) === 0 ? (
                <EmptyState
                  title="No partner inquiries yet"
                  description="Organization inquiries submitted from the website or mobile app will appear here."
                />
              ) : (
                <div className="divide-y divide-[#F0ECF1]">
                  {inquiriesQuery.data!.map((lead) => (
                    <div
                      key={lead.id}
                      className="flex flex-col justify-between gap-3 py-4 sm:flex-row sm:items-center"
                    >
                      <div className="space-y-1 text-xs">
                        <div className="flex flex-wrap items-center gap-2">
                          <strong className="text-sm text-[var(--ink)]">
                            {lead.organizationName}
                          </strong>
                          <StatusBadge status={lead.state} />
                          {lead.desiredTier && (
                            <span className="rounded-full bg-[#F1EBF7] px-2.5 py-0.5 text-[10px] font-semibold text-[#6E4A97]">
                              {lead.desiredTier}
                            </span>
                          )}
                        </div>
                        <p className="m-0 text-[var(--muted)]">
                          {lead.contactPerson} · {lead.email} · {lead.phone}
                        </p>
                        <p className="m-0 text-[#4C3E54]">{lead.message}</p>
                        {lead.internalNotes && (
                          <p className="m-0 text-[11px] text-[#8A6E3F]">
                            Notes: {lead.internalNotes}
                          </p>
                        )}
                      </div>
                      <div className="flex shrink-0 flex-col items-end gap-1.5">
                        <span className="text-[11px] text-[var(--muted)]">
                          {formatIstDateTime(lead.createdAt)}
                        </span>
                        <PermissionGate capability="PARTNER_LEAD_MANAGE">
                          <SecondaryButton
                            type="button"
                            onClick={() => {
                              setEditingLead(lead);
                              setLeadState(lead.state);
                              setLeadNotes(lead.internalNotes || '');
                            }}
                            className="px-3 py-1.5 text-[11px]"
                          >
                            Update Lead
                          </SecondaryButton>
                        </PermissionGate>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          )}

          {tab === 'preview' && (
            <PanelCard
              title="Contestant app partner showcase preview"
              subtitle="Live preview of published sponsors rendered in the Miss Karnataka contestant aesthetic."
            >
              <div className="mx-auto max-w-md rounded-[28px] border-4 border-[#34213D] bg-[#1D1124] p-6 text-[#F6EFF8] shadow-2xl">
                <div className="flex items-center justify-between border-b border-[#54445B] pb-3">
                  <div>
                    <p className="m-0 text-[9px] font-bold tracking-[0.18em] text-[#D5AD6A] uppercase">
                      {selectedEdition?.editionLabel || 'MISS KARNATAKA'}
                    </p>
                    <h3 className="font-editorial m-0 text-xl text-[#FFF7E8]">Official Partners</h3>
                  </div>
                  <Eye className="h-4 w-4 text-[#D5AD6A]" />
                </div>

                <div className="mt-4 space-y-3">
                  {publishedSponsors.length === 0 ? (
                    <p className="py-8 text-center text-xs text-[#B9AABD]">
                      Publish at least one sponsor to preview it inside the contestant app card.
                    </p>
                  ) : (
                    publishedSponsors.map((sp) => (
                      <div
                        key={sp.id}
                        className="rounded-2xl border border-[#D5AD6A]/30 bg-white/6 p-4"
                      >
                        <div className="flex items-center justify-between gap-2">
                          <span className="text-[10px] font-bold tracking-widest text-[#D5AD6A] uppercase">
                            {sp.tier?.name || 'Official Partner'}
                          </span>
                          <Sparkles className="h-3.5 w-3.5 text-[#D5AD6A]" />
                        </div>
                        <p className="font-editorial mt-1 mb-0 text-lg font-semibold text-white">
                          {sp.brandName}
                        </p>
                        {sp.description && (
                          <p className="mt-1 mb-0 text-[11px] text-[#C8BDCE]">{sp.description}</p>
                        )}
                      </div>
                    ))
                  )}
                </div>
              </div>
            </PanelCard>
          )}
        </div>
      )}

      {/* Create Tier Modal */}
      <ModalDialog open={tierModalOpen} onClose={() => setTierModalOpen(false)} title="Create Sponsor Tier" eyebrow="SPONSOR_MANAGE">
        <form onSubmit={tierForm.handleSubmit((v) => createTierMutation.mutate(v))} className="space-y-4">
          <FormField label="Tier name" htmlFor="tier-name" required>
            <TextInput id="tier-name" placeholder="Title Sponsor" {...tierForm.register('name')} />
          </FormField>
          <FormField label="Display order" htmlFor="tier-order" required>
            <TextInput id="tier-order" type="number" {...tierForm.register('displayOrder')} />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setTierModalOpen(false)}>Cancel</SecondaryButton>
            <PrimaryButton type="submit" disabled={createTierMutation.isPending}>
              {createTierMutation.isPending ? 'Saving…' : 'Create Tier'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Create Sponsor Modal */}
      <ModalDialog open={sponsorModalOpen} onClose={() => setSponsorModalOpen(false)} title="Add Sponsor Profile" eyebrow="SPONSOR_MANAGE">
        <form onSubmit={sponsorForm.handleSubmit((v) => createSponsorMutation.mutate(v))} className="space-y-4">
          {discoveredTiers.length > 0 && (
            <FormField label="Select existing tier" htmlFor="sp-tier-select">
              <SelectField
                id="sp-tier-select"
                value={sponsorForm.watch('tierId')}
                onChange={(e) => sponsorForm.setValue('tierId', e.target.value)}
              >
                <option value="">Choose a tier…</option>
                {discoveredTiers.map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.name} (order {t.displayOrder})
                  </option>
                ))}
              </SelectField>
            </FormField>
          )}
          <FormField
            label="Tier UUID"
            htmlFor="sp-tier-id"
            error={sponsorForm.formState.errors.tierId?.message}
            hint="Create a tier first if none is listed above."
            required
          >
            <TextInput id="sp-tier-id" placeholder="Tier UUID" {...sponsorForm.register('tierId')} />
          </FormField>
          <FormField
            label="Brand name"
            htmlFor="sp-brand"
            error={sponsorForm.formState.errors.brandName?.message}
            required
          >
            <TextInput id="sp-brand" placeholder="Mysore Silk House" {...sponsorForm.register('brandName')} />
          </FormField>
          <FormField label="Description" htmlFor="sp-desc">
            <TextAreaField id="sp-desc" placeholder="Official Heritage Fashion Partner" {...sponsorForm.register('description')} />
          </FormField>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Website URL" htmlFor="sp-web">
              <TextInput id="sp-web" placeholder="https://example.com" {...sponsorForm.register('websiteUrl')} />
            </FormField>
            <FormField label="Instagram URL" htmlFor="sp-ig">
              <TextInput id="sp-ig" placeholder="https://instagram.com/..." {...sponsorForm.register('instagramUrl')} />
            </FormField>
          </div>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setSponsorModalOpen(false)}>Cancel</SecondaryButton>
            <PrimaryButton type="submit" disabled={createSponsorMutation.isPending}>
              <Handshake className="h-4 w-4" />
              {createSponsorMutation.isPending ? 'Saving…' : 'Create Sponsor'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Update Partner Inquiry Modal */}
      <ModalDialog
        open={Boolean(editingLead)}
        onClose={() => setEditingLead(null)}
        title="Update Partner Inquiry"
        eyebrow={editingLead?.organizationName}
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            updateLeadMutation.mutate();
          }}
          className="space-y-4"
        >
          <FormField label="Lead status" htmlFor="lead-state">
            <SelectField
              id="lead-state"
              value={leadState}
              onChange={(e) => setLeadState(e.target.value as PartnerInquiryRecord['state'])}
            >
              {LEAD_STATES.map((st) => (
                <option key={st} value={st}>
                  {st}
                </option>
              ))}
            </SelectField>
          </FormField>
          <FormField label="Internal notes" htmlFor="lead-notes">
            <TextAreaField
              id="lead-notes"
              value={leadNotes}
              onChange={(e) => setLeadNotes(e.target.value)}
              placeholder="Follow-up call scheduled with marketing team…"
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setEditingLead(null)}>Cancel</SecondaryButton>
            <PrimaryButton type="submit" disabled={updateLeadMutation.isPending}>
              {updateLeadMutation.isPending ? 'Updating…' : 'Save Lead Update'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
