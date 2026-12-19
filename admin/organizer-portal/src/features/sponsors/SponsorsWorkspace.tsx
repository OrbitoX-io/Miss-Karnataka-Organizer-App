'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import {
  AlertCircle,
  ArrowLeft,
  ArrowRight,
  ArrowUpRight,
  CalendarClock,
  CheckCircle2,
  Copy,
  Crown,
  Edit3,
  Eye,
  Globe,
  Handshake,
  ImagePlus,
  Loader2,
  MailOpen,
  Plus,
  RefreshCw,
  Search,
  Share2,
  Sparkles,
  Trash2,
  UploadCloud,
  X,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { getApiBaseUrl } from '../../services/api/api-client';
import { sponsorsService } from '../../services/sponsors.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type {
  PartnerInquiryRecord,
  SponsorRecord,
  SponsorTierRecord,
} from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { ConfirmDialog, ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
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
  GlassPanel,
  StudioDropdown,
  StudioPageHeader,
  StudioStatCard,
} from '../../components/studio/StudioPrimitives';

const tierSchema = z.object({
  name: z.string().trim().min(2, 'Tier name must be at least 2 characters'),
  displayOrder: z.coerce.number().int().min(0),
});

const sponsorSchema = z.object({
  tierId: z.string().trim().optional(),
  tierName: z
    .string()
    .trim()
    .optional()
    .refine((v) => !v || v.length >= 2, 'Tier name must be at least 2 characters'),
  brandName: z.string().trim().min(2, 'Brand name is required'),
  description: z.string().optional(),
  websiteUrl: z.string().optional(),
  instagramUrl: z.string().optional(),
  displayOrder: z.coerce.number().int().min(0).optional(),
  startsAt: z.string().optional(),
  endsAt: z.string().optional(),
});

const LEAD_STATE_OPTIONS: Array<{ value: PartnerInquiryRecord['state']; label: string }> = [
  { value: 'NEW', label: 'New Lead' },
  { value: 'CONTACTED', label: 'Contacted' },
  { value: 'QUALIFIED', label: 'Qualified' },
  { value: 'PROPOSAL_SENT', label: 'Proposal Sent' },
  { value: 'WON', label: 'Won' },
  { value: 'LOST', label: 'Lost' },
  { value: 'CLOSED', label: 'Closed' },
];

const SPONSOR_STATUS_OPTIONS: Array<{ value: 'all' | 'published' | 'drafts'; label: string }> = [
  { value: 'all', label: 'All status' },
  { value: 'published', label: 'Published' },
  { value: 'drafts', label: 'Drafts' },
];

function toDateInputValue(iso?: string | null): string {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  return d.toISOString().slice(0, 10);
}

function getSponsorVisibility(sp: SponsorRecord): {
  status: string;
  label: string;
} {
  if (!sp.published) {
    return { status: 'DRAFT', label: 'Draft' };
  }
  const now = Date.now();
  if (sp.startsAt && new Date(sp.startsAt).getTime() > now) {
    return { status: 'PENDING_REVIEW', label: 'Scheduled' };
  }
  if (sp.endsAt && new Date(sp.endsAt).getTime() < now) {
    return { status: 'REJECTED', label: 'Expired' };
  }
  return { status: 'VERIFIED', label: 'Published' };
}

function extractMonogram(name: string): string {
  const words = name.trim().split(/\s+/).filter(Boolean);
  if (words.length === 0) return 'MK';
  if (words.length === 1) return words[0].slice(0, 2).toUpperCase();
  return `${words[0][0] ?? ''}${words[1][0] ?? ''}`.toUpperCase();
}

function PreviewLogoBox({
  logoAssetId,
  brandName,
  fallbackClassName,
  sizeClassName,
  textClassName,
}: {
  logoAssetId?: string | null;
  brandName: string;
  fallbackClassName: string;
  sizeClassName: string;
  textClassName: string;
}) {
  const [broken, setBroken] = useState(false);

  if (logoAssetId && !broken) {
    return (
      <div
        className={`flex shrink-0 items-center justify-center overflow-hidden rounded-2xl border border-white/75 bg-white ${sizeClassName}`}
      >
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          src={`${getApiBaseUrl()}/public/media/${logoAssetId}/content`}
          alt={brandName}
          onError={() => setBroken(true)}
          className="h-full w-full object-contain p-1"
        />
      </div>
    );
  }

  return (
    <div
      className={`flex shrink-0 items-center justify-center overflow-hidden rounded-2xl border border-white/75 font-extrabold ${sizeClassName} ${fallbackClassName} ${textClassName}`}
    >
      {extractMonogram(brandName)}
    </div>
  );
}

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

type CardLogoUploadState = {
  runId: string;
  fileName: string;
  stage: 'uploading' | 'scanning' | 'attaching' | 'failed';
  publicAssetId?: string;
  validationState?: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  error?: string;
};

const MAX_LOGO_BYTES = 10 * 1024 * 1024;

export function SponsorsWorkspace() {
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [tab, setTab] = useState<'sponsors' | 'tiers' | 'inquiries' | 'preview'>('sponsors');
  const [tierFilter, setTierFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'published' | 'drafts'>('all');
  const [search, setSearch] = useState('');
  const [leadSearch, setLeadSearch] = useState('');
  const [leadFilterState, setLeadFilterState] = useState('');

  const [tierModalOpen, setTierModalOpen] = useState(false);
  const [editingTier, setEditingTier] = useState<SponsorTierRecord | null>(null);
  const [deleteTierTarget, setDeleteTierTarget] = useState<SponsorTierRecord | null>(null);

  const [sponsorModalOpen, setSponsorModalOpen] = useState(false);
  const [editingSponsor, setEditingSponsor] = useState<SponsorRecord | null>(null);
  const [deleteSponsorTarget, setDeleteSponsorTarget] = useState<SponsorRecord | null>(null);
  const [removeLogoTarget, setRemoveLogoTarget] = useState<SponsorRecord | null>(null);
  const [pendingModalLogoFile, setPendingModalLogoFile] = useState<File | null>(null);
  const [cardLogoUploads, setCardLogoUploads] = useState<Record<string, CardLogoUploadState>>({});

  const [editingLead, setEditingLead] = useState<PartnerInquiryRecord | null>(null);
  const [deleteLeadTarget, setDeleteLeadTarget] = useState<PartnerInquiryRecord | null>(null);
  const [leadState, setLeadState] = useState<PartnerInquiryRecord['state']>('CONTACTED');
  const [leadNotes, setLeadNotes] = useState('');

  const isMountedRef = useRef(true);
  const selectedEditionIdRef = useRef(selectedEditionId);
  selectedEditionIdRef.current = selectedEditionId;
  const latestUploadRunRef = useRef<Record<string, string>>({});

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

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
      startsAt: '',
      endsAt: '',
    },
  });

  const invalidateSponsors = () =>
    Promise.all([
      queryClient.invalidateQueries({ queryKey: ['admin', 'sponsor-tiers', selectedEditionId] }),
      queryClient.invalidateQueries({ queryKey: ['admin', 'sponsors', selectedEditionId] }),
      queryClient.invalidateQueries({ queryKey: ['public', 'sponsors', selectedEditionId] }),
    ]);

  const saveTierMutation = useMutation({
    mutationFn: (v: z.infer<typeof tierSchema>) => {
      if (editingTier) {
        return sponsorsService.updateSponsorTier(selectedEditionId!, editingTier.id, v);
      }
      return sponsorsService.createSponsorTier(selectedEditionId!, v);
    },
    onSuccess: async (saved) => {
      await invalidateSponsors();
      if (!editingTier) {
        sponsorForm.setValue('tierId', saved.id);
      }
      setTierModalOpen(false);
      setEditingTier(null);
      tierForm.reset();
      notify({
        title: editingTier ? `Tier "${saved.name}" updated` : `Tier "${saved.name}" created`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: editingTier ? 'Failed to update tier' : 'Failed to create tier',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const deleteTierMutation = useMutation({
    mutationFn: (tierId: string) => sponsorsService.deleteSponsorTier(selectedEditionId!, tierId),
    onSuccess: async () => {
      await invalidateSponsors();
      setDeleteTierTarget(null);
      notify({ title: 'Sponsor tier deleted', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Cannot delete tier',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const saveSponsorMutation = useMutation({
    mutationFn: (v: z.infer<typeof sponsorSchema>) => {
      const selectedTierId = v.tierId && v.tierId !== '__new__' ? v.tierId.trim() : undefined;
      const tierPayload = selectedTierId
        ? { tierId: selectedTierId }
        : { tierName: v.tierName?.trim() || undefined };
      const startsAtIso = v.startsAt?.trim()
        ? new Date(`${v.startsAt}T00:00:00.000Z`).toISOString()
        : null;
      const endsAtIso = v.endsAt?.trim()
        ? new Date(`${v.endsAt}T23:59:59.000Z`).toISOString()
        : null;

      if (editingSponsor) {
        return sponsorsService.updateSponsor(selectedEditionId!, editingSponsor.id, {
          ...tierPayload,
          brandName: v.brandName,
          description: v.description?.trim() ?? '',
          websiteUrl: v.websiteUrl?.trim() ?? '',
          instagramUrl: v.instagramUrl?.trim() ?? '',
          displayOrder: v.displayOrder ?? 0,
          startsAt: startsAtIso,
          endsAt: endsAtIso,
        });
      }
      return sponsorsService.createSponsor(selectedEditionId!, {
        ...tierPayload,
        brandName: v.brandName,
        description: v.description?.trim() || undefined,
        websiteUrl: v.websiteUrl?.trim() || undefined,
        instagramUrl: v.instagramUrl?.trim() || undefined,
        displayOrder: v.displayOrder ?? 0,
        startsAt: startsAtIso ?? undefined,
        endsAt: endsAtIso ?? undefined,
      });
    },
    onSuccess: async (saved) => {
      const queuedLogoFile = pendingModalLogoFile;
      await invalidateSponsors();
      setSponsorModalOpen(false);
      setEditingSponsor(null);
      setPendingModalLogoFile(null);
      sponsorForm.reset();
      notify({
        title: editingSponsor
          ? `Sponsor "${saved.brandName}" updated`
          : `Sponsor "${saved.brandName}" saved`,
        tone: 'success',
      });
      if (!editingSponsor && queuedLogoFile && selectedEditionIdRef.current) {
        void runDirectLogoUpload(selectedEditionIdRef.current, saved.id, queuedLogoFile);
      }
    },
    onError: (err) =>
      notify({
        title: editingSponsor ? 'Failed to update sponsor' : 'Failed to create sponsor',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const duplicateSponsorMutation = useMutation({
    mutationFn: (sp: SponsorRecord) => {
      const maxOrder =
        (adminSponsorsQuery.data?.items ?? []).reduce((m, s) => Math.max(m, s.displayOrder), -1) +
        1;
      return sponsorsService.createSponsor(selectedEditionId!, {
        tierId: sp.tierId,
        brandName: `${sp.brandName} (Copy)`,
        description: sp.description ?? undefined,
        websiteUrl: sp.websiteUrl ?? undefined,
        instagramUrl: sp.instagramUrl ?? undefined,
        displayOrder: maxOrder,
      });
    },
    onSuccess: async (cloned) => {
      await invalidateSponsors();
      notify({
        title: `Cloned as draft: "${cloned.brandName}"`,
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Failed to duplicate sponsor',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const reorderSponsorsMutation = useMutation({
    mutationFn: (orderedIds: string[]) =>
      sponsorsService.reorderSponsors(selectedEditionId!, orderedIds),
    onSuccess: async () => {
      await invalidateSponsors();
      notify({ title: 'Sponsor order updated', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Reorder failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const deleteSponsorMutation = useMutation({
    mutationFn: (sponsorId: string) =>
      sponsorsService.deleteSponsor(selectedEditionId!, sponsorId),
    onSuccess: async () => {
      await invalidateSponsors();
      setDeleteSponsorTarget(null);
      notify({ title: 'Sponsor deleted', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Delete failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const removeLogoMutation = useMutation({
    mutationFn: (sponsorId: string) =>
      sponsorsService.updateSponsor(selectedEditionId!, sponsorId, { logoAssetId: null }),
    onSuccess: async () => {
      await invalidateSponsors();
      setRemoveLogoTarget(null);
      notify({ title: 'Sponsor logo removed', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Failed to remove logo',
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

  const updateCardLogoState = (sponsorId: string, next: CardLogoUploadState | null) => {
    if (!isMountedRef.current) return;
    setCardLogoUploads((prev) => {
      if (!next) {
        const copy = { ...prev };
        delete copy[sponsorId];
        return copy;
      }
      return { ...prev, [sponsorId]: next };
    });
  };

  const runDirectLogoUpload = async (editionId: string, sponsorId: string, file: File) => {
    const normalizedMime = file.type === 'image/jpg' ? 'image/jpeg' : file.type;
    if (normalizedMime !== 'image/jpeg' && normalizedMime !== 'image/png') {
      const message = 'Only JPEG and PNG sponsor logos are allowed.';
      notify({ title: 'Invalid logo format', description: message, tone: 'error' });
      updateCardLogoState(sponsorId, {
        runId: `err-${Date.now()}`,
        fileName: file.name,
        stage: 'failed',
        error: message,
      });
      return;
    }

    if (file.size > MAX_LOGO_BYTES) {
      const message = 'Logo file exceeds the 10 MB upload limit.';
      notify({ title: 'File too large', description: message, tone: 'error' });
      updateCardLogoState(sponsorId, {
        runId: `err-${Date.now()}`,
        fileName: file.name,
        stage: 'failed',
        error: message,
      });
      return;
    }

    const runId = `${sponsorId}-${Date.now()}-${Math.random().toString(16).slice(2)}`;
    latestUploadRunRef.current[sponsorId] = runId;

    const isCurrentRun = () =>
      isMountedRef.current &&
      selectedEditionIdRef.current === editionId &&
      latestUploadRunRef.current[sponsorId] === runId;

    updateCardLogoState(sponsorId, {
      runId,
      fileName: file.name,
      stage: 'uploading',
    });

    try {
      const session = await sponsorsService.createSponsorLogoUploadSession(editionId, {
        declaredMimeType: normalizedMime,
        expectedBytes: file.size,
        sponsorId,
      });
      await sponsorsService.uploadSponsorLogoContent(editionId, session.sessionId, file);
      const completed = await sponsorsService.completeSponsorLogoUpload(
        editionId,
        session.sessionId,
      );

      if (!isCurrentRun()) return;

      if (completed.validationState === 'FAILED') {
        const message = 'Logo failed security validation. Upload a clean JPEG or PNG file.';
        updateCardLogoState(sponsorId, {
          runId,
          fileName: file.name,
          stage: 'failed',
          publicAssetId: completed.publicAssetId,
          validationState: 'FAILED',
          error: message,
        });
        notify({ title: 'Logo validation failed', description: message, tone: 'error' });
        return;
      }

      if (completed.validationState !== 'PASSED') {
        updateCardLogoState(sponsorId, {
          runId,
          fileName: file.name,
          stage: 'scanning',
          publicAssetId: completed.publicAssetId,
          validationState: completed.validationState,
        });

        let passed = false;
        for (let attempt = 0; attempt < 30; attempt += 1) {
          await new Promise((resolve) => window.setTimeout(resolve, attempt === 0 ? 500 : 1500));
          if (!isCurrentRun()) return;

          try {
            await sponsorsService.getUnpublishedSponsorPreview(editionId, completed.publicAssetId);
            passed = true;
            break;
          } catch (err) {
            const msg = getErrorMessage(err, '');
            if (/failed|rejected|invalid/i.test(msg)) {
              throw new Error(msg || 'Logo failed security validation.');
            }
          }
        }

        if (!isCurrentRun()) return;
        if (!passed) {
          updateCardLogoState(sponsorId, {
            runId,
            fileName: file.name,
            stage: 'failed',
            publicAssetId: completed.publicAssetId,
            validationState: completed.validationState,
            error:
              'Security scan is still queued. Ensure the worker is running and click Check & Save.',
          });
          return;
        }
      }

      if (!isCurrentRun()) return;
      updateCardLogoState(sponsorId, {
        runId,
        fileName: file.name,
        stage: 'attaching',
        publicAssetId: completed.publicAssetId,
        validationState: 'PASSED',
      });

      await sponsorsService.updateSponsor(editionId, sponsorId, {
        logoAssetId: completed.publicAssetId,
      });
      await invalidateSponsors();

      if (!isCurrentRun()) return;
      updateCardLogoState(sponsorId, null);
      notify({
        title: 'Sponsor logo updated',
        description: `"${file.name}" passed security validation and is saved to this sponsor.`,
        tone: 'success',
      });
    } catch (err) {
      if (!isCurrentRun()) return;
      const description = getErrorMessage(err);
      updateCardLogoState(sponsorId, {
        runId,
        fileName: file.name,
        stage: 'failed',
        error: description,
      });
      notify({ title: 'Logo upload failed', description, tone: 'error' });
    }
  };

  const checkCardScanAndSaveNow = async (sponsorId: string) => {
    const editionId = selectedEditionIdRef.current;
    const state = cardLogoUploads[sponsorId];
    if (!editionId || !state?.publicAssetId) return;

    const runId = `${sponsorId}-manual-${Date.now()}`;
    latestUploadRunRef.current[sponsorId] = runId;
    updateCardLogoState(sponsorId, { ...state, runId, stage: 'scanning', error: undefined });

    try {
      await sponsorsService.getUnpublishedSponsorPreview(editionId, state.publicAssetId);
      updateCardLogoState(sponsorId, {
        ...state,
        runId,
        stage: 'attaching',
        validationState: 'PASSED',
      });
      await sponsorsService.updateSponsor(editionId, sponsorId, {
        logoAssetId: state.publicAssetId,
      });
      await invalidateSponsors();
      updateCardLogoState(sponsorId, null);
      notify({ title: 'Sponsor logo updated', tone: 'success' });
    } catch (err) {
      const description = getErrorMessage(err);
      updateCardLogoState(sponsorId, {
        ...state,
        runId,
        stage: 'failed',
        error: description,
      });
    }
  };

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

  const deleteLeadMutation = useMutation({
    mutationFn: (inquiryId: string) =>
      sponsorsService.deletePartnerInquiry(selectedEditionId!, inquiryId),
    onSuccess: async () => {
      await queryClient.invalidateQueries({
        queryKey: ['admin', 'partner-inquiries', selectedEditionId],
      });
      setDeleteLeadTarget(null);
      notify({ title: 'Partner inquiry deleted', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Delete failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const discoveredTiers = tiersQuery.data?.items ?? [];
  const adminSponsors = adminSponsorsQuery.data?.items ?? publishedSponsorsQuery.data ?? [];
  const publishedSponsors = publishedSponsorsQuery.data ?? [];
  const partnerInquiries = inquiriesQuery.data ?? [];
  const newLeadsCount = useMemo(
    () => partnerInquiries.filter((lead) => lead.state === 'NEW').length,
    [partnerInquiries],
  );

  const filteredSponsors = useMemo(() => {
    const q = search.trim().toLowerCase();
    return adminSponsors.filter((sp) => {
      if (statusFilter === 'published' && !sp.published) return false;
      if (statusFilter === 'drafts' && sp.published) return false;
      if (
        q &&
        !`${sp.brandName} ${sp.description ?? ''} ${sp.tier?.name ?? ''}`.toLowerCase().includes(q)
      ) {
        return false;
      }
      return true;
    });
  }, [adminSponsors, search, statusFilter]);

  const filteredInquiries = useMemo(() => {
    const q = leadSearch.trim().toLowerCase();
    return partnerInquiries.filter((lead) => {
      if (leadFilterState && lead.state !== leadFilterState) return false;
      if (
        q &&
        !`${lead.organizationName} ${lead.contactPerson} ${lead.email} ${lead.desiredTier ?? ''} ${lead.message}`
          .toLowerCase()
          .includes(q)
      ) {
        return false;
      }
      return true;
    });
  }, [partnerInquiries, leadFilterState, leadSearch]);

  const canQuickReorder = !search.trim() && statusFilter === 'all' && !tierFilter;

  const moveSponsor = (index: number, delta: -1 | 1) => {
    const target = index + delta;
    if (target < 0 || target >= filteredSponsors.length) return;
    const orderedIds = filteredSponsors.map((s) => s.id);
    const [moved] = orderedIds.splice(index, 1);
    orderedIds.splice(target, 0, moved);
    reorderSponsorsMutation.mutate(orderedIds);
  };

  const tierFilterOptions = useMemo(
    () => [
      { value: '', label: 'All sponsor tiers' },
      ...discoveredTiers.map((t) => ({
        value: t.id,
        label: `${t.name} (${t.sponsorCount ?? 0})`,
      })),
    ],
    [discoveredTiers],
  );
  const modalTierOptions = useMemo(
    () => [
      ...discoveredTiers.map((t) => ({
        value: t.id,
        label: t.name,
        description: `Display order #${t.displayOrder}`,
      })),
      { value: '__new__', label: '+ Create new tier…' },
    ],
    [discoveredTiers],
  );
  const leadFilterOptions = useMemo(
    () => [{ value: '', label: 'All lead states' }, ...LEAD_STATE_OPTIONS],
    [],
  );

  const openCreateTierModal = () => {
    setEditingTier(null);
    const nextOrder =
      discoveredTiers.length > 0
        ? Math.max(...discoveredTiers.map((t) => t.displayOrder)) + 1
        : 0;
    tierForm.reset({ name: '', displayOrder: nextOrder });
    setTierModalOpen(true);
  };

  const openEditTierModal = (tier: SponsorTierRecord) => {
    setEditingTier(tier);
    tierForm.reset({ name: tier.name, displayOrder: tier.displayOrder });
    setTierModalOpen(true);
  };

  const openCreateSponsorModal = () => {
    setEditingSponsor(null);
    setPendingModalLogoFile(null);
    const nextOrder =
      adminSponsors.length > 0 ? Math.max(...adminSponsors.map((s) => s.displayOrder)) + 1 : 0;
    sponsorForm.reset({
      tierId: discoveredTiers[0]?.id ?? '__new__',
      tierName: '',
      brandName: '',
      description: '',
      websiteUrl: '',
      instagramUrl: '',
      displayOrder: nextOrder,
      startsAt: '',
      endsAt: '',
    });
    setSponsorModalOpen(true);
  };

  const openEditSponsorModal = (sp: SponsorRecord) => {
    setEditingSponsor(sp);
    setPendingModalLogoFile(null);
    sponsorForm.reset({
      tierId: sp.tierId,
      tierName: '',
      brandName: sp.brandName,
      description: sp.description ?? '',
      websiteUrl: sp.websiteUrl ?? '',
      instagramUrl: sp.instagramUrl ?? '',
      displayOrder: sp.displayOrder,
      startsAt: toDateInputValue(sp.startsAt),
      endsAt: toDateInputValue(sp.endsAt),
    });
    setSponsorModalOpen(true);
  };

  const convertLeadToSponsor = (lead: PartnerInquiryRecord) => {
    const matchedTier = discoveredTiers.find(
      (t) => lead.desiredTier && t.name.toLowerCase() === lead.desiredTier.toLowerCase(),
    );
    setEditingSponsor(null);
    setPendingModalLogoFile(null);
    sponsorForm.reset({
      tierId: matchedTier?.id ?? '__new__',
      tierName: matchedTier ? '' : lead.desiredTier || 'Category Partner',
      brandName: lead.organizationName,
      description: lead.message.slice(0, 140),
      websiteUrl: '',
      instagramUrl: '',
      displayOrder: adminSponsors.length,
      startsAt: '',
      endsAt: '',
    });
    setSponsorModalOpen(true);
  };

  const previewTitleSponsor =
    publishedSponsors.find((s) => {
      const t = (s.tier?.name ?? '').toLowerCase();
      return t.includes('title') || t.includes('presenting');
    }) ?? null;
  const previewGold = publishedSponsors.filter(
    (s) => s.id !== previewTitleSponsor?.id && (s.tier?.name ?? '').toLowerCase().includes('gold'),
  );
  const previewOthers = publishedSponsors.filter(
    (s) =>
      s.id !== previewTitleSponsor?.id && !(s.tier?.name ?? '').toLowerCase().includes('gold'),
  );

  const canManageSponsors = hasCapability('SPONSOR_MANAGE');

  return (
    <OrganizerAppShell section="Sponsors & Partners">
      <div className="space-y-4">
        <StudioPageHeader
          eyebrow={
            selectedEdition ? `${selectedEdition.editionLabel} · BRAND PARTNERSHIPS` : 'SPONSORS'
          }
          title="Sponsors & Partners"
          description="Manage pageant sponsor tiers, quarantined logo artwork uploads, publication schedules, and incoming brand inquiries."
          actions={
            <>
              <Link
                href="/titleholders"
                className="inline-flex h-9 items-center gap-1.5 rounded-[11px] border border-[#e7dff0] bg-white/90 px-3.5 text-[11px] font-bold text-[#493b5c] no-underline shadow-[0_5px_14px_rgba(92,72,130,0.04)] transition-colors hover:border-[#d7c6ed] hover:bg-white"
              >
                <Crown className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                <span>Titleholders</span>
              </Link>
              <PermissionGate capability="SPONSOR_MANAGE">
                <>
                  <button
                    type="button"
                    onClick={openCreateTierModal}
                    className="inline-flex h-9 items-center gap-1.5 rounded-[11px] border border-[#e7dff0] bg-white/90 px-3.5 text-[11px] font-bold text-[#493b5c] shadow-[0_5px_14px_rgba(92,72,130,0.04)] transition-colors hover:border-[#d7c6ed] hover:bg-white"
                  >
                    <Plus className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                    <span>Add Tier</span>
                  </button>
                  <button
                    type="button"
                    onClick={openCreateSponsorModal}
                    className="inline-flex h-9 items-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3.5 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845]"
                  >
                    <Plus className="h-3.5 w-3.5" aria-hidden="true" />
                    <span>Add Sponsor</span>
                  </button>
                </>
              </PermissionGate>
            </>
          }
        />

        {!selectedEditionId ? (
          <EmptyState
            showPalace
            title="Select an edition"
            description="Choose a Miss Karnataka edition from the top bar to manage sponsors and leads."
          />
        ) : (
          <div className="space-y-4">
            {/* Summary Metrics */}
            <section
              aria-label="Sponsors summary"
              className="grid grid-cols-2 gap-2.5 lg:grid-cols-4"
            >
              <button
                type="button"
                onClick={() => {
                  setTab('sponsors');
                  setStatusFilter('all');
                }}
                className="text-left"
              >
                <StudioStatCard
                  label="Total sponsors"
                  value={adminSponsors.length.toLocaleString('en-IN')}
                  note={tierFilter ? 'In selected tier' : 'Configured for edition'}
                  icon={<Handshake className="h-4 w-4" />}
                  tone="violet"
                  loading={adminSponsorsQuery.isLoading}
                />
              </button>
              <button type="button" onClick={() => setTab('tiers')} className="text-left">
                <StudioStatCard
                  label="Sponsor tiers"
                  value={discoveredTiers.length.toLocaleString('en-IN')}
                  note="Click to manage tiers"
                  icon={<Crown className="h-4 w-4" />}
                  tone="amber"
                  loading={tiersQuery.isLoading}
                />
              </button>
              <button
                type="button"
                onClick={() => {
                  setTab('sponsors');
                  setStatusFilter('published');
                }}
                className="text-left"
              >
                <StudioStatCard
                  label="Published live"
                  value={publishedSponsors.length.toLocaleString('en-IN')}
                  note="Visible in contestant showcase"
                  icon={<CheckCircle2 className="h-4 w-4" />}
                  tone="green"
                  loading={publishedSponsorsQuery.isLoading}
                />
              </button>
              <button type="button" onClick={() => setTab('inquiries')} className="text-left">
                <StudioStatCard
                  label="Partner inquiries"
                  value={partnerInquiries.length.toLocaleString('en-IN')}
                  note={`${newLeadsCount} awaiting first contact`}
                  icon={<MailOpen className="h-4 w-4" />}
                  tone="rose"
                  loading={inquiriesQuery.isLoading}
                />
              </button>
            </section>

            {/* Studio Tabs + Search / Filters */}
            <GlassPanel className="overflow-visible relative z-20" noPadding={false}>
              <div className="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
                <div role="tablist" className="flex flex-wrap items-center gap-1.5">
                  {(
                    [
                      ['sponsors', `Sponsors (${adminSponsors.length})`],
                      ['tiers', `Tiers (${discoveredTiers.length})`],
                      ['inquiries', `Partner Inquiries (${partnerInquiries.length})`],
                      ['preview', 'Contestant App Preview'],
                    ] as const
                  ).map(([key, label]) => (
                    <button
                      key={key}
                      type="button"
                      role="tab"
                      aria-selected={tab === key}
                      onClick={() => setTab(key)}
                      className={`inline-flex items-center rounded-full border px-3.5 py-1.5 text-[11px] font-bold transition-all ${
                        tab === key
                          ? 'border-[#30253e] bg-[#30253e] text-white shadow-[0_5px_12px_rgba(48,37,62,0.14)]'
                          : 'border-[#84709f]/15 bg-white/80 text-[#726580] hover:border-[#d7c6ed] hover:bg-white'
                      }`}
                    >
                      {label}
                    </button>
                  ))}
                </div>
                {tab === 'sponsors' && (
                  <div className="flex flex-wrap items-center gap-2">
                    <div className="relative">
                      <Search className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-[#8c849a]" />
                      <input
                        type="text"
                        value={search}
                        onChange={(e) => setSearch(e.target.value)}
                        placeholder="Search sponsors…"
                        aria-label="Search sponsors"
                        className="h-9 w-44 rounded-[11px] border border-[#e7dff0] bg-white pr-7 pl-8 text-xs text-[#211b2b] placeholder:text-[#a49bb0] focus:border-[#7c56c7] focus:outline-none"
                      />
                      {search && (
                        <button
                          type="button"
                          aria-label="Clear search"
                          onClick={() => setSearch('')}
                          className="absolute top-1/2 right-2 -translate-y-1/2 text-[#8c849a] hover:text-[#211b2b]"
                        >
                          <X className="h-3.5 w-3.5" />
                        </button>
                      )}
                    </div>
                    <StudioDropdown
                      ariaLabel="Filter sponsors by status"
                      value={statusFilter}
                      onChange={(val) => setStatusFilter(val as 'all' | 'published' | 'drafts')}
                      options={SPONSOR_STATUS_OPTIONS}
                      className="w-36"
                    />
                    {discoveredTiers.length > 0 && (
                      <StudioDropdown
                        ariaLabel="Filter sponsors by tier"
                        value={tierFilter}
                        onChange={(val) => setTierFilter(val)}
                        options={tierFilterOptions}
                        placeholder="All sponsor tiers"
                        className="w-full sm:w-52"
                        menuAlign="right"
                      />
                    )}
                  </div>
                )}
              </div>
            </GlassPanel>

            {tab === 'sponsors' && (
              <>
                {adminSponsorsQuery.isLoading ? (
                  <LoadingSkeleton className="h-48" />
                ) : adminSponsorsQuery.error ? (
                  <ErrorState
                    error={adminSponsorsQuery.error}
                    onRetry={() => void adminSponsorsQuery.refetch()}
                  />
                ) : filteredSponsors.length === 0 ? (
                  <EmptyState
                    showPalace
                    title={
                      search.trim() || statusFilter !== 'all' || tierFilter
                        ? 'No sponsors match your filters'
                        : 'No sponsors added for this edition'
                    }
                    description={
                      search.trim() || statusFilter !== 'all' || tierFilter
                        ? 'Try clearing your search, tier, or status filter.'
                        : 'Create a sponsor tier (e.g. Title Sponsor, Powered By, Associate Partners) and add brand partners.'
                    }
                  />
                ) : (
                  <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3">
                    {filteredSponsors.map((sp, idx) => {
                      const activeUpload = cardLogoUploads[sp.id];
                      const isLogoBusy = Boolean(activeUpload && activeUpload.stage !== 'failed');
                      const visibility = getSponsorVisibility(sp);
                      return (
                        <GlassPanel
                          key={sp.id}
                          className="flex flex-col justify-between transition-all hover:border-[#dfd1f4]"
                        >
                          <div
                            className="space-y-3"
                            onDragOver={(e) => {
                              if (canManageSponsors && !isLogoBusy) e.preventDefault();
                            }}
                            onDrop={(e) => {
                              if (!canManageSponsors || isLogoBusy) return;
                              e.preventDefault();
                              const file = e.dataTransfer.files?.[0];
                              if (file) {
                                void runDirectLogoUpload(selectedEditionId, sp.id, file);
                              }
                            }}
                          >
                            <div className="flex items-start justify-between gap-2">
                              <span className="rounded-full bg-[#f2ecfb] px-2.5 py-0.5 text-[10px] font-bold tracking-wide text-[#6e4da7] uppercase">
                                {sp.tier?.name || 'Partner'}
                              </span>
                              <StatusBadge status={visibility.status} label={visibility.label} />
                            </div>

                            {sp.logoAssetId ? (
                              <div className="space-y-1.5">
                                <SponsorLogoPreview
                                  eventId={selectedEditionId}
                                  publicAssetId={sp.logoAssetId}
                                  brandName={sp.brandName}
                                  validationState={sp.logoAsset?.validationState}
                                />
                                <div className="flex items-center justify-between gap-2 text-[10px] text-[#8c849a]">
                                  <span className="inline-flex items-center gap-1.5">
                                    Logo: {sp.logoAsset?.validationState ?? 'PASSED'}
                                    {sp.published &&
                                      sp.logoAsset?.validationState === 'PASSED' &&
                                      !sp.logoAsset?.published && (
                                        <span className="rounded-full bg-[#FFF1D4] px-1.5 py-0.5 text-[9px] font-bold text-[#9A6210]">
                                          Hidden on App
                                        </span>
                                      )}
                                  </span>
                                  <div className="flex items-center gap-2">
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
                                          className="font-bold text-[#6f49b7] hover:underline"
                                        >
                                          {sp.logoAsset?.published
                                            ? 'Unpublish Logo'
                                            : 'Publish Logo'}
                                        </button>
                                      </PermissionGate>
                                    )}
                                    <PermissionGate capability="SPONSOR_MANAGE">
                                      <button
                                        type="button"
                                        onClick={() => setRemoveLogoTarget(sp)}
                                        className="font-semibold text-[#B5495B] hover:underline"
                                      >
                                        Remove
                                      </button>
                                    </PermissionGate>
                                  </div>
                                </div>
                              </div>
                            ) : (
                              canManageSponsors &&
                              !activeUpload && (
                                <label
                                  htmlFor={`sp-drop-logo-${sp.id}`}
                                  className="flex h-16 cursor-pointer items-center justify-center gap-2 rounded-xl border border-dashed border-[#cbb8e8] bg-[#faf7fd]/80 px-3 text-center text-[11px] font-semibold text-[#6f49b7] transition-colors hover:border-[#9d7bd8] hover:bg-[#f5effd]"
                                >
                                  <UploadCloud className="h-4 w-4 shrink-0" aria-hidden="true" />
                                  <span>Upload JPEG or PNG logo</span>
                                  <input
                                    id={`sp-drop-logo-${sp.id}`}
                                    type="file"
                                    accept="image/png,image/jpeg"
                                    aria-label={`Upload logo for ${sp.brandName}`}
                                    className="sr-only"
                                    onChange={(e) => {
                                      const file = e.target.files?.[0];
                                      e.target.value = '';
                                      if (file) {
                                        void runDirectLogoUpload(selectedEditionId, sp.id, file);
                                      }
                                    }}
                                  />
                                </label>
                              )
                            )}

                            {activeUpload && (
                              <div
                                role="status"
                                className={`rounded-xl border px-3 py-2 text-[11px] ${
                                  activeUpload.stage === 'failed'
                                    ? 'border-[#eccac8] bg-[#fdf4f4] text-[#8a3b37]'
                                    : 'border-[#dfd2f3] bg-[#f7f2fc] text-[#563a84]'
                                }`}
                              >
                                <div className="flex items-center justify-between gap-2">
                                  <div className="flex min-w-0 items-center gap-1.5">
                                    {activeUpload.stage === 'failed' ? (
                                      <AlertCircle className="h-3.5 w-3.5 shrink-0" />
                                    ) : (
                                      <Loader2 className="h-3.5 w-3.5 shrink-0 animate-spin" />
                                    )}
                                    <span className="truncate font-semibold">
                                      {activeUpload.stage === 'uploading'
                                        ? `Uploading ${activeUpload.fileName}…`
                                        : activeUpload.stage === 'scanning'
                                          ? `Scanning ${activeUpload.fileName}…`
                                          : activeUpload.stage === 'attaching'
                                            ? 'Saving validated logo…'
                                            : activeUpload.error || 'Logo upload failed'}
                                    </span>
                                  </div>
                                  <div className="flex shrink-0 items-center gap-1.5">
                                    {activeUpload.stage === 'scanning' &&
                                      activeUpload.publicAssetId && (
                                        <button
                                          type="button"
                                          onClick={() => void checkCardScanAndSaveNow(sp.id)}
                                          className="inline-flex items-center gap-1 font-bold text-[#6f49b7] hover:underline"
                                        >
                                          <RefreshCw className="h-3 w-3" />
                                          Check
                                        </button>
                                      )}
                                    {activeUpload.stage === 'failed' && (
                                      <>
                                        {activeUpload.publicAssetId && (
                                          <button
                                            type="button"
                                            onClick={() => void checkCardScanAndSaveNow(sp.id)}
                                            className="font-bold text-[#6f49b7] hover:underline"
                                          >
                                            Check &amp; Save
                                          </button>
                                        )}
                                        <button
                                          type="button"
                                          aria-label="Dismiss logo error"
                                          onClick={() => updateCardLogoState(sp.id, null)}
                                          className="rounded p-0.5 hover:bg-white/70"
                                        >
                                          <X className="h-3 w-3" />
                                        </button>
                                      </>
                                    )}
                                  </div>
                                </div>
                              </div>
                            )}

                            <h3 className="m-0 text-[18px] font-bold tracking-[-0.02em] text-[#211b2b]">
                              {sp.brandName}
                            </h3>
                            {sp.description && (
                              <p className="m-0 text-xs leading-relaxed text-[#7c718c]">
                                {sp.description}
                              </p>
                            )}
                            {(sp.websiteUrl || sp.instagramUrl) && (
                              <div className="flex flex-wrap gap-2 pt-0.5">
                                {sp.websiteUrl && (
                                  <span className="inline-flex max-w-full items-center gap-1 rounded-full bg-[#f6f1fd] px-2.5 py-0.5 text-[10.5px] font-semibold text-[#5c3ea3]">
                                    <Globe className="h-3 w-3 shrink-0" />
                                    <span className="truncate">{sp.websiteUrl}</span>
                                  </span>
                                )}
                                {sp.instagramUrl && (
                                  <span className="inline-flex items-center gap-1 rounded-full bg-[#fcecf5] px-2.5 py-0.5 text-[10.5px] font-semibold text-[#a54c7c]">
                                    <Share2 className="h-3 w-3 shrink-0" />
                                    Instagram
                                  </span>
                                )}
                              </div>
                            )}
                            {(sp.startsAt || sp.endsAt) && (
                              <div className="inline-flex items-center gap-1.5 rounded-lg bg-[#f6f1fd] px-2 py-1 text-[10px] font-medium text-[#5e5776]">
                                <CalendarClock className="h-3 w-3 text-[#7c56c7]" />
                                {sp.startsAt ? toDateInputValue(sp.startsAt) : 'Any'} →{' '}
                                {sp.endsAt ? toDateInputValue(sp.endsAt) : 'No expiry'}
                              </div>
                            )}
                          </div>

                          <div className="mt-4 space-y-2 border-t border-[var(--lav-line)] pt-3">
                            <div className="flex flex-wrap items-center justify-between gap-2">
                              <div className="flex flex-wrap gap-1.5">
                                <PermissionGate capability="SPONSOR_MANAGE">
                                  <SecondaryButton
                                    type="button"
                                    onClick={() => openEditSponsorModal(sp)}
                                    className="h-8 rounded-[9px] px-2.5 py-1 text-[11px]"
                                  >
                                    <Edit3 className="h-3 w-3" />
                                    Edit
                                  </SecondaryButton>
                                  <label
                                    className={`inline-flex h-8 cursor-pointer items-center justify-center gap-1.5 rounded-[9px] border border-[#e7dff0] bg-white/90 px-2.5 py-1 text-[11px] font-bold text-[#493b5c] transition-colors hover:border-[#d7c6ed] hover:bg-[#f7f3fc] ${
                                      isLogoBusy ? 'pointer-events-none opacity-55' : ''
                                    }`}
                                  >
                                    {isLogoBusy ? (
                                      <Loader2 className="h-3 w-3 animate-spin" />
                                    ) : (
                                      <ImagePlus className="h-3 w-3" />
                                    )}
                                    <span>
                                      {activeUpload?.stage === 'uploading'
                                        ? 'Uploading…'
                                        : activeUpload?.stage === 'scanning'
                                          ? 'Scanning…'
                                          : activeUpload?.stage === 'attaching'
                                            ? 'Saving…'
                                            : sp.logoAssetId
                                              ? 'Change Logo'
                                              : 'Upload Logo'}
                                    </span>
                                    <input
                                      type="file"
                                      accept="image/png,image/jpeg"
                                      aria-label={
                                        sp.logoAssetId
                                          ? `Change logo for ${sp.brandName}`
                                          : `Select logo for ${sp.brandName}`
                                      }
                                      disabled={isLogoBusy}
                                      className="sr-only"
                                      onChange={(e) => {
                                        const file = e.target.files?.[0];
                                        e.target.value = '';
                                        if (file) {
                                          void runDirectLogoUpload(selectedEditionId, sp.id, file);
                                        }
                                      }}
                                    />
                                  </label>
                                </PermissionGate>
                                <PermissionGate capability="SPONSOR_PUBLISH">
                                  {sp.published ? (
                                    <SecondaryButton
                                      type="button"
                                      disabled={publishMutation.isPending}
                                      onClick={() =>
                                        publishMutation.mutate({
                                          sponsorId: sp.id,
                                          published: false,
                                        })
                                      }
                                      className="h-8 rounded-[9px] px-3 py-1 text-[11px]"
                                    >
                                      Unpublish
                                    </SecondaryButton>
                                  ) : (
                                    <PrimaryButton
                                      type="button"
                                      disabled={publishMutation.isPending}
                                      onClick={() =>
                                        publishMutation.mutate({
                                          sponsorId: sp.id,
                                          published: true,
                                        })
                                      }
                                      className="h-8 rounded-[9px] px-3 py-1 text-[11px]"
                                    >
                                      Publish
                                    </PrimaryButton>
                                  )}
                                </PermissionGate>
                              </div>
                            </div>

                            <div className="flex items-center justify-between gap-2">
                              <span className="text-[11px] font-medium text-[#958aa3]">
                                Order #{sp.displayOrder}
                              </span>
                              <PermissionGate capability="SPONSOR_MANAGE">
                                <div className="flex items-center gap-1">
                                  <button
                                    type="button"
                                    title="Move earlier"
                                    aria-label={`Move ${sp.brandName} earlier`}
                                    disabled={
                                      !canQuickReorder ||
                                      idx === 0 ||
                                      reorderSponsorsMutation.isPending
                                    }
                                    onClick={() => moveSponsor(idx, -1)}
                                    className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[#e7dff0] bg-white text-[#493b5c] hover:bg-[#f7f3fc] disabled:opacity-35"
                                  >
                                    <ArrowLeft className="h-3 w-3" />
                                  </button>
                                  <button
                                    type="button"
                                    title="Move later"
                                    aria-label={`Move ${sp.brandName} later`}
                                    disabled={
                                      !canQuickReorder ||
                                      idx === filteredSponsors.length - 1 ||
                                      reorderSponsorsMutation.isPending
                                    }
                                    onClick={() => moveSponsor(idx, 1)}
                                    className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[#e7dff0] bg-white text-[#493b5c] hover:bg-[#f7f3fc] disabled:opacity-35"
                                  >
                                    <ArrowRight className="h-3 w-3" />
                                  </button>
                                  <button
                                    type="button"
                                    title="Duplicate as draft"
                                    aria-label={`Duplicate ${sp.brandName}`}
                                    disabled={duplicateSponsorMutation.isPending}
                                    onClick={() => duplicateSponsorMutation.mutate(sp)}
                                    className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[#e7dff0] bg-white text-[#493b5c] hover:bg-[#f7f3fc] disabled:opacity-35"
                                  >
                                    <Copy className="h-3 w-3" />
                                  </button>
                                  <button
                                    type="button"
                                    title="Delete sponsor"
                                    aria-label={`Delete ${sp.brandName}`}
                                    onClick={() => setDeleteSponsorTarget(sp)}
                                    className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[#f0d5d8] bg-[#fff5f6] text-[#b5495b] hover:bg-[#ffe8ec]"
                                  >
                                    <Trash2 className="h-3 w-3" />
                                  </button>
                                </div>
                              </PermissionGate>
                            </div>
                          </div>
                        </GlassPanel>
                      );
                    })}
                  </div>
                )}
              </>
            )}

            {tab === 'tiers' && (
              <GlassPanel
                title="Sponsor Tiers"
                subtitle="Organize sponsors into display groups (Title Sponsor, Gold Partner, Category Partner). Tiers with assigned sponsors cannot be deleted until empty."
              >
                <div className="mb-3 flex justify-end">
                  <PermissionGate capability="SPONSOR_MANAGE">
                    <PrimaryButton type="button" onClick={openCreateTierModal}>
                      <Plus className="h-3.5 w-3.5" />
                      Add Tier
                    </PrimaryButton>
                  </PermissionGate>
                </div>
                {tiersQuery.isLoading ? (
                  <LoadingSkeleton className="h-36" />
                ) : discoveredTiers.length === 0 ? (
                  <EmptyState
                    title="No sponsor tiers yet"
                    description="Create tiers like Title Presenting Partner, Gold Partner, and Category Partner to group your sponsors cleanly."
                  />
                ) : (
                  <div className="divide-y divide-[var(--lav-line)]">
                    {discoveredTiers.map((tier) => (
                      <div
                        key={tier.id}
                        className="flex flex-wrap items-center justify-between gap-3 py-3.5"
                      >
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="font-bold text-[#211b2b]">{tier.name}</span>
                          <span className="rounded-full bg-[#f6f1fd] px-2.5 py-0.5 text-[10px] font-bold text-[#6f49b7]">
                            Order #{tier.displayOrder}
                          </span>
                          <span className="rounded-full bg-[#f7efdf] px-2.5 py-0.5 text-[10px] font-bold text-[#8a6e3f]">
                            {tier.sponsorCount ?? 0} sponsor
                            {(tier.sponsorCount ?? 0) === 1 ? '' : 's'}
                          </span>
                        </div>
                        <PermissionGate capability="SPONSOR_MANAGE">
                          <div className="flex items-center gap-1.5">
                            <SecondaryButton
                              type="button"
                              onClick={() => openEditTierModal(tier)}
                              className="h-8 rounded-[9px] px-2.5 py-1 text-[11px]"
                            >
                              <Edit3 className="h-3 w-3" />
                              Edit
                            </SecondaryButton>
                            <button
                              type="button"
                              aria-label={`Delete tier ${tier.name}`}
                              title={
                                (tier.sponsorCount ?? 0) > 0
                                  ? 'Reassign sponsors before deleting'
                                  : 'Delete tier'
                              }
                              onClick={() => setDeleteTierTarget(tier)}
                              className="inline-flex h-8 w-8 items-center justify-center rounded-[9px] border border-[#f0d5d8] bg-[#fff5f6] text-[#b5495b] hover:bg-[#ffe8ec]"
                            >
                              <Trash2 className="h-3.5 w-3.5" />
                            </button>
                          </div>
                        </PermissionGate>
                      </div>
                    ))}
                  </div>
                )}
              </GlassPanel>
            )}

            {tab === 'inquiries' && (
              <GlassPanel
                title="Incoming sponsor & partnership leads"
                subtitle="Submitted via public partner inquiry forms. Update status, delete spam, or convert a lead into a Sponsor draft."
              >
                <div className="mb-4 flex flex-wrap items-center gap-2">
                  <div className="relative">
                    <Search className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-[#8c849a]" />
                    <input
                      type="text"
                      value={leadSearch}
                      onChange={(e) => setLeadSearch(e.target.value)}
                      placeholder="Search leads…"
                      aria-label="Search partner inquiries"
                      className="h-9 w-52 rounded-[11px] border border-[#e7dff0] bg-white pr-7 pl-8 text-xs text-[#211b2b] placeholder:text-[#a49bb0] focus:border-[#7c56c7] focus:outline-none"
                    />
                  </div>
                  <StudioDropdown
                    ariaLabel="Filter leads by state"
                    value={leadFilterState}
                    onChange={(val) => setLeadFilterState(val)}
                    options={leadFilterOptions}
                    className="w-44"
                  />
                </div>

                {inquiriesQuery.isLoading ? (
                  <LoadingSkeleton className="h-44" />
                ) : inquiriesQuery.error ? (
                  <ErrorState
                    error={inquiriesQuery.error}
                    onRetry={() => void inquiriesQuery.refetch()}
                  />
                ) : filteredInquiries.length === 0 ? (
                  <EmptyState
                    title="No partner inquiries found"
                    description="Organization inquiries submitted from the website or mobile app will appear here."
                  />
                ) : (
                  <div className="divide-y divide-[var(--lav-line)]">
                    {filteredInquiries.map((lead) => (
                      <div
                        key={lead.id}
                        className="flex flex-col justify-between gap-3 py-4 first:pt-1 last:pb-1 sm:flex-row sm:items-center"
                      >
                        <div className="space-y-1 text-xs">
                          <div className="flex flex-wrap items-center gap-2">
                            <strong className="text-sm font-bold text-[#211b2b]">
                              {lead.organizationName}
                            </strong>
                            <StatusBadge status={lead.state} />
                            {lead.desiredTier && (
                              <span className="rounded-full bg-[#f1eaff] px-2.5 py-0.5 text-[10px] font-bold text-[#6e4da7]">
                                {lead.desiredTier}
                              </span>
                            )}
                          </div>
                          <p className="m-0 text-[#8c849a]">
                            {lead.contactPerson} · {lead.email} · {lead.phone}
                          </p>
                          <p className="m-0 text-[#493b5c]">{lead.message}</p>
                          {lead.internalNotes && (
                            <p className="m-0 text-[11px] font-medium text-[#8a6e3f]">
                              Notes: {lead.internalNotes}
                            </p>
                          )}
                        </div>
                        <div className="flex shrink-0 flex-col items-end gap-1.5">
                          <span className="text-[11px] text-[#8c849a] tabular-nums">
                            {formatIstDateTime(lead.createdAt)}
                          </span>
                          <div className="flex flex-wrap items-center gap-1.5">
                            <PermissionGate capability="SPONSOR_MANAGE">
                              <SecondaryButton
                                type="button"
                                onClick={() => convertLeadToSponsor(lead)}
                                className="h-8 rounded-[9px] px-2.5 py-1 text-[11px]"
                              >
                                <ArrowUpRight className="h-3 w-3" />
                                Convert
                              </SecondaryButton>
                            </PermissionGate>
                            <PermissionGate capability="PARTNER_LEAD_MANAGE">
                              <>
                                <SecondaryButton
                                  type="button"
                                  onClick={() => {
                                    setEditingLead(lead);
                                    setLeadState(lead.state);
                                    setLeadNotes(lead.internalNotes || '');
                                  }}
                                  className="h-8 rounded-[9px] px-3 py-1 text-[11px]"
                                >
                                  Update Lead
                                </SecondaryButton>
                                <button
                                  type="button"
                                  aria-label={`Delete inquiry from ${lead.organizationName}`}
                                  onClick={() => setDeleteLeadTarget(lead)}
                                  className="inline-flex h-8 w-8 items-center justify-center rounded-[9px] border border-[#f0d5d8] bg-[#fff5f6] text-[#b5495b] hover:bg-[#ffe8ec]"
                                >
                                  <Trash2 className="h-3.5 w-3.5" />
                                </button>
                              </>
                            </PermissionGate>
                          </div>
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </GlassPanel>
            )}

            {tab === 'preview' && (
              <GlassPanel
                title="Contestant app partner showcase preview"
                subtitle="Live preview of published sponsors rendered in the Miss Karnataka contestant showcase."
              >
                <div className="mx-auto max-w-md space-y-4 rounded-[28px] border-4 border-[#30253e] bg-[#211a2b] p-6 text-[#f6eff8] shadow-[0_24px_60px_rgba(33,26,43,0.28)]">
                  <div className="flex items-center justify-between border-b border-white/15 pb-3">
                    <div>
                      <p className="m-0 text-[9px] font-bold tracking-[0.18em] text-[#d9c0f7] uppercase">
                        {selectedEdition?.editionLabel || 'MISS KARNATAKA'}
                      </p>
                      <h3 className="m-0 mt-0.5 text-lg font-bold text-white">Official Partners</h3>
                    </div>
                    <Eye className="h-4 w-4 text-[#d9c0f7]" />
                  </div>

                  {publishedSponsors.length === 0 ? (
                    <p className="py-8 text-center text-xs text-[#b9aabd]">
                      Publish at least one sponsor to preview it inside the contestant app card.
                    </p>
                  ) : (
                    <div className="space-y-4">
                      {previewTitleSponsor && (
                        <div className="rounded-2xl border border-white/20 bg-gradient-to-br from-[#6d49c7] via-[#8362de] to-[#4fa4d8] p-4 text-white">
                          <span className="inline-flex items-center gap-1 rounded-full border border-white/30 bg-white/15 px-2.5 py-0.5 text-[8.5px] font-bold tracking-widest text-[#ffdf9e] uppercase">
                            <Sparkles className="h-2.5 w-2.5" />
                            {previewTitleSponsor.tier?.name || 'Title Presenting Partner'}
                          </span>
                          <div className="mt-3 flex items-center gap-3">
                            <PreviewLogoBox
                              logoAssetId={previewTitleSponsor.logoAssetId}
                              brandName={previewTitleSponsor.brandName}
                              sizeClassName="h-12 w-12"
                              fallbackClassName="bg-white"
                              textClassName="text-sm text-[#2e2168]"
                            />
                            <div>
                              <p className="m-0 text-base font-bold text-white">
                                {previewTitleSponsor.brandName}
                              </p>
                              {previewTitleSponsor.description && (
                                <p className="mt-0.5 mb-0 text-[11px] text-white/85">
                                  {previewTitleSponsor.description}
                                </p>
                              )}
                            </div>
                          </div>
                        </div>
                      )}

                      {previewGold.length > 0 && (
                        <div>
                          <p className="m-0 mb-2 text-[9px] font-bold tracking-[0.16em] text-[#c7b8db] uppercase">
                            GOLD PARTNERS
                          </p>
                          <div className="flex gap-2.5 overflow-x-auto pb-1">
                            {previewGold.map((sp) => (
                              <div
                                key={sp.id}
                                className="w-36 shrink-0 rounded-2xl border border-white/15 bg-white/10 p-3"
                              >
                                <PreviewLogoBox
                                  logoAssetId={sp.logoAssetId}
                                  brandName={sp.brandName}
                                  sizeClassName="h-9 w-9"
                                  fallbackClassName="bg-gradient-to-br from-[#ffd37a] to-[#e8a23c]"
                                  textClassName="text-xs text-white"
                                />
                                <p className="m-0 mt-2 truncate text-xs font-bold text-white">
                                  {sp.brandName}
                                </p>
                                <p className="m-0 truncate text-[10px] text-[#d5cbe0]">
                                  {sp.description || 'Official Partner'}
                                </p>
                              </div>
                            ))}
                          </div>
                        </div>
                      )}

                      {previewOthers.length > 0 && (
                        <div>
                          <p className="m-0 mb-2 text-[9px] font-bold tracking-[0.16em] text-[#c7b8db] uppercase">
                            PARTNERS
                          </p>
                          <div className="flex gap-2.5 overflow-x-auto pb-1">
                            {previewOthers.map((sp) => (
                              <div
                                key={sp.id}
                                className="w-32 shrink-0 rounded-2xl border border-white/15 bg-white/10 p-3"
                              >
                                <PreviewLogoBox
                                  logoAssetId={sp.logoAssetId}
                                  brandName={sp.brandName}
                                  sizeClassName="h-8 w-8"
                                  fallbackClassName="bg-gradient-to-br from-[#b79dff] to-[#7c5cff]"
                                  textClassName="text-[10px] text-white"
                                />
                                <p className="m-0 mt-2 truncate text-xs font-bold text-white">
                                  {sp.brandName}
                                </p>
                                <p className="m-0 truncate text-[10px] text-[#d5cbe0]">
                                  {sp.tier?.name || 'Partner'}
                                </p>
                              </div>
                            ))}
                          </div>
                        </div>
                      )}
                    </div>
                  )}
                </div>
              </GlassPanel>
            )}
          </div>
        )}
      </div>

      {/* Create / Edit Tier Modal */}
      <ModalDialog
        open={tierModalOpen}
        onClose={() => {
          setTierModalOpen(false);
          setEditingTier(null);
        }}
        title={editingTier ? 'Edit Sponsor Tier' : 'Create Sponsor Tier'}
        eyebrow="SPONSOR_MANAGE"
      >
        <form
          onSubmit={tierForm.handleSubmit((v) => saveTierMutation.mutate(v))}
          className="space-y-4"
        >
          <FormField
            label="Tier name"
            htmlFor="tier-name"
            error={tierForm.formState.errors.name?.message}
            required
          >
            <TextInput id="tier-name" placeholder="Title Sponsor" {...tierForm.register('name')} />
          </FormField>
          <FormField label="Display order" htmlFor="tier-order" required>
            <TextInput id="tier-order" type="number" {...tierForm.register('displayOrder')} />
          </FormField>
          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => {
                setTierModalOpen(false);
                setEditingTier(null);
              }}
            >
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={saveTierMutation.isPending}>
              {saveTierMutation.isPending
                ? 'Saving…'
                : editingTier
                  ? 'Save Tier'
                  : 'Create Tier'}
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
        maxWidthClass="max-w-2xl"
      >
        <div className="grid gap-5 md:grid-cols-[minmax(0,1fr)_210px]">
          <form
            onSubmit={sponsorForm.handleSubmit((v) => saveSponsorMutation.mutate(v))}
            className="space-y-4"
          >
            {discoveredTiers.length > 0 && (
              <FormField label="Sponsor tier" htmlFor="sp-tier-select">
                <StudioDropdown
                  id="sp-tier-select"
                  ariaLabel="Sponsor tier"
                  value={sponsorForm.watch('tierId') || '__new__'}
                  onChange={(val) => {
                    sponsorForm.setValue('tierId', val);
                    if (val !== '__new__') {
                      sponsorForm.setValue('tierName', '');
                    }
                  }}
                  options={modalTierOptions}
                />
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
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
              <FormField label="Display order" htmlFor="sp-order">
                <TextInput id="sp-order" type="number" {...sponsorForm.register('displayOrder')} />
              </FormField>
              <FormField label="Start date (optional)" htmlFor="sp-start">
                <TextInput id="sp-start" type="date" {...sponsorForm.register('startsAt')} />
              </FormField>
              <FormField label="End date (optional)" htmlFor="sp-end">
                <TextInput id="sp-end" type="date" {...sponsorForm.register('endsAt')} />
              </FormField>
            </div>
            {(sponsorForm.watch('startsAt') || sponsorForm.watch('endsAt')) && (
              <div className="flex justify-end">
                <button
                  type="button"
                  onClick={() => {
                    sponsorForm.setValue('startsAt', '');
                    sponsorForm.setValue('endsAt', '');
                  }}
                  className="text-[11px] font-semibold text-[#6f49b7] hover:underline"
                >
                  Clear schedule window (always visible)
                </button>
              </div>
            )}

            <FormField
              label={
                editingSponsor
                  ? 'Sponsor logo (uploads & saves directly)'
                  : 'Sponsor logo (optional)'
              }
              htmlFor="sp-modal-logo"
              hint="JPEG or PNG up to 10 MB. Automatically uploads, runs security validation, and updates the sponsor card."
            >
              <div className="flex flex-wrap items-center gap-2.5">
                <label
                  htmlFor="sp-modal-logo"
                  className="inline-flex h-9 cursor-pointer items-center gap-1.5 rounded-[11px] border border-[#e7dff0] bg-[#faf7fd] px-3.5 text-xs font-bold text-[#493b5c] transition-colors hover:border-[#d7c6ed] hover:bg-[#f2ebfc]"
                >
                  <UploadCloud className="h-3.5 w-3.5 text-[#6f49b7]" />
                  <span>
                    {editingSponsor
                      ? editingSponsor.logoAssetId
                        ? 'Change Logo File'
                        : 'Choose Logo File'
                      : pendingModalLogoFile
                        ? pendingModalLogoFile.name
                        : 'Choose Logo File'}
                  </span>
                  <input
                    id="sp-modal-logo"
                    type="file"
                    accept="image/png,image/jpeg"
                    className="sr-only"
                    onChange={(e) => {
                      const file = e.target.files?.[0] ?? null;
                      e.target.value = '';
                      if (!file) return;
                      if (editingSponsor && selectedEditionId) {
                        void runDirectLogoUpload(selectedEditionId, editingSponsor.id, file);
                      } else {
                        setPendingModalLogoFile(file);
                      }
                    }}
                  />
                </label>
                {!editingSponsor && pendingModalLogoFile && (
                  <button
                    type="button"
                    onClick={() => setPendingModalLogoFile(null)}
                    className="text-[11px] font-semibold text-[#8c849a] hover:text-[#211b2b]"
                  >
                    Clear
                  </button>
                )}
                {editingSponsor && cardLogoUploads[editingSponsor.id] && (
                  <span className="text-[11px] font-semibold text-[#6f49b7]">
                    {cardLogoUploads[editingSponsor.id].stage === 'uploading'
                      ? 'Uploading…'
                      : cardLogoUploads[editingSponsor.id].stage === 'scanning'
                        ? 'Scanning…'
                        : cardLogoUploads[editingSponsor.id].stage === 'attaching'
                          ? 'Saving…'
                          : cardLogoUploads[editingSponsor.id].error}
                  </span>
                )}
              </div>
            </FormField>

            <FormActions>
              <SecondaryButton
                type="button"
                onClick={() => {
                  setSponsorModalOpen(false);
                  setEditingSponsor(null);
                  setPendingModalLogoFile(null);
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

          {/* Live Smart Card Preview */}
          <div className="hidden rounded-2xl border border-[#e7dff0] bg-[#f7f4fc] p-3.5 md:block">
            <p className="m-0 mb-2.5 text-[9px] font-extrabold tracking-[0.14em] text-[#6f49b7] uppercase">
              Live Card Preview
            </p>
            {(() => {
              const selectedTierId = sponsorForm.watch('tierId');
              const tierLabel =
                discoveredTiers.find((t) => t.id === selectedTierId)?.name ||
                sponsorForm.watch('tierName') ||
                'Partner';
              const brandLabel = sponsorForm.watch('brandName') || 'Brand Name';
              const descLabel = sponsorForm.watch('description') || 'Official Partner';
              const isTitle =
                tierLabel.toLowerCase().includes('title') ||
                tierLabel.toLowerCase().includes('presenting');
              const isGold = tierLabel.toLowerCase().includes('gold');
              if (isTitle) {
                return (
                  <div className="rounded-2xl bg-gradient-to-br from-[#6d49c7] via-[#8362de] to-[#4fa4d8] p-3.5 text-white shadow-md">
                    <span className="inline-flex items-center gap-1 rounded-full border border-white/30 bg-white/20 px-2 py-0.5 text-[7.5px] font-bold tracking-[0.12em] text-[#ffdf9e] uppercase">
                      {tierLabel}
                    </span>
                    <div className="mt-2.5 flex items-center gap-2.5">
                      <PreviewLogoBox
                        logoAssetId={editingSponsor?.logoAssetId}
                        brandName={brandLabel}
                        sizeClassName="h-10 w-10"
                        fallbackClassName="bg-white"
                        textClassName="text-xs text-[#2e2168]"
                      />
                      <div className="min-w-0">
                        <p className="m-0 truncate text-base font-bold">{brandLabel}</p>
                        <p className="m-0 truncate text-[9.5px] text-white/85">{descLabel}</p>
                      </div>
                    </div>
                  </div>
                );
              }
              return (
                <div className="rounded-2xl border border-white bg-white p-3.5 shadow-sm">
                  <div className="flex items-start justify-between">
                    <PreviewLogoBox
                      logoAssetId={editingSponsor?.logoAssetId}
                      brandName={brandLabel}
                      sizeClassName="h-10 w-10"
                      fallbackClassName={
                        isGold
                          ? 'bg-gradient-to-br from-[#ffd37a] to-[#e8a23c]'
                          : 'bg-gradient-to-br from-[#b79dff] to-[#7c5cff]'
                      }
                      textClassName="text-xs text-white"
                    />
                    <span
                      className={`rounded-full px-1.5 py-0.5 text-[7.5px] font-bold uppercase ${
                        isGold
                          ? 'bg-[#fff1d4] text-[#9a6210]'
                          : 'bg-[#eee9ff] text-[#2e2168]'
                      }`}
                    >
                      {isGold ? 'GOLD' : tierLabel.slice(0, 10)}
                    </span>
                  </div>
                  <p className="m-0 mt-2.5 truncate text-xs font-bold text-[#1a1730]">
                    {brandLabel}
                  </p>
                  <p className="m-0 mt-0.5 line-clamp-2 text-[9.5px] text-[#8a84a6]">
                    {descLabel}
                  </p>
                </div>
              );
            })()}
          </div>
        </div>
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
            <StudioDropdown
              id="lead-state"
              ariaLabel="Lead status"
              value={leadState}
              onChange={(val) => setLeadState(val as PartnerInquiryRecord['state'])}
              options={LEAD_STATE_OPTIONS}
            />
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

      {/* Confirmation Dialogs */}
      <ConfirmDialog
        open={Boolean(deleteSponsorTarget)}
        title="Delete sponsor?"
        description={
          deleteSponsorTarget
            ? `Permanently delete "${deleteSponsorTarget.brandName}"? This removes it from the mobile app immediately.`
            : ''
        }
        confirmLabel="Delete Sponsor"
        destructive
        loading={deleteSponsorMutation.isPending}
        onClose={() => setDeleteSponsorTarget(null)}
        onConfirm={() => {
          if (deleteSponsorTarget) deleteSponsorMutation.mutate(deleteSponsorTarget.id);
        }}
      />

      <ConfirmDialog
        open={Boolean(removeLogoTarget)}
        title="Remove sponsor logo?"
        description={
          removeLogoTarget
            ? `Detach the logo from "${removeLogoTarget.brandName}"? The app will display a monogram orb instead.`
            : ''
        }
        confirmLabel="Remove Logo"
        destructive
        loading={removeLogoMutation.isPending}
        onClose={() => setRemoveLogoTarget(null)}
        onConfirm={() => {
          if (removeLogoTarget) removeLogoMutation.mutate(removeLogoTarget.id);
        }}
      />

      <ConfirmDialog
        open={Boolean(deleteTierTarget)}
        title="Delete sponsor tier?"
        description={
          deleteTierTarget
            ? (deleteTierTarget.sponsorCount ?? 0) > 0
              ? `"${deleteTierTarget.name}" still has ${deleteTierTarget.sponsorCount} sponsor(s). Move or delete those sponsors first.`
              : `Delete tier "${deleteTierTarget.name}"?`
            : ''
        }
        confirmLabel="Delete Tier"
        destructive
        loading={deleteTierMutation.isPending}
        onClose={() => setDeleteTierTarget(null)}
        onConfirm={() => {
          if (deleteTierTarget) deleteTierMutation.mutate(deleteTierTarget.id);
        }}
      />

      <ConfirmDialog
        open={Boolean(deleteLeadTarget)}
        title="Delete partner inquiry?"
        description={
          deleteLeadTarget
            ? `Remove the inquiry from "${deleteLeadTarget.organizationName}" (${deleteLeadTarget.contactPerson})?`
            : ''
        }
        confirmLabel="Delete Inquiry"
        destructive
        loading={deleteLeadMutation.isPending}
        onClose={() => setDeleteLeadTarget(null)}
        onConfirm={() => {
          if (deleteLeadTarget) deleteLeadMutation.mutate(deleteLeadTarget.id);
        }}
      />
    </OrganizerAppShell>
  );
}
