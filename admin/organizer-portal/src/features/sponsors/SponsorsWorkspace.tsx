'use client';

import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  CheckCircle2,
  Edit3,
  Eye,
  Globe,
  Handshake,
  ImagePlus,
  Plus,
  RefreshCw,
  Share2,
  Sparkles,
  UploadCloud,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { getApiBaseUrl } from '../../services/api/api-client';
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
  TextInput,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

const tierSchema = z.object({
  name: z.string().trim().min(2),
  displayOrder: z.coerce.number().int().min(0),
});

const sponsorSchema = z.object({
  tierId: z.string().trim().optional(),
  tierName: z
    .string()
    .trim()
    .optional()
    .refine((v) => !v || v.length >= 2, 'Tier name must be at least 2 characters'),
  brandName: z.string().trim().min(2),
  description: z.string().optional(),
  websiteUrl: z.string().optional(),
  instagramUrl: z.string().optional(),
  displayOrder: z.coerce.number().int().min(0).optional(),
});

const LEAD_STATES: PartnerInquiryRecord['state'][] = [
  'NEW',
  'CONTACTED',
  'QUALIFIED',
  'PROPOSAL_SENT',
  'WON',
  'LOST',
  'CLOSED',
];

function SponsorLogoPreview({
  eventId,
  publicAssetId,
  brandName,
  validationState,
}: {
  eventId: string;
  publicAssetId: string;
  brandName: string;
  validationState?: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
}) {
  const [objectUrl, setObjectUrl] = useState<string | null>(null);
  const [loadError, setLoadError] = useState(false);

  useEffect(() => {
    if (validationState && validationState !== 'PASSED') {
      setObjectUrl((prev) => {
        if (prev) URL.revokeObjectURL(prev);
        return null;
      });
      return;
    }

    let cancelled = false;
    let localUrl: string | null = null;
    setLoadError(false);

    sponsorsService
      .getUnpublishedSponsorPreview(eventId, publicAssetId)
      .then(({ blob }) => {
        if (cancelled) return;
        localUrl = URL.createObjectURL(blob);
        setObjectUrl((prev) => {
          if (prev) URL.revokeObjectURL(prev);
          return localUrl;
        });
      })
      .catch(() => {
        if (!cancelled) setLoadError(true);
      });

    return () => {
      cancelled = true;
      if (localUrl) {
        URL.revokeObjectURL(localUrl);
      }
      setObjectUrl((prev) => {
        if (prev && prev !== localUrl) {
          URL.revokeObjectURL(prev);
        }
        return null;
      });
    };
  }, [eventId, publicAssetId, validationState]);

  if (validationState === 'FAILED') {
    return (
      <div className="flex h-16 items-center justify-center rounded-xl border border-[#E6B8B8] bg-[#FDF2F2] px-3 text-center text-[11px] font-medium text-[#9A3434]">
        Logo failed security / malware validation. Upload a clean JPEG or PNG file.
      </div>
    );
  }

  if (validationState && validationState !== 'PASSED') {
    return (
      <div className="flex h-16 items-center justify-center rounded-xl border border-dashed border-[#D8CBE0] bg-[#FAF7FB] px-3 text-center text-[11px] text-[var(--muted)]">
        Logo {validationState.toLowerCase()} — worker security scan usually completes in 5–15
        seconds
      </div>
    );
  }

  if (loadError) {
    return (
      <div className="flex h-16 items-center justify-center rounded-xl border border-[var(--line)] bg-[#FAF7FB] px-3 text-[11px] text-[#9A3434]">
        Authenticated logo preview unavailable
      </div>
    );
  }

  if (!objectUrl) {
    return <div className="h-16 animate-pulse rounded-xl bg-[#F3EEF6]" />;
  }

  return (
    <div className="flex h-16 items-center justify-center overflow-hidden rounded-xl border border-[var(--line)] bg-white p-2">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={objectUrl}
        alt={`${brandName} logo preview`}
        className="max-h-full max-w-full object-contain"
      />
    </div>
  );
}

export function SponsorsWorkspace() {
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [tab, setTab] = useState<'sponsors' | 'inquiries' | 'preview'>('sponsors');
  const [tierFilter, setTierFilter] = useState('');
  const [tierModalOpen, setTierModalOpen] = useState(false);
  const [sponsorModalOpen, setSponsorModalOpen] = useState(false);
  const [editingSponsor, setEditingSponsor] = useState<SponsorRecord | null>(null);
  const [logoTargetSponsor, setLogoTargetSponsor] = useState<SponsorRecord | null>(null);
  const [selectedLogoFile, setSelectedLogoFile] = useState<File | null>(null);
  const [uploadedAssetState, setUploadedAssetState] = useState<{
    publicAssetId: string;
    validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  } | null>(null);
  const [editingLead, setEditingLead] = useState<PartnerInquiryRecord | null>(null);
  const [leadState, setLeadState] = useState<PartnerInquiryRecord['state']>('CONTACTED');
  const [leadNotes, setLeadNotes] = useState('');

  const canReadAdminSponsors = hasCapability('SPONSOR_READ');

  const tiersQuery = useQuery({
    queryKey: ['admin', 'sponsor-tiers', selectedEditionId],
    queryFn: () => sponsorsService.listSponsorTiers(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && canReadAdminSponsors,
  });

  const adminSponsorsQuery = useQuery({
    queryKey: ['admin', 'sponsors', selectedEditionId, tierFilter],
    queryFn: () =>
      sponsorsService.listSponsors(selectedEditionId!, {
        tierId: tierFilter || undefined,
        limit: 100,
      }),
    enabled: Boolean(selectedEditionId) && canReadAdminSponsors,
    refetchInterval: (query) => {
      const hasValidating = query.state.data?.items?.some(
        (s) =>
          s.logoAsset?.validationState === 'QUARANTINED' ||
          s.logoAsset?.validationState === 'VALIDATING',
      );
      return hasValidating ? 3000 : false;
    },
  });

  const publishedSponsorsQuery = useQuery({
    queryKey: ['public', 'sponsors', selectedEditionId],
    queryFn: () => sponsorsService.listPublishedSponsors(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
  });

  const inquiriesQuery = useQuery({
    queryKey: ['admin', 'partner-inquiries', selectedEditionId],
    queryFn: () => sponsorsService.listPartnerInquiries(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && hasCapability('PARTNER_LEAD_READ'),
  });

  const tierForm = useForm<z.infer<typeof tierSchema>>({
    resolver: zodResolver(tierSchema),
    defaultValues: { name: 'Title Sponsor', displayOrder: 0 },
  });

  const sponsorForm = useForm<z.infer<typeof sponsorSchema>>({
    resolver: zodResolver(sponsorSchema),
    defaultValues: {
      tierId: '',
      tierName: '',
      brandName: '',
      description: '',
      websiteUrl: '',
      instagramUrl: '',
      displayOrder: 0,
    },
  });

  const invalidateSponsors = () =>
    Promise.all([
      queryClient.invalidateQueries({ queryKey: ['admin', 'sponsor-tiers', selectedEditionId] }),
      queryClient.invalidateQueries({ queryKey: ['admin', 'sponsors', selectedEditionId] }),
      queryClient.invalidateQueries({ queryKey: ['public', 'sponsors', selectedEditionId] }),
    ]);

  const createTierMutation = useMutation({
    mutationFn: (v: z.infer<typeof tierSchema>) =>
      sponsorsService.createSponsorTier(selectedEditionId!, v),
    onSuccess: async (created) => {
      await invalidateSponsors();
      sponsorForm.setValue('tierId', created.id);
      setTierModalOpen(false);
      tierForm.reset();
      notify({ title: `Tier "${created.name}" created`, tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Failed to create tier', description: getErrorMessage(err), tone: 'error' }),
  });

  const saveSponsorMutation = useMutation({
    mutationFn: (v: z.infer<typeof sponsorSchema>) => {
      const selectedTierId = v.tierId && v.tierId !== '__new__' ? v.tierId.trim() : undefined;
      const tierPayload = selectedTierId
        ? { tierId: selectedTierId }
        : { tierName: v.tierName?.trim() || undefined };

      if (editingSponsor) {
        return sponsorsService.updateSponsor(selectedEditionId!, editingSponsor.id, {
          ...tierPayload,
          brandName: v.brandName,
          description: v.description?.trim() ?? '',
          websiteUrl: v.websiteUrl?.trim() ?? '',
          instagramUrl: v.instagramUrl?.trim() ?? '',
          displayOrder: v.displayOrder ?? 0,
        });
      }
      return sponsorsService.createSponsor(selectedEditionId!, {
        ...tierPayload,
        brandName: v.brandName,
        description: v.description?.trim() || undefined,
        websiteUrl: v.websiteUrl?.trim() || undefined,
        instagramUrl: v.instagramUrl?.trim() || undefined,
        displayOrder: v.displayOrder ?? 0,
      });
    },
    onSuccess: async (saved) => {
      await invalidateSponsors();
      setSponsorModalOpen(false);
      setEditingSponsor(null);
      sponsorForm.reset();
      notify({
        title: editingSponsor
          ? `Sponsor "${saved.brandName}" updated`
          : `Sponsor "${saved.brandName}" saved`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: editingSponsor ? 'Failed to update sponsor' : 'Failed to create sponsor',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const publishMutation = useMutation({
    mutationFn: ({ sponsorId, published }: { sponsorId: string; published: boolean }) =>
      sponsorsService.publishSponsor(selectedEditionId!, sponsorId, published),
    onSuccess: async (updated) => {
      await invalidateSponsors();
      notify({
        title: updated.published ? 'Sponsor published' : 'Sponsor unpublished',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Publication update failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const publishLogoMediaMutation = useMutation({
    mutationFn: ({ publicAssetId, published }: { publicAssetId: string; published: boolean }) =>
      sponsorsService.publishSponsorMedia(selectedEditionId!, publicAssetId, published),
    onSuccess: async (updated) => {
      await invalidateSponsors();
      notify({
        title: updated.published ? 'Sponsor logo published cleanly' : 'Sponsor logo unpublished',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Logo publication failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const uploadLogoMutation = useMutation({
    mutationFn: async ({ sponsor, file }: { sponsor: SponsorRecord; file: File }) => {
      const normalizedMime = file.type === 'image/jpg' ? 'image/jpeg' : file.type;
      if (normalizedMime !== 'image/jpeg' && normalizedMime !== 'image/png') {
        throw new Error('Only JPEG and PNG sponsor logos are allowed.');
      }
      const session = await sponsorsService.createSponsorLogoUploadSession(selectedEditionId!, {
        declaredMimeType: normalizedMime,
        expectedBytes: file.size,
        sponsorId: sponsor.id,
      });
      await sponsorsService.uploadSponsorLogoContent(selectedEditionId!, session.sessionId, file);
      const completed = await sponsorsService.completeSponsorLogoUpload(
        selectedEditionId!,
        session.sessionId,
      );
      return completed;
    },
    onSuccess: (res) => {
      setUploadedAssetState({
        publicAssetId: res.publicAssetId,
        validationState: res.validationState,
      });
      notify({
        title: 'Logo uploaded to quarantine',
        description: 'Worker malware & normalization scan queued. Attach once PASSED.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({ title: 'Logo upload failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const attachLogoMutation = useMutation({
    mutationFn: ({ sponsorId, logoAssetId }: { sponsorId: string; logoAssetId: string }) =>
      sponsorsService.updateSponsor(selectedEditionId!, sponsorId, { logoAssetId }),
    onSuccess: async () => {
      await invalidateSponsors();
      setLogoTargetSponsor(null);
      setSelectedLogoFile(null);
      setUploadedAssetState(null);
      notify({ title: 'Validated logo attached to sponsor', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Unable to attach logo', description: getErrorMessage(err), tone: 'error' }),
  });

  useEffect(() => {
    if (!logoTargetSponsor || !selectedEditionId || !uploadedAssetState) return;
    if (
      uploadedAssetState.validationState === 'PASSED' ||
      uploadedAssetState.validationState === 'FAILED'
    ) {
      return;
    }

    let cancelled = false;
    let attempts = 0;

    const pollScan = async () => {
      attempts += 1;
      try {
        await sponsorsService.getUnpublishedSponsorPreview(
          selectedEditionId,
          uploadedAssetState.publicAssetId,
        );
        if (!cancelled) {
          setUploadedAssetState((prev) => (prev ? { ...prev, validationState: 'PASSED' } : null));
          await invalidateSponsors();
        }
      } catch (err) {
        const message = getErrorMessage(err, '');
        if (!cancelled && /failed/i.test(message)) {
          setUploadedAssetState((prev) => (prev ? { ...prev, validationState: 'FAILED' } : null));
        }
      }
    };

    const timer = window.setInterval(() => {
      if (attempts >= 24) {
        window.clearInterval(timer);
        return;
      }
      void pollScan();
    }, 2500);

    return () => {
      cancelled = true;
      window.clearInterval(timer);
    };
  }, [logoTargetSponsor, selectedEditionId, uploadedAssetState]);

  const updateLeadMutation = useMutation({
    mutationFn: () =>
      sponsorsService.updatePartnerInquiry(selectedEditionId!, editingLead!.id, {
        state: leadState,
        internalNotes: leadNotes,
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({
        queryKey: ['admin', 'partner-inquiries', selectedEditionId],
      });
      setEditingLead(null);
      notify({ title: 'Partner inquiry updated', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const discoveredTiers = tiersQuery.data?.items ?? [];
  const adminSponsors = adminSponsorsQuery.data?.items ?? publishedSponsorsQuery.data ?? [];
  const publishedSponsors = publishedSponsorsQuery.data ?? [];

  const openCreateSponsorModal = () => {
    setEditingSponsor(null);
    sponsorForm.reset({
      tierId: discoveredTiers[0]?.id ?? '__new__',
      tierName: '',
      brandName: '',
      description: '',
      websiteUrl: '',
      instagramUrl: '',
      displayOrder: 0,
    });
    setSponsorModalOpen(true);
  };

  const openEditSponsorModal = (sp: SponsorRecord) => {
    setEditingSponsor(sp);
    sponsorForm.reset({
      tierId: sp.tierId,
      tierName: '',
      brandName: sp.brandName,
      description: sp.description ?? '',
      websiteUrl: sp.websiteUrl ?? '',
      instagramUrl: sp.instagramUrl ?? '',
      displayOrder: sp.displayOrder,
    });
    setSponsorModalOpen(true);
  };

  return (
    <OrganizerAppShell section="Sponsors & Partners">
      <PageHeader
        eyebrow={
          selectedEdition ? `${selectedEdition.editionLabel} · BRAND PARTNERSHIPS` : 'SPONSORS'
        }
        title="Sponsors & Partners"
        description="Manage pageant sponsor tiers, quarantined logo artwork uploads, publication state, and partner leads."
        actions={
          <PermissionGate capability="SPONSOR_MANAGE">
            <>
              <SecondaryButton type="button" onClick={() => setTierModalOpen(true)}>
                <Plus className="h-3.5 w-3.5" />
                Add Tier
              </SecondaryButton>
              <PrimaryButton type="button" onClick={openCreateSponsorModal}>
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
          <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[var(--line)] pb-3">
            <div role="tablist" className="flex flex-wrap gap-2">
              {(
                [
                  ['sponsors', `Sponsors (${adminSponsors.length})`],
                  ['inquiries', `Partner Inquiries (${inquiriesQuery.data?.length ?? 0})`],
                  ['preview', 'Contestant App Preview'],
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
            {tab === 'sponsors' && discoveredTiers.length > 0 && (
              <SelectField
                aria-label="Filter sponsors by tier"
                value={tierFilter}
                onChange={(e) => setTierFilter(e.target.value)}
                className="h-9 w-48 py-1 text-xs"
              >
                <option value="">All sponsor tiers</option>
                {discoveredTiers.map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.name} ({t.sponsorCount ?? 0})
                  </option>
                ))}
              </SelectField>
            )}
          </div>

          {tab === 'sponsors' && (
            <>
              {adminSponsorsQuery.isLoading ? (
                <LoadingSkeleton className="h-48" />
              ) : adminSponsorsQuery.error ? (
                <ErrorState
                  error={adminSponsorsQuery.error}
                  onRetry={() => void adminSponsorsQuery.refetch()}
                />
              ) : adminSponsors.length === 0 ? (
                <EmptyState
                  showPalace
                  title="No sponsors added for this edition"
                  description="Create a sponsor tier (e.g. Title Sponsor, Powered By, Associate Partners) and add brand partners."
                />
              ) : (
                <ResponsiveGrid cols={3}>
                  {adminSponsors.map((sp) => (
                    <PanelCard key={sp.id} className="flex flex-col justify-between">
                      <div className="space-y-3">
                        <div className="flex items-start justify-between gap-2">
                          <span className="rounded-full bg-[#F7EFDF] px-2.5 py-0.5 text-[10px] font-bold tracking-wide text-[#8A6E3F] uppercase">
                            {sp.tier?.name || 'Partner'}
                          </span>
                          <StatusBadge
                            status={sp.published ? 'VERIFIED' : 'DRAFT'}
                            label={sp.published ? 'Published' : 'Draft'}
                          />
                        </div>

                        {sp.logoAssetId && (
                          <div className="space-y-1.5">
                            <SponsorLogoPreview
                              eventId={selectedEditionId}
                              publicAssetId={sp.logoAssetId}
                              brandName={sp.brandName}
                              validationState={sp.logoAsset?.validationState}
                            />
                            <div className="flex items-center justify-between text-[10px] text-[var(--muted)]">
                              <span>Logo: {sp.logoAsset?.validationState ?? 'PASSED'}</span>
                              {sp.logoAsset?.validationState === 'PASSED' && (
                                <PermissionGate capability="SPONSOR_PUBLISH">
                                  <button
                                    type="button"
                                    onClick={() =>
                                      publishLogoMediaMutation.mutate({
                                        publicAssetId: sp.logoAssetId!,
                                        published: !sp.logoAsset?.published,
                                      })
                                    }
                                    className="font-semibold text-[#7955A5] hover:underline"
                                  >
                                    {sp.logoAsset?.published ? 'Unpublish Logo' : 'Publish Logo'}
                                  </button>
                                </PermissionGate>
                              )}
                            </div>
                          </div>
                        )}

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

                      <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-[var(--line)] pt-3">
                        <span className="text-[11px] text-[var(--muted)]">
                          Order #{sp.displayOrder}
                        </span>
                        <div className="flex flex-wrap gap-1.5">
                          <PermissionGate capability="SPONSOR_MANAGE">
                            <SecondaryButton
                              type="button"
                              onClick={() => openEditSponsorModal(sp)}
                              className="px-2.5 py-1.5 text-[11px]"
                            >
                              <Edit3 className="h-3 w-3" />
                              Edit
                            </SecondaryButton>
                            <SecondaryButton
                              type="button"
                              onClick={() => {
                                setLogoTargetSponsor(sp);
                                setSelectedLogoFile(null);
                                setUploadedAssetState(null);
                              }}
                              className="px-2.5 py-1.5 text-[11px]"
                            >
                              <ImagePlus className="h-3 w-3" />
                              Upload Logo
                            </SecondaryButton>
                          </PermissionGate>
                          <PermissionGate capability="SPONSOR_PUBLISH">
                            <SecondaryButton
                              type="button"
                              disabled={publishMutation.isPending}
                              onClick={() =>
                                publishMutation.mutate({
                                  sponsorId: sp.id,
                                  published: !sp.published,
                                })
                              }
                              className="px-3 py-1.5 text-[11px]"
                            >
                              {sp.published ? 'Unpublish' : 'Publish'}
                            </SecondaryButton>
                          </PermissionGate>
                        </div>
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
                <ErrorState
                  error={inquiriesQuery.error}
                  onRetry={() => void inquiriesQuery.refetch()}
                />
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
                        {sp.logoAssetId && (
                          <div className="mt-2 flex h-12 items-center justify-start">
                            {/* eslint-disable-next-line @next/next/no-img-element */}
                            <img
                              src={`${getApiBaseUrl()}/public/media/${sp.logoAssetId}/content`}
                              alt={`${sp.brandName} official logo`}
                              className="max-h-full max-w-[140px] rounded bg-white/95 object-contain p-1"
                            />
                          </div>
                        )}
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
      <ModalDialog
        open={tierModalOpen}
        onClose={() => setTierModalOpen(false)}
        title="Create Sponsor Tier"
        eyebrow="SPONSOR_MANAGE"
      >
        <form
          onSubmit={tierForm.handleSubmit((v) => createTierMutation.mutate(v))}
          className="space-y-4"
        >
          <FormField label="Tier name" htmlFor="tier-name" required>
            <TextInput id="tier-name" placeholder="Title Sponsor" {...tierForm.register('name')} />
          </FormField>
          <FormField label="Display order" htmlFor="tier-order" required>
            <TextInput id="tier-order" type="number" {...tierForm.register('displayOrder')} />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setTierModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={createTierMutation.isPending}>
              {createTierMutation.isPending ? 'Saving…' : 'Create Tier'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Create / Edit Sponsor Modal */}
      <ModalDialog
        open={sponsorModalOpen}
        onClose={() => {
          setSponsorModalOpen(false);
          setEditingSponsor(null);
        }}
        title={editingSponsor ? 'Edit Sponsor Profile' : 'Add Sponsor Profile'}
        eyebrow="SPONSOR_MANAGE"
      >
        <form
          onSubmit={sponsorForm.handleSubmit((v) => saveSponsorMutation.mutate(v))}
          className="space-y-4"
        >
          {discoveredTiers.length > 0 && (
            <FormField label="Sponsor tier" htmlFor="sp-tier-select">
              <SelectField
                id="sp-tier-select"
                value={sponsorForm.watch('tierId') || '__new__'}
                onChange={(e) => {
                  const val = e.target.value;
                  sponsorForm.setValue('tierId', val);
                  if (val !== '__new__') {
                    sponsorForm.setValue('tierName', '');
                  }
                }}
              >
                {discoveredTiers.map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.name} (order {t.displayOrder})
                  </option>
                ))}
                <option value="__new__">+ Create new tier…</option>
              </SelectField>
            </FormField>
          )}
          {(discoveredTiers.length === 0 || sponsorForm.watch('tierId') === '__new__') && (
            <FormField
              label={discoveredTiers.length === 0 ? 'Tier name (optional)' : 'New tier name'}
              htmlFor="sp-tier-name"
              error={sponsorForm.formState.errors.tierName?.message}
              hint="Automatically creates the tier if it doesn't exist yet (defaults to General if left blank)."
            >
              <TextInput
                id="sp-tier-name"
                placeholder="Title Sponsor"
                {...sponsorForm.register('tierName')}
              />
            </FormField>
          )}
          <FormField
            label="Brand name"
            htmlFor="sp-brand"
            error={sponsorForm.formState.errors.brandName?.message}
            required
          >
            <TextInput
              id="sp-brand"
              placeholder="Mysore Silk House"
              {...sponsorForm.register('brandName')}
            />
          </FormField>
          <FormField label="Description" htmlFor="sp-desc">
            <TextAreaField
              id="sp-desc"
              placeholder="Official Heritage Fashion Partner"
              {...sponsorForm.register('description')}
            />
          </FormField>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Website URL" htmlFor="sp-web">
              <TextInput
                id="sp-web"
                placeholder="https://example.com"
                {...sponsorForm.register('websiteUrl')}
              />
            </FormField>
            <FormField label="Instagram URL" htmlFor="sp-ig">
              <TextInput
                id="sp-ig"
                placeholder="https://instagram.com/..."
                {...sponsorForm.register('instagramUrl')}
              />
            </FormField>
          </div>
          <FormField label="Display order" htmlFor="sp-order">
            <TextInput id="sp-order" type="number" {...sponsorForm.register('displayOrder')} />
          </FormField>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setSponsorModalOpen(false);
                setEditingSponsor(null);
              }}
            >
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={saveSponsorMutation.isPending}>
              <Handshake className="h-4 w-4" />
              {saveSponsorMutation.isPending
                ? 'Saving…'
                : editingSponsor
                  ? 'Save Changes'
                  : 'Create Sponsor'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Upload & Attach Quarantined Sponsor Logo Modal */}
      <ModalDialog
        open={Boolean(logoTargetSponsor)}
        onClose={() => {
          setLogoTargetSponsor(null);
          setSelectedLogoFile(null);
          setUploadedAssetState(null);
        }}
        title="Upload Sponsor Artwork"
        eyebrow={logoTargetSponsor?.brandName}
      >
        {logoTargetSponsor && selectedEditionId && (
          <div className="space-y-4">
            <p className="m-0 text-xs text-[var(--muted)]">
              Sponsor artwork uploads enter quarantine first, undergo magic-byte, ClamAV, and image
              normalization checks in the worker, and can only be previewed or attached after{' '}
              <code>PASSED</code>.
            </p>
            <FormField label="Select JPEG or PNG logo file (max 10 MB)" htmlFor="sp-logo-file">
              <input
                id="sp-logo-file"
                type="file"
                accept="image/png,image/jpeg"
                onChange={(e) => setSelectedLogoFile(e.target.files?.[0] ?? null)}
                className="block w-full rounded-xl border border-[var(--line)] bg-white p-2 text-xs text-[var(--ink)]"
              />
            </FormField>

            {uploadedAssetState && (
              <div className="space-y-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3 text-xs">
                <div className="flex items-center justify-between">
                  <span>Asset {uploadedAssetState.publicAssetId.slice(0, 8)}</span>
                  <StatusBadge status={uploadedAssetState.validationState} />
                </div>
                <SponsorLogoPreview
                  eventId={selectedEditionId}
                  publicAssetId={uploadedAssetState.publicAssetId}
                  brandName={logoTargetSponsor.brandName}
                  validationState={uploadedAssetState.validationState}
                />
                <div className="flex flex-wrap gap-2">
                  <SecondaryButton
                    type="button"
                    onClick={async () => {
                      try {
                        await sponsorsService.getUnpublishedSponsorPreview(
                          selectedEditionId,
                          uploadedAssetState.publicAssetId,
                        );
                        setUploadedAssetState((prev) =>
                          prev ? { ...prev, validationState: 'PASSED' } : null,
                        );
                        await invalidateSponsors();
                      } catch (err) {
                        const message = getErrorMessage(err, '');
                        if (/failed/i.test(message)) {
                          setUploadedAssetState((prev) =>
                            prev ? { ...prev, validationState: 'FAILED' } : null,
                          );
                        }
                        await invalidateSponsors();
                      }
                    }}
                    className="px-3 py-1.5 text-[11px]"
                  >
                    <RefreshCw className="h-3.5 w-3.5" />
                    Check Scan Status
                  </SecondaryButton>
                  {uploadedAssetState.validationState === 'PASSED' && (
                    <PrimaryButton
                      type="button"
                      disabled={attachLogoMutation.isPending}
                      onClick={() =>
                        attachLogoMutation.mutate({
                          sponsorId: logoTargetSponsor.id,
                          logoAssetId: uploadedAssetState.publicAssetId,
                        })
                      }
                      className="px-3 py-1.5 text-[11px]"
                    >
                      <CheckCircle2 className="h-3.5 w-3.5" />
                      {attachLogoMutation.isPending ? 'Attaching…' : 'Attach Logo'}
                    </PrimaryButton>
                  )}
                </div>
              </div>
            )}

            <FormActions>
              <SecondaryButton
                type="button"
                onClick={() => {
                  setLogoTargetSponsor(null);
                  setSelectedLogoFile(null);
                  setUploadedAssetState(null);
                }}
              >
                Close
              </SecondaryButton>
              <PrimaryButton
                type="button"
                disabled={!selectedLogoFile || uploadLogoMutation.isPending}
                onClick={() => {
                  if (selectedLogoFile) {
                    uploadLogoMutation.mutate({
                      sponsor: logoTargetSponsor,
                      file: selectedLogoFile,
                    });
                  }
                }}
              >
                <UploadCloud className="h-4 w-4" />
                {uploadLogoMutation.isPending ? 'Uploading…' : 'Upload to Quarantine'}
              </PrimaryButton>
            </FormActions>
          </div>
        )}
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
            <SecondaryButton type="button" onClick={() => setEditingLead(null)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={updateLeadMutation.isPending}>
              {updateLeadMutation.isPending ? 'Updating…' : 'Save Lead Update'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
