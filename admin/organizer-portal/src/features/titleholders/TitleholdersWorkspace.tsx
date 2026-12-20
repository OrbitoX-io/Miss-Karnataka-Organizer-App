'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useAuth } from '../../providers/auth-provider';
import {
  AlertTriangle,
  ArrowLeft,
  ArrowRight,
  CalendarArrowUp,
  CheckCircle2,
  Copy,
  Crown,
  Edit3,
  Eye,
  EyeOff,
  Handshake,
  ImageOff,
  ImagePlus,
  Plus,
  RefreshCw,
  RotateCcw,
  Search,
  Sparkles,
  Trash2,
  UploadCloud,
  X,
} from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { getApiBaseUrl } from '../../services/api/api-client';
import { titleholdersService } from '../../services/titleholders.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { WinnerRecord } from '../../services/api/types';
import { MetricCard, PanelCard } from '../../components/cards/Cards';
import { ConfirmDialog, ModalDialog } from '../../components/dialogs/ConfirmDialog';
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

const OFFICIAL_LEGACY_TITLEHOLDERS = [
  {
    fullName: 'Sarah Jane Dias',
    title: 'Femina Miss India World 2007',
    placement: 1,
    bio: 'Crowned Femina Miss India World 2007 and represented India at Miss World 2007.',
    published: true,
  },
  {
    fullName: 'Sini Shetty',
    title: 'Femina Miss India World 2022',
    placement: 2,
    bio: 'Crowned Femina Miss India World 2022 and represented India at the 71st Miss World pageant.',
    published: true,
  },
  {
    fullName: 'Megan Edward',
    title: 'Femina Miss India Karnataka 2023',
    placement: 3,
    bio: 'Crowned Femina Miss India Karnataka 2023.',
    published: true,
  },
  {
    fullName: 'Apeksha Shetty',
    title: 'Femina Miss India Karnataka 2024',
    placement: 4,
    bio: 'Crowned Femina Miss India Karnataka 2024.',
    published: true,
  },
  {
    fullName: 'Khushi Ramesh Kalakeri',
    title: 'Femina Miss India Karnataka 2026',
    placement: 5,
    bio: 'Represented the state as Femina Miss India Karnataka 2026 at the 61st Femina Miss India national finals.',
    published: true,
  },
] as const;

const OFFICIAL_LEGACY_PORTRAIT_ASSETS: Readonly<Record<string, string>> = {
  'Sarah Jane Dias': '3c043fb0-c804-46f7-8fbe-18af943fb449',
  'Sini Shetty': 'd81d3a66-c393-4ccc-ab2c-7187e0f81699',
  'Megan Edward': '578ded1e-4d39-43fd-a9af-0bd5a59d8f08',
  'Apeksha Shetty': '7891c401-5bdb-47b9-924c-8eb932e9b27e',
  'Khushi Ramesh Kalakeri': '90363d0b-cd98-4c6a-b772-18fa86870bdc',
};

function getOfficialLegacyPortraitAssetId(fullName: string): string | undefined {
  return OFFICIAL_LEGACY_PORTRAIT_ASSETS[fullName];
}

function getWinnerYear(title: string, fallback?: string): string {
  return title.match(/\b(19|20)\d{2}\b/)?.[0] ?? fallback ?? '';
}

function findLatestStateWinnerYear(winners: WinnerRecord[]): number | null {
  let maxYear: number | null = null;
  for (const w of winners) {
    const lower = w.title.toLowerCase();
    if (lower.includes('world') || lower.includes('national')) continue;
    const yr = Number(getWinnerYear(w.title));
    if (Number.isFinite(yr) && yr > 0 && (maxYear === null || yr > maxYear)) {
      maxYear = yr;
    }
  }
  return maxYear;
}

function getWinnerCrownBadge(
  title: string,
  latestStateYear: number | null,
): { label: string; national: boolean } | null {
  const lower = title.toLowerCase();
  if (lower.includes('world') || lower.includes('national')) {
    return { label: 'National Crown', national: true };
  }
  const yr = Number(getWinnerYear(title));
  if (latestStateYear !== null && Number.isFinite(yr) && yr === latestStateYear) {
    return { label: 'Crowned', national: false };
  }
  return null;
}

const winnerSchema = z.object({
  title: z.string().trim().min(2, 'Title is required (min 2 characters)').max(120),
  fullName: z.string().trim().min(2, 'Full name is required (min 2 characters)').max(120),
  placement: z.coerce.number().int().min(1, 'Placement must be 1 or greater').max(100),
  bio: z.string().max(1000).optional(),
  published: z.boolean().optional(),
});

type WinnerFormValues = z.infer<typeof winnerSchema>;
type SortMode = 'placement' | 'year_desc' | 'year_asc' | 'name';

function WinnerPortraitPreview({
  eventId,
  publicAssetId,
  fullName,
  placement,
  validationState,
  assetPublished = false,
  className = 'h-44',
}: {
  eventId: string;
  publicAssetId?: string | null;
  fullName: string;
  placement: number;
  validationState?: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  assetPublished?: boolean;
  className?: string;
}) {
  const [objectUrl, setObjectUrl] = useState<string | null>(null);
  const [loadError, setLoadError] = useState(false);
  const legacyPortraitAssetId = getOfficialLegacyPortraitAssetId(fullName);
  const resolvedAssetId = publicAssetId ?? legacyPortraitAssetId;
  const usingLegacyPortrait = !publicAssetId && Boolean(legacyPortraitAssetId);
  const publicMediaUrl =
    (assetPublished || usingLegacyPortrait) && resolvedAssetId
      ? `${getApiBaseUrl()}/public/media/${resolvedAssetId}/content`
      : null;

  useEffect(() => {
    if (assetPublished || usingLegacyPortrait) {
      setLoadError(false);
      setObjectUrl((prev) => {
        if (prev) URL.revokeObjectURL(prev);
        return null;
      });
      return;
    }

    if (!resolvedAssetId || (validationState && validationState !== 'PASSED')) {
      setObjectUrl((prev) => {
        if (prev) URL.revokeObjectURL(prev);
        return null;
      });
      return;
    }

    let cancelled = false;
    let localUrl: string | null = null;
    setLoadError(false);

    titleholdersService
      .getWinnerMediaPreview(eventId, resolvedAssetId)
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
    };
  }, [assetPublished, eventId, resolvedAssetId, usingLegacyPortrait, validationState]);

  const rankLabel = String(placement).padStart(2, '0');
  const imageSrc = publicMediaUrl ?? objectUrl;
  const initials = fullName
    .trim()
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((w) => w[0]?.toUpperCase() ?? '')
    .join('');

  if (validationState === 'FAILED') {
    return (
      <div
        className={`flex ${className} items-center justify-center rounded-2xl border border-[#E6B8B8] bg-[#FDF2F2] px-4 text-center text-xs font-medium text-[#9A3434]`}
      >
        Portrait failed security validation. Upload a clean JPEG or PNG image.
      </div>
    );
  }

  if (publicAssetId && validationState && validationState !== 'PASSED') {
    return (
      <div
        className={`flex ${className} items-center justify-center rounded-2xl border border-dashed border-[#D8CBE0] bg-[#FAF7FB] px-4 text-center text-xs text-[var(--muted)]`}
      >
        Portrait {validationState.toLowerCase()} — security scan usually completes in 5–15 seconds.
      </div>
    );
  }

  if (!resolvedAssetId || loadError || !imageSrc) {
    return (
      <div
        className={`relative flex ${className} flex-col items-center justify-center overflow-hidden rounded-2xl bg-gradient-to-br from-[#2E2168] via-[#4C398F] to-[#7C5CFF] text-white`}
      >
        <span className="font-editorial text-4xl font-semibold text-[#FFD37A]">
          {initials || 'MK'}
        </span>
        <span className="mt-1 rounded-full bg-white/15 px-2.5 py-0.5 text-[10px] font-bold tracking-wider uppercase">
          #{rankLabel}
        </span>
      </div>
    );
  }

  return (
    <div
      className={`relative ${className} overflow-hidden rounded-2xl border border-[var(--line)] bg-[#1A1730]`}
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={imageSrc}
        alt={`${fullName} portrait`}
        onError={() => setLoadError(true)}
        className="h-full w-full object-cover object-top"
      />
    </div>
  );
}

export function TitleholdersWorkspace() {
  const { selectedEdition, selectedEditionId } = useEdition();
  const { hasCapability } = useAuth();
  const { notify } = useToast();
  const queryClient = useQueryClient();
  const autoSeededEditionIds = useRef(new Set<string>());

  const [tab, setTab] = useState<'all' | 'published' | 'drafts' | 'missing_photo' | 'preview'>(
    'all',
  );
  const [search, setSearch] = useState('');
  const [sortMode, setSortMode] = useState<SortMode>('year_desc');
  const [selectedLegacyWinnerName, setSelectedLegacyWinnerName] = useState('');
  const [activePreviewYearId, setActivePreviewYearId] = useState<string | null>(null);
  const [modalOpen, setModalOpen] = useState(false);
  const [editingWinner, setEditingWinner] = useState<WinnerRecord | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<WinnerRecord | null>(null);
  const [lastDeleted, setLastDeleted] = useState<WinnerRecord | null>(null);
  const [addAnotherMode, setAddAnotherMode] = useState(false);
  const [removePhotoTarget, setRemovePhotoTarget] = useState<WinnerRecord | null>(null);
  const [photoTarget, setPhotoTarget] = useState<WinnerRecord | null>(null);
  const [selectedFile, setSelectedFile] = useState<File | null>(null);
  const [fileError, setFileError] = useState<string | null>(null);
  const [checkingScan, setCheckingScan] = useState(false);
  const [autoAttachOnPass, setAutoAttachOnPass] = useState(true);
  const autoAttachedAssetRef = useRef<string | null>(null);
  const [uploadedAsset, setUploadedAsset] = useState<{
    publicAssetId: string;
    validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  } | null>(null);

  const winnersQuery = useQuery({
    queryKey: ['admin', 'winners', selectedEditionId],
    queryFn: () => titleholdersService.listWinners(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
    refetchInterval: (query) => {
      const hasValidating = query.state.data?.items?.some(
        (w) =>
          w.photoAsset?.validationState === 'QUARANTINED' ||
          w.photoAsset?.validationState === 'VALIDATING',
      );
      return hasValidating ? 3000 : false;
    },
  });

  const form = useForm<WinnerFormValues>({
    resolver: zodResolver(winnerSchema),
    defaultValues: {
      title: 'Miss Karnataka 2026',
      fullName: '',
      placement: 1,
      bio: '',
      published: true,
    },
  });

  const invalidateWinners = () =>
    Promise.all([
      queryClient.invalidateQueries({ queryKey: ['admin', 'winners', selectedEditionId] }),
      queryClient.invalidateQueries({ queryKey: ['public', 'winners', selectedEditionId] }),
    ]);

  const saveMutation = useMutation({
    mutationFn: (v: WinnerFormValues) => {
      if (editingWinner) {
        return titleholdersService.updateWinner(selectedEditionId!, editingWinner.id, {
          title: v.title,
          fullName: v.fullName,
          placement: v.placement,
          bio: v.bio?.trim() ?? '',
          published: Boolean(v.published),
        });
      }
      return titleholdersService.createWinner(selectedEditionId!, {
        title: v.title,
        fullName: v.fullName,
        placement: v.placement,
        bio: v.bio?.trim() || undefined,
        published: Boolean(v.published),
      });
    },
    onSuccess: async (saved) => {
      await invalidateWinners();
      setSelectedLegacyWinnerName('');
      if (!editingWinner && addAnotherMode) {
        const nextPlacement = Math.max(
          saved.placement + 1,
          ...allWinners.map((w) => w.placement + 1),
        );
        form.reset({
          title: saved.title,
          fullName: '',
          placement: nextPlacement,
          bio: '',
          published: saved.published,
        });
        setAddAnotherMode(false);
        notify({
          title: `Added "${saved.fullName}" — ready for next`,
          description: `Placement auto-set to #${String(nextPlacement).padStart(2, '0')}.`,
          tone: 'success',
        });
        return;
      }
      setAddAnotherMode(false);
      setModalOpen(false);
      setEditingWinner(null);
      form.reset();
      notify({
        title: editingWinner
          ? `Titleholder "${saved.fullName}" updated`
          : `Titleholder "${saved.fullName}" added`,
        tone: 'success',
      });
    },
    onError: (err) => {
      setAddAnotherMode(false);
      notify({
        title: editingWinner ? 'Failed to update titleholder' : 'Failed to add titleholder',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const duplicateMutation = useMutation({
    mutationFn: (w: WinnerRecord) => {
      const maxPlacement =
        (winnersQuery.data?.items ?? []).reduce((m, item) => Math.max(m, item.placement), 0) + 1;
      return titleholdersService.createWinner(selectedEditionId!, {
        title: w.title,
        fullName: `${w.fullName} (Copy)`,
        placement: maxPlacement,
        bio: w.bio ?? undefined,
        published: false,
      });
    },
    onSuccess: async (cloned) => {
      await invalidateWinners();
      notify({
        title: `Cloned as draft: "${cloned.fullName}"`,
        description: 'Open Edit to customize details or upload a portrait.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Failed to duplicate',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const publishMutation = useMutation({
    mutationFn: ({ winnerId, published }: { winnerId: string; published: boolean }) =>
      titleholdersService.publishWinner(selectedEditionId!, winnerId, published),
    onSuccess: async (updated) => {
      await invalidateWinners();
      notify({
        title: updated.published
          ? `"${updated.fullName}" published to app`
          : `"${updated.fullName}" moved to drafts`,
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

  const reorderMutation = useMutation({
    mutationFn: (orderedIds: string[]) =>
      titleholdersService.reorderWinners(selectedEditionId!, orderedIds),
    onSuccess: async () => {
      await invalidateWinners();
      notify({ title: 'Titleholders order updated', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Reorder failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const deleteMutation = useMutation({
    mutationFn: (winner: WinnerRecord) =>
      titleholdersService.deleteWinner(selectedEditionId!, winner.id).then(() => winner),
    onSuccess: async (deletedWinner) => {
      await invalidateWinners();
      setDeleteTarget(null);
      setLastDeleted(deletedWinner);
      notify({
        title: `Deleted "${deletedWinner.fullName}"`,
        description: 'You can restore this entry from the Undo banner.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Delete failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const restoreMutation = useMutation({
    mutationFn: (winner: WinnerRecord) =>
      titleholdersService.createWinner(selectedEditionId!, {
        title: winner.title,
        fullName: winner.fullName,
        placement: winner.placement,
        bio: winner.bio ?? undefined,
        photoAssetId: winner.photoAssetId ?? undefined,
        published: winner.published,
      }),
    onSuccess: async (restored) => {
      await invalidateWinners();
      setLastDeleted(null);
      notify({
        title: `Restored "${restored.fullName}"`,
        description: 'Titleholder, portrait, and publish state were recovered.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Failed to restore titleholder',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  useEffect(() => {
    if (!lastDeleted) return;
    const timer = window.setTimeout(() => setLastDeleted(null), 12000);
    return () => window.clearTimeout(timer);
  }, [lastDeleted]);

  const removePhotoMutation = useMutation({
    mutationFn: (winnerId: string) =>
      titleholdersService.updateWinner(selectedEditionId!, winnerId, { photoAssetId: null }),
    onSuccess: async () => {
      await invalidateWinners();
      setRemovePhotoTarget(null);
      notify({ title: 'Portrait removed', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Failed to remove portrait',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const uploadPhotoMutation = useMutation({
    mutationFn: async ({ winner, file }: { winner: WinnerRecord; file: File }) => {
      const normalizedMime = file.type === 'image/jpg' ? 'image/jpeg' : file.type;
      if (normalizedMime !== 'image/jpeg' && normalizedMime !== 'image/png') {
        throw new Error('Only JPEG and PNG portrait images are allowed.');
      }
      const session = await titleholdersService.createPhotoUploadSession(selectedEditionId!, {
        declaredMimeType: normalizedMime,
        expectedBytes: file.size,
        winnerId: winner.id,
      });
      await titleholdersService.uploadPhotoContent(selectedEditionId!, session.sessionId, file);
      return titleholdersService.completePhotoUpload(selectedEditionId!, session.sessionId);
    },
    onSuccess: (res) => {
      setUploadedAsset({
        publicAssetId: res.publicAssetId,
        validationState: res.validationState,
      });
      notify({
        title: 'Portrait uploaded to quarantine',
        description: 'Security scan queued. Attach once status is PASSED.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Portrait upload failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const attachPhotoMutation = useMutation({
    mutationFn: ({ winnerId, photoAssetId }: { winnerId: string; photoAssetId: string }) =>
      titleholdersService.updateWinner(selectedEditionId!, winnerId, { photoAssetId }),
    onSuccess: async () => {
      await invalidateWinners();
      setPhotoTarget(null);
      setSelectedFile(null);
      setUploadedAsset(null);
      notify({ title: 'Portrait attached to titleholder', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Unable to attach portrait',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  useEffect(() => {
    setActivePreviewYearId(null);
    setLastDeleted(null);
  }, [selectedEditionId]);

  const checkScanStatus = async () => {
    if (!selectedEditionId || !uploadedAsset || !photoTarget) return;
    setCheckingScan(true);
    try {
      await titleholdersService.getWinnerMediaPreview(
        selectedEditionId,
        uploadedAsset.publicAssetId,
      );
      setUploadedAsset((prev) => (prev ? { ...prev, validationState: 'PASSED' } : null));
      await invalidateWinners();
      if (autoAttachOnPass && autoAttachedAssetRef.current !== uploadedAsset.publicAssetId) {
        autoAttachedAssetRef.current = uploadedAsset.publicAssetId;
        attachPhotoMutation.mutate({
          winnerId: photoTarget.id,
          photoAssetId: uploadedAsset.publicAssetId,
        });
      } else {
        notify({
          title: 'Portrait passed security scan',
          description: 'Click "Attach Portrait" to link it to this titleholder.',
          tone: 'success',
        });
      }
    } catch (err) {
      const message = getErrorMessage(err, '');
      if (/failed|rejected/i.test(message)) {
        setUploadedAsset((prev) => (prev ? { ...prev, validationState: 'FAILED' } : null));
        notify({
          title: 'Portrait scan failed',
          description: message || 'Upload a clean JPEG or PNG portrait.',
          tone: 'error',
        });
      } else {
        notify({
          title: 'Still scanning portrait',
          description: 'Validation is in progress. Please wait a few seconds and check again.',
          tone: 'info',
        });
      }
    } finally {
      setCheckingScan(false);
    }
  };

  useEffect(() => {
    if (!photoTarget || !selectedEditionId || !uploadedAsset) return;
    if (uploadedAsset.validationState === 'PASSED' || uploadedAsset.validationState === 'FAILED') {
      return;
    }

    let cancelled = false;
    let attempts = 0;

    const pollScan = async () => {
      attempts += 1;
      try {
        await titleholdersService.getWinnerMediaPreview(
          selectedEditionId,
          uploadedAsset.publicAssetId,
        );
        if (!cancelled) {
          setUploadedAsset((prev) => (prev ? { ...prev, validationState: 'PASSED' } : null));
          await invalidateWinners();
          if (autoAttachOnPass && autoAttachedAssetRef.current !== uploadedAsset.publicAssetId) {
            autoAttachedAssetRef.current = uploadedAsset.publicAssetId;
            attachPhotoMutation.mutate({
              winnerId: photoTarget.id,
              photoAssetId: uploadedAsset.publicAssetId,
            });
          }
        }
      } catch (err) {
        const message = getErrorMessage(err, '');
        if (!cancelled && /failed|rejected/i.test(message)) {
          setUploadedAsset((prev) => (prev ? { ...prev, validationState: 'FAILED' } : null));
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
  }, [photoTarget, selectedEditionId, uploadedAsset, autoAttachOnPass]);

  const seedLegacyMutation = useMutation({
    mutationFn: async () => {
      if (!selectedEditionId) return 0;
      const existingNames = new Set(
        (winnersQuery.data?.items ?? []).map((w) => w.fullName.trim().toLowerCase()),
      );
      const toCreate = OFFICIAL_LEGACY_TITLEHOLDERS.filter(
        (entry) => !existingNames.has(entry.fullName.toLowerCase()),
      );
      for (const entry of toCreate) {
        await titleholdersService.createWinner(selectedEditionId, entry);
      }
      return toCreate.length;
    },
    onSuccess: async (count) => {
      await invalidateWinners();
      notify({
        title:
          count > 0
            ? `Added ${count} official titleholder${count === 1 ? '' : 's'}`
            : 'All official titleholders already exist',
        tone: count > 0 ? 'success' : 'info',
      });
    },
    onError: (err) =>
      notify({
        title: 'Failed to load official roster',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  useEffect(() => {
    const existingWinners = winnersQuery.data?.items;
    if (
      !selectedEditionId ||
      !winnersQuery.isSuccess ||
      !existingWinners ||
      existingWinners.length > 0 ||
      !hasCapability('CONTENT_MANAGE') ||
      autoSeededEditionIds.current.has(selectedEditionId)
    ) {
      return;
    }

    autoSeededEditionIds.current.add(selectedEditionId);
    seedLegacyMutation.mutate();
  }, [
    hasCapability,
    seedLegacyMutation,
    selectedEditionId,
    winnersQuery.data?.items,
    winnersQuery.isSuccess,
  ]);

  const allWinners = winnersQuery.data?.items ?? [];
  const publishedWinners = useMemo(
    () => allWinners.filter((w) => w.published),
    [allWinners],
  );
  const draftWinners = useMemo(() => allWinners.filter((w) => !w.published), [allWinners]);
  const missingPhotoWinners = useMemo(
    () => allWinners.filter((w) => !w.photoAssetId),
    [allWinners],
  );
  const hiddenPhotoPublishedWinners = useMemo(
    () =>
      publishedWinners.filter(
        (w) =>
          w.photoAssetId &&
          w.photoAsset?.validationState === 'PASSED' &&
          w.photoAsset.published === false,
      ),
    [publishedWinners],
  );
  const missingPublishedPhotoWinners = useMemo(
    () =>
      publishedWinners.filter(
        (w) =>
          !w.photoAssetId ||
          w.photoAsset?.validationState === 'FAILED' ||
          (w.photoAsset?.validationState === 'PASSED' && w.photoAsset.published === false),
      ),
    [publishedWinners],
  );
  const placementCounts = useMemo(() => {
    const counts = new Map<number, number>();
    for (const w of allWinners) {
      counts.set(w.placement, (counts.get(w.placement) ?? 0) + 1);
    }
    return counts;
  }, [allWinners]);
  const hasDuplicatePlacements = useMemo(
    () => Array.from(placementCounts.values()).some((c) => c > 1),
    [placementCounts],
  );
  const missingOfficialTitleholders = useMemo(() => {
    const existingNames = new Set(allWinners.map((w) => w.fullName.trim().toLowerCase()));
    return OFFICIAL_LEGACY_TITLEHOLDERS.filter(
      (entry) => !existingNames.has(entry.fullName.toLowerCase()),
    );
  }, [allWinners]);
  const missingOfficialCount = missingOfficialTitleholders.length;
  const effectivePreviewWinnerId = useMemo(() => {
    if (
      activePreviewYearId &&
      publishedWinners.some((w) => w.id === activePreviewYearId)
    ) {
      return activePreviewYearId;
    }
    return publishedWinners[0]?.id ?? null;
  }, [activePreviewYearId, publishedWinners]);
  const editionYear = selectedEdition?.editionLabel?.match(/\b(20\d{2})\b/)?.[1];
  const latestStateYear = findLatestStateWinnerYear(publishedWinners);

  const visibleWinners = useMemo(() => {
    const base =
      tab === 'published'
        ? publishedWinners
        : tab === 'drafts'
          ? draftWinners
          : tab === 'missing_photo'
            ? missingPhotoWinners
            : allWinners;
    const q = search.trim().toLowerCase();
    const filtered = q
      ? base.filter((w) =>
          `${w.fullName} ${w.title} ${w.bio ?? ''} #${w.placement}`.toLowerCase().includes(q),
        )
      : base;

    const sorted = [...filtered];
    if (sortMode === 'year_desc') {
      sorted.sort(
        (a, b) =>
          Number(getWinnerYear(b.title) || 0) - Number(getWinnerYear(a.title) || 0) ||
          b.placement - a.placement ||
          b.createdAt.localeCompare(a.createdAt),
      );
    } else if (sortMode === 'year_asc') {
      sorted.sort(
        (a, b) => Number(getWinnerYear(a.title) || 0) - Number(getWinnerYear(b.title) || 0),
      );
    } else if (sortMode === 'name') {
      sorted.sort((a, b) => a.fullName.localeCompare(b.fullName));
    } else {
      sorted.sort(
        (a, b) => a.placement - b.placement || a.createdAt.localeCompare(b.createdAt),
      );
    }
    return sorted;
  }, [allWinners, draftWinners, missingPhotoWinners, publishedWinners, search, sortMode, tab]);

  const canQuickReorder = sortMode === 'placement' && !search.trim() && tab === 'all';
  const reorderDisabledHint = 'Switch to All tab, clear search, and sort by Placement to reorder';

  const moveWinner = (index: number, delta: -1 | 1) => {
    if (!canQuickReorder) return;
    const targetIndex = index + delta;
    if (targetIndex < 0 || targetIndex >= visibleWinners.length) return;
    const nextOrder = visibleWinners.map((w) => w.id);
    const [moved] = nextOrder.splice(index, 1);
    nextOrder.splice(targetIndex, 0, moved);
    reorderMutation.mutate(nextOrder);
  };

  const normalizeOrder = () => {
    const orderedIds = [...allWinners]
      .sort((a, b) => a.placement - b.placement || a.createdAt.localeCompare(b.createdAt))
      .map((w) => w.id);
    if (orderedIds.length > 0) {
      reorderMutation.mutate(orderedIds);
    }
  };

  const sortByYearAndSave = () => {
    const orderedIds = [...allWinners]
      .sort((a, b) => {
        const ya = Number(getWinnerYear(a.title) || 9999);
        const yb = Number(getWinnerYear(b.title) || 9999);
        return ya - yb || a.placement - b.placement || a.createdAt.localeCompare(b.createdAt);
      })
      .map((w) => w.id);
    if (orderedIds.length > 1) {
      reorderMutation.mutate(orderedIds);
    }
  };

  const nextAvailablePlacement = useMemo(() => {
    const used = new Set(allWinners.map((w) => w.placement));
    let n = 1;
    while (used.has(n)) n += 1;
    return n;
  }, [allWinners]);

  const closePhotoModal = () => {
    autoAttachedAssetRef.current = null;
    setPhotoTarget(null);
    setSelectedFile(null);
    setFileError(null);
    setUploadedAsset(null);
  };

  const openPhotoModal = (winner: WinnerRecord) => {
    autoAttachedAssetRef.current = null;
    setPhotoTarget(winner);
    setSelectedFile(null);
    setFileError(null);
    setUploadedAsset(null);
  };

  const openCreateModal = () => {
    setEditingWinner(null);
    setSelectedLegacyWinnerName('');
    const nextPlacement =
      allWinners.length > 0 ? Math.max(...allWinners.map((w) => w.placement)) + 1 : 1;
    form.reset({
      title: selectedEdition?.editionLabel
        ? `Miss Karnataka ${selectedEdition.editionLabel.replace(/edition/i, '').trim()}`
        : 'Miss Karnataka Titleholder',
      fullName: '',
      placement: nextPlacement,
      bio: '',
      published: true,
    });
    setModalOpen(true);
  };

  const openEditModal = (w: WinnerRecord) => {
    setEditingWinner(w);
    setSelectedLegacyWinnerName('');
    form.reset({
      title: w.title,
      fullName: w.fullName,
      placement: w.placement,
      bio: w.bio ?? '',
      published: w.published,
    });
    setModalOpen(true);
  };

  // Live smart modal preview values
  const watchName = form.watch('fullName');
  const watchTitle = form.watch('title');
  const watchBio = form.watch('bio');
  const watchPlacement = Number(form.watch('placement')) || 1;
  const watchDetectedYear = getWinnerYear(watchTitle || '');
  const watchPreviewYear =
    watchDetectedYear || editionYear || `#${String(watchPlacement).padStart(2, '0')}`;
  const watchPreviewBadge = getWinnerCrownBadge(watchTitle || '', latestStateYear);
  const watchPlacementConflict = useMemo(
    () =>
      allWinners.find(
        (w) => w.placement === watchPlacement && w.id !== editingWinner?.id,
      ) ?? null,
    [allWinners, editingWinner?.id, watchPlacement],
  );
  const templateYear = watchDetectedYear || editionYear || String(new Date().getFullYear());

  return (
    <OrganizerAppShell section="Titleholders">
      <PageHeader
        eyebrow={
          selectedEdition ? `${selectedEdition.editionLabel} · PAST TITLEHOLDERS` : 'TITLEHOLDERS'
        }
        title="Titleholders & Reigning Court"
        description="Add, edit, reorder, duplicate, publish, or delete official titleholders and portraits shown on the mobile Home screen."
        actions={
          <>
            <Link
              href="/sponsors"
              className="inline-flex h-10 items-center gap-1.5 rounded-xl border border-[var(--line)] bg-white px-3.5 text-xs font-semibold text-[#5E4A68] no-underline transition-colors hover:bg-[#FAF7FB]"
            >
              <Handshake className="h-3.5 w-3.5" />
              Sponsors & Partners
            </Link>
            <PermissionGate capability="CONTENT_MANAGE">
              <>
                <SecondaryButton
                  type="button"
                  disabled={
                    !selectedEditionId ||
                    seedLegacyMutation.isPending ||
                    (allWinners.length > 0 && missingOfficialCount === 0)
                  }
                  title={
                    missingOfficialCount === 0 && allWinners.length > 0
                      ? 'All 5 official past titleholders are already in this edition'
                      : `Add ${missingOfficialCount} missing official past titleholder(s)`
                  }
                  onClick={() => seedLegacyMutation.mutate()}
                >
                  {missingOfficialCount === 0 && allWinners.length > 0 ? (
                    <CheckCircle2 className="h-3.5 w-3.5 text-[#1F8A64]" />
                  ) : (
                    <Sparkles className="h-3.5 w-3.5" />
                  )}
                  {seedLegacyMutation.isPending
                    ? 'Loading…'
                    : allWinners.length > 0 && missingOfficialCount === 0
                      ? 'Official 5 Loaded'
                      : missingOfficialCount < OFFICIAL_LEGACY_TITLEHOLDERS.length
                        ? `Load Missing (${missingOfficialCount})`
                        : 'Load Official 5'}
                </SecondaryButton>
                <PrimaryButton type="button" onClick={openCreateModal}>
                  <Plus className="h-3.5 w-3.5" />
                  Add Titleholder
                </PrimaryButton>
              </>
            </PermissionGate>
          </>
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to manage Titleholders."
        />
      ) : (
        <div className="space-y-5">
          {/* Clickable Summary KPI strip */}
          <ResponsiveGrid cols={4}>
            <button
              type="button"
              onClick={() => setTab('all')}
              className="text-left"
            >
              <MetricCard
                title="Total Titleholders"
                value={winnersQuery.data?.total ?? 0}
                note="All past & reigning winners"
                icon={<Crown className="h-4 w-4" />}
                tone="violet"
                loading={winnersQuery.isLoading}
              />
            </button>
            <button
              type="button"
              onClick={() => setTab('published')}
              className="text-left"
            >
              <MetricCard
                title="Published on App"
                value={winnersQuery.data?.publishedCount ?? 0}
                note="Visible on mobile Home"
                icon={<CheckCircle2 className="h-4 w-4" />}
                tone="green"
                loading={winnersQuery.isLoading}
              />
            </button>
            <button
              type="button"
              onClick={() => setTab('drafts')}
              className="text-left"
            >
              <MetricCard
                title="Drafts / Hidden"
                value={Math.max(
                  (winnersQuery.data?.total ?? 0) - (winnersQuery.data?.publishedCount ?? 0),
                  0,
                )}
                note="Click to review drafts"
                icon={<Edit3 className="h-4 w-4" />}
                tone="gold"
                loading={winnersQuery.isLoading}
              />
            </button>
            <button
              type="button"
              onClick={() => setTab('missing_photo')}
              className="text-left"
            >
              <MetricCard
                title="Missing Portrait"
                value={missingPhotoWinners.length}
                note={
                  missingPhotoWinners.length > 0
                    ? 'Click to upload portraits'
                    : 'All entries have portraits'
                }
                icon={<ImageOff className="h-4 w-4" />}
                tone={missingPhotoWinners.length > 0 ? 'crimson' : 'green'}
                loading={winnersQuery.isLoading}
              />
            </button>
          </ResponsiveGrid>

          {/* Undo Delete banner */}
          {lastDeleted && (
            <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#C8B2FF] bg-[#F3EFFF] px-4 py-2.5 text-xs text-[#2E2168]">
              <span className="inline-flex items-center gap-2 font-medium">
                <RotateCcw className="h-4 w-4 shrink-0 text-[#7C5CFF]" />
                Deleted <strong>{lastDeleted.fullName}</strong> ({lastDeleted.title}).
              </span>
              <div className="flex items-center gap-2">
                <SecondaryButton
                  type="button"
                  disabled={restoreMutation.isPending}
                  onClick={() => restoreMutation.mutate(lastDeleted)}
                  className="h-8 border-[#B8A1FF] bg-white px-3 py-1 text-[11px] text-[#2E2168]"
                >
                  <RotateCcw className="h-3 w-3" />
                  {restoreMutation.isPending ? 'Restoring…' : 'Undo Delete'}
                </SecondaryButton>
                <button
                  type="button"
                  aria-label="Dismiss undo notice"
                  onClick={() => setLastDeleted(null)}
                  className="rounded-lg p-1 text-[#6E4A97] hover:bg-white/60"
                >
                  <X className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>
          )}

          {/* Smart health alerts for duplicate placements or hidden published photos */}
          {(hasDuplicatePlacements || hiddenPhotoPublishedWinners.length > 0) &&
            tab !== 'preview' && (
              <div className="space-y-2">
                {hasDuplicatePlacements && (
                  <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#F0D9B0] bg-[#FFF8EB] px-4 py-2.5 text-xs text-[#7E520D]">
                    <span className="inline-flex items-center gap-2 font-medium">
                      <AlertTriangle className="h-4 w-4 shrink-0 text-[#B7791F]" />
                      Two or more titleholders share the same placement number. Normalize order to number them cleanly 1–{allWinners.length}.
                    </span>
                    <PermissionGate capability="CONTENT_MANAGE">
                      <SecondaryButton
                        type="button"
                        disabled={reorderMutation.isPending}
                        onClick={normalizeOrder}
                        className="h-8 border-[#E4C285] bg-white px-3 py-1 text-[11px] text-[#7E520D]"
                      >
                        {reorderMutation.isPending ? 'Normalizing…' : 'Normalize Order'}
                      </SecondaryButton>
                    </PermissionGate>
                  </div>
                )}
                {hiddenPhotoPublishedWinners.length > 0 && (
                  <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#F0C8CF] bg-[#FFF5F6] px-4 py-2.5 text-xs text-[#9A3448]">
                    <span className="inline-flex items-center gap-2 font-medium">
                      <EyeOff className="h-4 w-4 shrink-0 text-[#B5495B]" />
                      {hiddenPhotoPublishedWinners.length} published titleholder
                      {hiddenPhotoPublishedWinners.length === 1 ? ' has' : 's have'} a validated portrait that is hidden from the public app. Use &ldquo;Publish Photo&rdquo; on the card to make it live.
                    </span>
                  </div>
                )}
              </div>
            )}

          {/* Tabs + Search + Sort toolbar */}
          <div className="flex flex-col gap-3 border-b border-[var(--line)] pb-3 lg:flex-row lg:items-center lg:justify-between">
            <div role="tablist" className="flex flex-wrap gap-2">
              {(
                [
                  ['all', `All (${allWinners.length})`],
                  ['published', `Published (${publishedWinners.length})`],
                  ['drafts', `Drafts (${draftWinners.length})`],
                  ...(missingPhotoWinners.length > 0 || tab === 'missing_photo'
                    ? ([['missing_photo', `Missing Photo (${missingPhotoWinners.length})`]] as const)
                    : []),
                  ['preview', 'App Preview'],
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

            <div className="flex flex-wrap items-center gap-2">
              {tab !== 'preview' && (
                <>
                  <div className="relative">
                    <Search className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-[var(--muted)]" />
                    <input
                      type="text"
                      value={search}
                      onChange={(e) => setSearch(e.target.value)}
                      placeholder="Search name, year, title…"
                      aria-label="Search titleholders"
                      className="h-9 w-52 rounded-xl border border-[var(--line)] bg-white pr-7 pl-8 text-xs text-[var(--ink)] placeholder:text-[#A49BB0] focus:border-[#7C5CFF] focus:outline-none"
                    />
                    {search && (
                      <button
                        type="button"
                        aria-label="Clear search"
                        onClick={() => setSearch('')}
                        className="absolute top-1/2 right-2 -translate-y-1/2 text-[#8A84A6] hover:text-[#1A1730]"
                      >
                        <X className="h-3.5 w-3.5" />
                      </button>
                    )}
                  </div>
                  <SelectField
                    aria-label="Sort titleholders"
                    value={sortMode}
                    onChange={(e) => setSortMode(e.target.value as SortMode)}
                    className="h-9 w-40 py-1 text-xs"
                  >
                    <option value="placement">Order: Placement</option>
                    <option value="year_desc">Year: Newest first</option>
                    <option value="year_asc">Year: Oldest first</option>
                    <option value="name">Name: A–Z</option>
                  </SelectField>
                  {allWinners.length > 1 && (
                    <PermissionGate capability="CONTENT_MANAGE">
                      <SecondaryButton
                        type="button"
                        disabled={reorderMutation.isPending}
                        onClick={sortByYearAndSave}
                        title="Reorder & save all titleholders chronologically (oldest → newest)"
                        className="h-9 px-3 py-1.5 text-xs"
                      >
                        <CalendarArrowUp className="h-3.5 w-3.5" />
                        Auto-Order by Year
                      </SecondaryButton>
                    </PermissionGate>
                  )}
                </>
              )}
              <SecondaryButton
                type="button"
                onClick={() => void winnersQuery.refetch()}
                className="h-9 px-3 py-1.5 text-xs"
              >
                <RefreshCw className="h-3.5 w-3.5" />
                Refresh
              </SecondaryButton>
            </div>
          </div>

          {tab !== 'preview' ? (
            winnersQuery.isLoading ? (
              <LoadingSkeleton className="h-52" />
            ) : winnersQuery.error ? (
              <ErrorState
                error={winnersQuery.error}
                onRetry={() => void winnersQuery.refetch()}
              />
            ) : visibleWinners.length === 0 ? (
              <EmptyState
                showPalace
                title={
                  search.trim()
                    ? 'No matching titleholders'
                    : tab === 'missing_photo'
                      ? 'Every titleholder has a portrait'
                      : tab === 'published'
                        ? 'No published titleholders yet'
                        : tab === 'drafts'
                          ? 'No draft titleholders'
                          : 'No titleholders added for this edition'
                }
                description={
                  search.trim()
                    ? `No results found for "${search}". Try clearing your search filter.`
                    : tab === 'missing_photo'
                      ? 'All titleholders in this edition already have a portrait attached.'
                      : 'Add winners with their placement, title, bio, and portrait photo. Published entries appear immediately on the mobile app Home screen.'
                }
                action={
                  search.trim() || tab !== 'all' ? (
                    <SecondaryButton
                      type="button"
                      onClick={() => {
                        setSearch('');
                        setTab('all');
                        setSortMode('year_desc');
                      }}
                    >
                      Clear Filters
                    </SecondaryButton>
                  ) : (
                    <PermissionGate capability="CONTENT_MANAGE">
                      <PrimaryButton type="button" onClick={openCreateModal}>
                        <Plus className="h-3.5 w-3.5" />
                        Add Titleholder
                      </PrimaryButton>
                    </PermissionGate>
                  )
                }
              />
            ) : (
              <div className="space-y-3">
                {!canQuickReorder && visibleWinners.length > 1 && (
                  <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[var(--line)] bg-[#FAF7FB] px-3.5 py-2 text-[11px] text-[#5E5776]">
                    <span>
                      Quick reorder arrows are paused while filtered or sorted by another field.
                    </span>
                    <button
                      type="button"
                      onClick={() => {
                        setTab('all');
                        setSearch('');
                        setSortMode('year_desc');
                      }}
                      className="font-bold text-[#7C5CFF] hover:underline"
                    >
                      Reset to enable reordering
                    </button>
                  </div>
                )}

                <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4">
                  {visibleWinners.map((w, idx) => {
                    const year =
                      getWinnerYear(w.title, editionYear) ||
                      `#${String(w.placement).padStart(2, '0')}`;
                    const badge = getWinnerCrownBadge(w.title, latestStateYear);
                    const isDuplicatePlacement = (placementCounts.get(w.placement) ?? 0) > 1;
                    const isPhotoHidden =
                      w.published &&
                      Boolean(w.photoAssetId) &&
                      w.photoAsset?.validationState === 'PASSED' &&
                      w.photoAsset.published === false;
                    const isTogglingThis =
                      publishMutation.isPending && publishMutation.variables?.winnerId === w.id;
                    const isDuplicatingThis =
                      duplicateMutation.isPending && duplicateMutation.variables?.id === w.id;
                    return (
                      <figure
                        key={w.id}
                        className="group m-0 flex flex-col justify-between rounded-[22px] border border-[var(--line)] bg-white p-3.5 shadow-[0_10px_28px_rgba(46,33,104,0.06)] transition-shadow hover:shadow-[0_14px_34px_rgba(46,33,104,0.12)]"
                      >
                        <div>
                          {/* Clean non-overlapping status header above portrait */}
                          <div className="mb-2.5 flex flex-wrap items-center justify-between gap-1.5">
                            <div className="flex items-center gap-1.5">
                              <span
                                title={
                                  isDuplicatePlacement
                                    ? 'Another titleholder shares this placement number'
                                    : undefined
                                }
                                className={`inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-[10px] font-bold ${
                                  isDuplicatePlacement
                                    ? 'bg-[#FFF3DC] text-[#9A6210]'
                                    : 'bg-[#F7F4FC] text-[#6E4A97]'
                                }`}
                              >
                                {isDuplicatePlacement && <AlertTriangle className="h-2.5 w-2.5" />}
                                #{String(w.placement).padStart(2, '0')}
                              </span>
                              {!w.photoAssetId && (
                                <span className="inline-flex items-center gap-1 rounded-full bg-[#FAF2F4] px-2 py-0.5 text-[9.5px] font-bold text-[#B5495B]">
                                  {getOfficialLegacyPortraitAssetId(w.fullName)
                                    ? 'Past portrait'
                                    : 'No photo'}
                                </span>
                              )}
                              {isPhotoHidden && (
                                <span className="inline-flex items-center gap-1 rounded-full bg-[#FFF1F3] px-2 py-0.5 text-[9.5px] font-bold text-[#B5495B]">
                                  <EyeOff className="h-2.5 w-2.5" />
                                  Photo hidden
                                </span>
                              )}
                            </div>
                            <StatusBadge
                              status={w.published ? 'VERIFIED' : 'DRAFT'}
                              label={w.published ? 'Live' : 'Draft'}
                            />
                          </div>

                          <div className="relative aspect-[3/4] overflow-hidden rounded-[16px] bg-[#140C32]">
                            <WinnerPortraitPreview
                              eventId={selectedEditionId}
                              publicAssetId={w.photoAssetId}
                              fullName={w.fullName}
                              placement={w.placement}
                              validationState={w.photoAsset?.validationState}
                              assetPublished={w.photoAsset?.published}
                              className="h-full w-full rounded-none border-0"
                            />
                            <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-[#100A28]/90 via-transparent to-transparent" />
                            {badge && (
                              <span
                                className={`absolute top-2.5 right-2.5 inline-flex items-center rounded-full border px-2.5 py-0.5 text-[8px] font-bold tracking-[0.14em] uppercase ${
                                  badge.national
                                    ? 'border-[#C8B2FF]/70 bg-[#2E2168]/90 text-white'
                                    : 'border-[#D7B982]/80 bg-[#2E1B04]/85 text-[#FFDF9E]'
                                }`}
                              >
                                {badge.label}
                              </span>
                            )}
                            <span className="absolute bottom-3 left-3 text-[11px] font-bold tracking-[0.24em] text-white/90 uppercase">
                              {year}
                            </span>
                            <PermissionGate capability="CONTENT_MANAGE">
                              <button
                                type="button"
                                onClick={() => openPhotoModal(w)}
                                className="absolute right-2.5 bottom-2.5 inline-flex items-center gap-1 rounded-full bg-white/90 px-2.5 py-1 text-[10px] font-bold text-[#2E2168] opacity-0 shadow-sm transition-opacity group-hover:opacity-100 focus:opacity-100"
                              >
                                <ImagePlus className="h-3 w-3" />
                                {w.photoAssetId ? 'Swap' : 'Upload'}
                              </button>
                            </PermissionGate>
                          </div>

                          <figcaption className="mt-3.5 px-0.5">
                            <h3 className="font-editorial m-0 text-[22px] leading-snug font-semibold text-[var(--ink)]">
                              {w.fullName}
                            </h3>
                            <p className="m-0 mt-1 text-[10px] font-bold tracking-[0.16em] text-[#7C5CFF] uppercase">
                              {w.title}
                            </p>
                            {w.bio ? (
                              <p className="m-0 mt-2 line-clamp-3 text-xs leading-relaxed text-[var(--muted)]">
                                {w.bio}
                              </p>
                            ) : (
                              <p className="m-0 mt-2 text-[11px] italic text-[#A9A1B5]">
                                No bio added yet. Click Edit to add details.
                              </p>
                            )}
                          </figcaption>
                        </div>

                        <PermissionGate capability="CONTENT_MANAGE">
                          <div className="mt-4 space-y-2 border-t border-[var(--line)] pt-3">
                            {isPhotoHidden && (
                              <SecondaryButton
                                type="button"
                                disabled={publishMutation.isPending}
                                onClick={() =>
                                  publishMutation.mutate({ winnerId: w.id, published: true })
                                }
                                className="w-full border-[#F0C8CF] bg-[#FFF5F6] px-2 py-1.5 text-[11px] text-[#B5495B] hover:bg-[#FFE8EC]"
                              >
                                <Eye className="h-3 w-3" />
                                {isTogglingThis ? 'Publishing…' : 'Publish Photo to App'}
                              </SecondaryButton>
                            )}
                            <div className="grid grid-cols-3 gap-1.5">
                              <SecondaryButton
                                type="button"
                                onClick={() => openEditModal(w)}
                                className="px-2 py-1.5 text-[11px]"
                              >
                                <Edit3 className="h-3 w-3" />
                                Edit
                              </SecondaryButton>
                              <SecondaryButton
                                type="button"
                                onClick={() => openPhotoModal(w)}
                                className="px-2 py-1.5 text-[11px]"
                              >
                                <ImagePlus className="h-3 w-3" />
                                Photo
                              </SecondaryButton>
                              <SecondaryButton
                                type="button"
                                disabled={publishMutation.isPending}
                                onClick={() =>
                                  publishMutation.mutate({
                                    winnerId: w.id,
                                    published: !w.published,
                                  })
                                }
                                className="px-2 py-1.5 text-[11px]"
                              >
                                {isTogglingThis ? 'Saving…' : w.published ? 'Hide' : 'Publish'}
                              </SecondaryButton>
                            </div>

                            <div className="flex items-center justify-between gap-1">
                              <div className="flex items-center gap-1.5">
                                <button
                                  type="button"
                                  aria-label={`Move ${w.fullName} earlier`}
                                  title={canQuickReorder ? 'Move left' : reorderDisabledHint}
                                  disabled={
                                    !canQuickReorder || idx === 0 || reorderMutation.isPending
                                  }
                                  onClick={() => moveWinner(idx, -1)}
                                  className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[var(--line)] bg-white text-[#5E4A68] hover:bg-[#F7F4FC] disabled:opacity-35"
                                >
                                  <ArrowLeft className="h-3.5 w-3.5" />
                                </button>
                                <button
                                  type="button"
                                  aria-label={`Move ${w.fullName} later`}
                                  title={canQuickReorder ? 'Move right' : reorderDisabledHint}
                                  disabled={
                                    !canQuickReorder ||
                                    idx === visibleWinners.length - 1 ||
                                    reorderMutation.isPending
                                  }
                                  onClick={() => moveWinner(idx, 1)}
                                  className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[var(--line)] bg-white text-[#5E4A68] hover:bg-[#F7F4FC] disabled:opacity-35"
                                >
                                  <ArrowRight className="h-3.5 w-3.5" />
                                </button>
                                <button
                                  type="button"
                                  aria-label={`Duplicate ${w.fullName}`}
                                  title="Duplicate as draft"
                                  disabled={duplicateMutation.isPending}
                                  onClick={() => duplicateMutation.mutate(w)}
                                  className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[var(--line)] bg-white text-[#5E4A68] hover:bg-[#F7F4FC] disabled:opacity-35"
                                >
                                  {isDuplicatingThis ? (
                                    <RefreshCw className="h-3 w-3 animate-spin" />
                                  ) : (
                                    <Copy className="h-3.5 w-3.5" />
                                  )}
                                </button>
                                {w.photoAssetId && (
                                  <button
                                    type="button"
                                    aria-label={`Remove portrait for ${w.fullName}`}
                                    title="Remove portrait"
                                    onClick={() => setRemovePhotoTarget(w)}
                                    className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[var(--line)] bg-white text-[#8A6E3F] hover:bg-[#FFF8EC]"
                                  >
                                    <ImageOff className="h-3.5 w-3.5" />
                                  </button>
                                )}
                              </div>

                              <button
                                type="button"
                                aria-label={`Delete ${w.fullName}`}
                                title="Delete titleholder"
                                onClick={() => setDeleteTarget(w)}
                                className="inline-flex h-7 w-7 items-center justify-center rounded-lg border border-[#F0D5D8] bg-[#FFF5F6] text-[#B5495B] transition-colors hover:bg-[#FFE8EC]"
                              >
                                <Trash2 className="h-3.5 w-3.5" />
                              </button>
                            </div>
                          </div>
                        </PermissionGate>
                      </figure>
                    );
                  })}
                </div>
              </div>
            )
          ) : (
            <PanelCard
              title="Contestant App Preview — Past Titleholders"
              subtitle="Live preview matching the mobile Home screen timeline & feminamissindiakarnataka.com/#finalists."
            >
              <div className="mx-auto max-w-5xl rounded-[28px] border-4 border-white bg-[#F7F4FC] p-6 shadow-xl">
                <div className="mb-4 flex flex-wrap items-end justify-between gap-3">
                  <div>
                    <p className="m-0 text-[9px] font-extrabold tracking-[0.2em] text-[#7C5CFF] uppercase">
                      PAST TITLEHOLDERS
                    </p>
                    <h3 className="font-editorial m-0 mt-1 text-3xl font-bold text-[#1A1730]">
                      Karnataka on the national stage
                    </h3>
                  </div>
                  <p className="m-0 max-w-md text-xs leading-relaxed text-[#5E5776]">
                    The women who carried Karnataka forward from national title-winners to the reigning state queen.
                  </p>
                </div>

                {missingPublishedPhotoWinners.length > 0 && (
                  <div className="mb-4 flex flex-wrap items-center justify-between gap-2 rounded-2xl border border-[#F0D9B0] bg-[#FFF8EB] px-3.5 py-2.5 text-[11px] text-[#7E520D]">
                    <span className="inline-flex items-center gap-1.5 font-medium">
                      <AlertTriangle className="h-3.5 w-3.5 shrink-0 text-[#B7791F]" />
                      {missingPublishedPhotoWinners.length} published titleholder
                      {missingPublishedPhotoWinners.length === 1 ? ' is' : 's are'} missing a live portrait on the mobile app.
                    </span>
                    <button
                      type="button"
                      onClick={() => setTab('published')}
                      className="font-bold text-[#7C5CFF] hover:underline"
                    >
                      Review cards
                    </button>
                  </div>
                )}

                {publishedWinners.length > 1 && (
                  <div className="mb-4 flex flex-wrap gap-2">
                    {publishedWinners.map((w) => {
                      const yr =
                        getWinnerYear(w.title, editionYear) ||
                        `#${String(w.placement).padStart(2, '0')}`;
                      const isActive = effectivePreviewWinnerId === w.id;
                      return (
                        <button
                          key={w.id}
                          type="button"
                          onClick={() => setActivePreviewYearId(w.id)}
                          className={`rounded-full border px-3 py-1 text-[11px] font-bold transition-colors ${
                            isActive
                              ? 'border-[#2E2168] bg-[#2E2168] text-white shadow-sm'
                              : 'border-[#D9D2E9] bg-white text-[#5E5776]'
                          }`}
                        >
                          {yr}
                        </button>
                      );
                    })}
                  </div>
                )}

                {publishedWinners.length === 0 ? (
                  <div className="flex items-center gap-3 rounded-2xl border border-white bg-white/85 p-4 shadow-sm">
                    <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-gradient-to-br from-[#FFD37A] to-[#E8A23C] text-[#2E1B04]">
                      <Crown className="h-5 w-5" />
                    </div>
                    <div>
                      <p className="m-0 text-xs font-bold text-[#1A1730]">
                        Titleholders announced soon
                      </p>
                      <p className="m-0 text-[10px] text-[#8A84A6]">
                        Publish winners or click &ldquo;Load Official 5&rdquo; to preview the gallery.
                      </p>
                    </div>
                  </div>
                ) : (
                  <div className="grid grid-cols-1 gap-x-4 gap-y-8 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5">
                    {publishedWinners.map((w) => {
                      const year =
                        getWinnerYear(w.title, editionYear) ||
                        `#${String(w.placement).padStart(2, '0')}`;
                      const badge = getWinnerCrownBadge(w.title, latestStateYear);
                      const isHighlighted = effectivePreviewWinnerId === w.id;
                      return (
                        <figure
                          key={w.id}
                          onClick={() => setActivePreviewYearId(w.id)}
                          className={`m-0 cursor-pointer transition-transform ${
                            isHighlighted ? 'scale-[1.02]' : 'opacity-90 hover:opacity-100'
                          }`}
                        >
                          <div
                            className={`relative aspect-[3/4] overflow-hidden rounded-[18px] bg-[#140C32] shadow-md ${
                              isHighlighted
                                ? 'border-2 border-[#7C5CFF]'
                                : 'border border-white'
                            }`}
                          >
                            <WinnerPortraitPreview
                              eventId={selectedEditionId}
                              publicAssetId={w.photoAssetId}
                              fullName={w.fullName}
                              placement={w.placement}
                              validationState={w.photoAsset?.validationState}
                              assetPublished={w.photoAsset?.published}
                              className="h-full w-full rounded-none border-0"
                            />
                            <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-[#100A28]/90 via-transparent to-transparent" />
                            {badge && (
                              <span
                                className={`absolute top-2.5 right-2.5 inline-flex items-center rounded-full border px-2 py-0.5 text-[7.5px] font-bold tracking-[0.16em] uppercase ${
                                  badge.national
                                    ? 'border-[#C8B2FF]/70 bg-[#2E2168]/90 text-white'
                                    : 'border-[#D7B982]/80 bg-[#2E1B04]/85 text-[#FFDF9E]'
                                }`}
                              >
                                {badge.label}
                              </span>
                            )}
                            <span className="absolute bottom-3 left-3 text-[9.5px] font-bold tracking-[0.26em] text-white/85 uppercase">
                              {year}
                            </span>
                          </div>
                          <figcaption className="mt-3">
                            <h4 className="font-editorial m-0 text-lg leading-snug font-semibold text-[#1A1730]">
                              {w.fullName}
                            </h4>
                            <p className="m-0 mt-1 text-[9px] font-bold tracking-[0.18em] text-[#7C5CFF] uppercase">
                              {w.title}
                            </p>
                            {w.bio && (
                              <p className="m-0 mt-1.5 line-clamp-3 text-[10.5px] leading-relaxed text-[#5E5776]">
                                {w.bio}
                              </p>
                            )}
                          </figcaption>
                        </figure>
                      );
                    })}
                  </div>
                )}
              </div>
            </PanelCard>
          )}
        </div>
      )}

      {/* Smart Add / Edit Modal with live card preview */}
      <ModalDialog
        open={modalOpen}
        onClose={() => {
          setModalOpen(false);
          setEditingWinner(null);
        }}
        title={editingWinner ? 'Edit Titleholder' : 'Add Titleholder'}
        description="Updates reflect immediately on the contestant app once published. Year and crown badge are detected automatically from the title."
        maxWidthClass="max-w-2xl"
      >
        <div className="grid gap-5 md:grid-cols-[minmax(0,1fr)_184px]">
          <form
            onSubmit={form.handleSubmit((values) => saveMutation.mutate(values))}
            className="space-y-4"
          >
            {!editingWinner && (
              <FormField
                label="Add a previous titleholder"
                hint={
                  missingOfficialTitleholders.length > 0
                    ? 'Choose a past titleholder not yet in this edition to prefill the form. Review the details before adding.'
                    : 'All official past titleholders are already in this edition.'
                }
              >
                <SelectField
                  value={selectedLegacyWinnerName}
                  disabled={missingOfficialTitleholders.length === 0}
                  onChange={(event) => {
                    const fullName = event.target.value;
                    setSelectedLegacyWinnerName(fullName);
                    const previousWinner = missingOfficialTitleholders.find(
                      (winner) => winner.fullName === fullName,
                    );
                    if (previousWinner) {
                      form.reset({
                        ...previousWinner,
                        bio: previousWinner.bio,
                      });
                    }
                  }}
                >
                  <option value="">
                    {missingOfficialTitleholders.length > 0
                      ? 'Choose a past titleholder…'
                      : 'All official titleholders added'}
                  </option>
                  {missingOfficialTitleholders.map((winner) => (
                    <option key={winner.fullName} value={winner.fullName}>
                      {winner.fullName} · {getWinnerYear(winner.title)}
                    </option>
                  ))}
                </SelectField>
              </FormField>
            )}

            <div className="grid gap-3 sm:grid-cols-3">
              <div className="sm:col-span-2">
                <FormField label="Full Name *" error={form.formState.errors.fullName?.message}>
                  <TextInput placeholder="e.g., Sini Shetty" {...form.register('fullName')} />
                </FormField>
              </div>
              <FormField label="Placement *" error={form.formState.errors.placement?.message}>
                <TextInput type="number" min={1} max={100} {...form.register('placement')} />
              </FormField>
            </div>

            {watchPlacementConflict && (
              <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[#F0D9B0] bg-[#FFF8EB] px-3 py-2 text-[11px] text-[#7E520D]">
                <span className="inline-flex items-center gap-1.5 font-medium">
                  <AlertTriangle className="h-3.5 w-3.5 shrink-0 text-[#B7791F]" />
                  #{String(watchPlacement).padStart(2, '0')} is already used by{' '}
                  <strong>{watchPlacementConflict.fullName}</strong>.
                </span>
                <button
                  type="button"
                  onClick={() =>
                    form.setValue('placement', nextAvailablePlacement, { shouldValidate: true })
                  }
                  className="font-bold text-[#7C5CFF] hover:underline"
                >
                  Use #{String(nextAvailablePlacement).padStart(2, '0')}
                </button>
              </div>
            )}

            <FormField
              label="Title / Crown *"
              error={form.formState.errors.title?.message}
            >
              <TextInput
                placeholder="e.g., Femina Miss India Karnataka 2026"
                {...form.register('title')}
              />
            </FormField>

            {/* Quick crown templates & live auto-detection */}
            <div className="space-y-2">
              <div className="flex flex-wrap items-center gap-1.5">
                <span className="text-[10px] font-bold tracking-wider text-[var(--muted)] uppercase">
                  Quick fill:
                </span>
                {(
                  [
                    ['State Crown', `Femina Miss India Karnataka ${templateYear}`],
                    ['National Crown', `Femina Miss India World ${templateYear}`],
                    ['Runner-Up', `Miss Karnataka ${templateYear} · 1st Runner-Up`],
                  ] as const
                ).map(([label, preset]) => (
                  <button
                    key={label}
                    type="button"
                    onClick={() => form.setValue('title', preset, { shouldValidate: true })}
                    className="rounded-full border border-[#D9D2E9] bg-[#FAF7FB] px-2.5 py-0.5 text-[10px] font-bold text-[#5E4A68] transition-colors hover:border-[#7C5CFF] hover:bg-[#F3EFFF] hover:text-[#2E2168]"
                  >
                    {label}
                  </button>
                ))}
              </div>
              <div className="flex flex-wrap items-center gap-1.5 text-[10px]">
                {watchDetectedYear ? (
                  <span className="inline-flex items-center gap-1 rounded-full bg-[#E9FBF3] px-2 py-0.5 font-bold text-[#1F8A64]">
                    <CheckCircle2 className="h-3 w-3" />
                    Year: {watchDetectedYear}
                  </span>
                ) : (
                  <span className="inline-flex items-center gap-1 rounded-full bg-[#FFF4DF] px-2 py-0.5 font-semibold text-[#9A6210]">
                    Add a 4-digit year for the timeline jump pill
                  </span>
                )}
                {watchPreviewBadge && (
                  <span
                    className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 font-bold ${
                      watchPreviewBadge.national
                        ? 'bg-[#EEE9FF] text-[#2E2168]'
                        : 'bg-[#FFF1D4] text-[#9A6210]'
                    }`}
                  >
                    <Crown className="h-3 w-3" />
                    Auto badge: {watchPreviewBadge.label}
                  </span>
                )}
              </div>
            </div>

            <FormField
              label={`Short Bio (${(watchBio ?? '').length}/1000)`}
              error={form.formState.errors.bio?.message}
            >
              <TextAreaField
                rows={3}
                maxLength={1000}
                placeholder="Crowned title, city, or national/international highlights..."
                {...form.register('bio')}
              />
            </FormField>

            <label className="flex items-center gap-2 text-xs font-semibold text-[#4C3E54]">
              <input
                type="checkbox"
                {...form.register('published')}
                className="h-4 w-4 rounded border-[#D8CBE0] text-[#7C5CFF] focus:ring-[#7C5CFF]"
              />
              Publish on the contestant app Home screen
            </label>

            <FormActions>
              <SecondaryButton
                type="button"
                onClick={() => {
                  setAddAnotherMode(false);
                  setModalOpen(false);
                  setEditingWinner(null);
                }}
              >
                Cancel
              </SecondaryButton>
              {!editingWinner && (
                <SecondaryButton
                  type="button"
                  disabled={saveMutation.isPending}
                  onClick={() => {
                    setAddAnotherMode(true);
                    void form.handleSubmit((values) => saveMutation.mutate(values))();
                  }}
                >
                  Save &amp; Add Another
                </SecondaryButton>
              )}
              <PrimaryButton
                type="submit"
                disabled={saveMutation.isPending}
                onClick={() => setAddAnotherMode(false)}
              >
                {saveMutation.isPending
                  ? 'Saving…'
                  : editingWinner
                    ? 'Save Changes'
                    : 'Add Titleholder'}
              </PrimaryButton>
            </FormActions>
          </form>

          {/* Live Smart Preview */}
          <div className="mx-auto w-full max-w-[220px] rounded-2xl border border-[var(--line)] bg-[#F7F4FC] p-3 md:mx-0 md:max-w-none">
            <p className="m-0 mb-2 text-[9px] font-extrabold tracking-[0.14em] text-[#7C5CFF] uppercase">
              Live Card Preview
            </p>
            <div className="relative aspect-[3/4] overflow-hidden rounded-xl border border-white bg-[#140C32] shadow-md">
              {selectedEditionId && (
                <WinnerPortraitPreview
                  eventId={selectedEditionId}
                  publicAssetId={editingWinner?.photoAssetId}
                  fullName={watchName || 'Titleholder'}
                  placement={watchPlacement}
                  validationState={editingWinner?.photoAsset?.validationState}
                  assetPublished={editingWinner?.photoAsset?.published}
                  className="h-full w-full rounded-none border-0"
                />
              )}
              <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-[#100A28]/90 via-transparent to-transparent" />
              {watchPreviewBadge && (
                <span
                  className={`absolute top-2 right-2 inline-flex items-center rounded-full border px-1.5 py-0.5 text-[7px] font-bold tracking-[0.12em] uppercase ${
                    watchPreviewBadge.national
                      ? 'border-[#C8B2FF]/70 bg-[#2E2168]/90 text-white'
                      : 'border-[#D7B982]/80 bg-[#2E1B04]/85 text-[#FFDF9E]'
                  }`}
                >
                  {watchPreviewBadge.label}
                </span>
              )}
              <span className="absolute bottom-2 left-2.5 text-[9px] font-bold tracking-[0.22em] text-white/85 uppercase">
                {watchPreviewYear}
              </span>
            </div>
            <p className="font-editorial m-0 mt-2 truncate text-base font-bold text-[#1A1730]">
              {watchName || 'Full Name'}
            </p>
            <p className="m-0 truncate text-[8px] font-bold tracking-[0.14em] text-[#7C5CFF] uppercase">
              {watchTitle || 'Official Title'}
            </p>
            {watchBio && (
              <p className="m-0 mt-1 line-clamp-2 text-[9.5px] leading-snug text-[#5E5776]">
                {watchBio}
              </p>
            )}
          </div>
        </div>
      </ModalDialog>

      {/* Portrait Upload / Replace / Remove Modal */}
      <ModalDialog
        open={Boolean(photoTarget)}
        onClose={closePhotoModal}
        title={photoTarget ? `Manage Portrait — ${photoTarget.fullName}` : 'Manage Portrait'}
        description="Images pass through secure quarantine & malware validation before they can be attached and published."
      >
        {photoTarget && selectedEditionId && (
          <div className="space-y-4">
            {photoTarget.photoAssetId && !uploadedAsset && (
              <div className="space-y-2 rounded-2xl border border-[var(--line)] bg-[#FCFAFF] p-3">
                <div className="flex items-center justify-between text-xs">
                  <span className="font-semibold text-[var(--ink)]">Current Portrait</span>
                  <button
                    type="button"
                    onClick={() => {
                      setRemovePhotoTarget(photoTarget);
                      closePhotoModal();
                    }}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#B5495B] hover:underline"
                  >
                    <ImageOff className="h-3 w-3" />
                    Remove
                  </button>
                </div>
                <WinnerPortraitPreview
                  eventId={selectedEditionId}
                  publicAssetId={photoTarget.photoAssetId}
                  fullName={photoTarget.fullName}
                  placement={photoTarget.placement}
                  validationState={photoTarget.photoAsset?.validationState}
                  assetPublished={photoTarget.photoAsset?.published}
                  className="h-36"
                />
              </div>
            )}

            <label className="flex cursor-pointer flex-col items-center justify-center rounded-2xl border-2 border-dashed border-[#D8CBE0] bg-[#FAF7FB] px-4 py-6 text-center transition-colors hover:border-[#7C5CFF]">
              <UploadCloud className="h-7 w-7 text-[#7C5CFF]" />
              <span className="mt-2 text-xs font-semibold text-[#28192F]">
                {selectedFile ? selectedFile.name : 'Choose JPEG or PNG portrait'}
              </span>
              <span className="mt-0.5 text-[10px] text-[var(--muted)]">
                {selectedFile
                  ? `${(selectedFile.size / (1024 * 1024)).toFixed(2)} MB · Click to change`
                  : 'Max 10 MB · Recommended 3:4 ratio'}
              </span>
              <input
                type="file"
                accept="image/jpeg,image/png"
                className="sr-only"
                onChange={(e) => {
                  const f = e.target.files?.[0] ?? null;
                  e.currentTarget.value = '';
                  if (!f) return;
                  const normalizedMime = f.type === 'image/jpg' ? 'image/jpeg' : f.type;
                  if (normalizedMime !== 'image/jpeg' && normalizedMime !== 'image/png') {
                    setFileError('Only JPEG and PNG portrait images are allowed.');
                    setSelectedFile(null);
                    setUploadedAsset(null);
                    return;
                  }
                  if (f.size > 10 * 1024 * 1024) {
                    setFileError('Portrait exceeds the 10 MB limit. Please compress and retry.');
                    setSelectedFile(null);
                    setUploadedAsset(null);
                    return;
                  }
                  setFileError(null);
                  setSelectedFile(f);
                  setUploadedAsset(null);
                }}
              />
            </label>

            {fileError && (
              <p className="m-0 rounded-xl border border-[#F0C8CF] bg-[#FFF5F6] px-3 py-2 text-xs font-medium text-[#9A3448]">
                {fileError}
              </p>
            )}

            {selectedFile && !uploadedAsset && (
              <div className="flex justify-end">
                <button
                  type="button"
                  onClick={() => {
                    setSelectedFile(null);
                    setFileError(null);
                  }}
                  className="text-[11px] font-semibold text-[#6E4A97] hover:underline"
                >
                  Clear selected file
                </button>
              </div>
            )}

            <label className="flex items-center gap-2 rounded-xl border border-[var(--line)] bg-[#FCFAFF] px-3 py-2 text-[11px] font-semibold text-[#4C3E54]">
              <input
                type="checkbox"
                checked={autoAttachOnPass}
                onChange={(e) => setAutoAttachOnPass(e.target.checked)}
                className="h-3.5 w-3.5 rounded border-[#D8CBE0] text-[#7C5CFF] focus:ring-[#7C5CFF]"
              />
              Auto-attach portrait automatically once security scan passes
            </label>

            {uploadedAsset && (
              <div className="space-y-2 rounded-2xl border border-[var(--line)] bg-white p-3">
                <div className="flex items-center justify-between gap-2 text-xs">
                  <span className="font-semibold text-[var(--ink)]">Security Scan Status</span>
                  <div className="flex items-center gap-2">
                    <StatusBadge
                      status={
                        uploadedAsset.validationState === 'PASSED'
                          ? 'VERIFIED'
                          : uploadedAsset.validationState === 'FAILED'
                            ? 'REJECTED'
                            : 'PENDING_REVIEW'
                      }
                      label={uploadedAsset.validationState}
                    />
                    {(uploadedAsset.validationState === 'QUARANTINED' ||
                      uploadedAsset.validationState === 'VALIDATING') && (
                      <button
                        type="button"
                        disabled={checkingScan}
                        onClick={() => void checkScanStatus()}
                        className="inline-flex items-center gap-1 rounded-lg border border-[var(--line)] bg-[#FAF7FB] px-2 py-1 text-[10px] font-bold text-[#5E4A68] hover:bg-[#F1EAF8] disabled:opacity-50"
                      >
                        <RefreshCw className={`h-3 w-3 ${checkingScan ? 'animate-spin' : ''}`} />
                        Check Status
                      </button>
                    )}
                  </div>
                </div>
                <WinnerPortraitPreview
                  eventId={selectedEditionId}
                  publicAssetId={uploadedAsset.publicAssetId}
                  fullName={photoTarget.fullName}
                  placement={photoTarget.placement}
                  validationState={uploadedAsset.validationState}
                  className="h-36"
                />
              </div>
            )}

            <FormActions>
              <SecondaryButton type="button" onClick={closePhotoModal}>
                Close
              </SecondaryButton>
              {uploadedAsset?.validationState === 'PASSED' ? (
                <PrimaryButton
                  type="button"
                  disabled={attachPhotoMutation.isPending}
                  onClick={() =>
                    attachPhotoMutation.mutate({
                      winnerId: photoTarget.id,
                      photoAssetId: uploadedAsset.publicAssetId,
                    })
                  }
                >
                  <CheckCircle2 className="h-3.5 w-3.5" />
                  {attachPhotoMutation.isPending ? 'Attaching…' : 'Attach Portrait'}
                </PrimaryButton>
              ) : (
                <PrimaryButton
                  type="button"
                  disabled={!selectedFile || uploadPhotoMutation.isPending}
                  onClick={() => {
                    if (selectedFile) {
                      uploadPhotoMutation.mutate({ winner: photoTarget, file: selectedFile });
                    }
                  }}
                >
                  {uploadPhotoMutation.isPending ? 'Uploading…' : 'Upload & Scan'}
                </PrimaryButton>
              )}
            </FormActions>
          </div>
        )}
      </ModalDialog>

      {/* Remove Portrait Confirmation */}
      <ConfirmDialog
        open={Boolean(removePhotoTarget)}
        title="Remove portrait?"
        description={
          removePhotoTarget
            ? `Detach the portrait photo from "${removePhotoTarget.fullName}"? The card will revert to the styled placeholder until a new photo is uploaded.`
            : ''
        }
        confirmLabel="Remove Portrait"
        destructive
        loading={removePhotoMutation.isPending}
        onClose={() => setRemovePhotoTarget(null)}
        onConfirm={() => {
          if (removePhotoTarget) {
            removePhotoMutation.mutate(removePhotoTarget.id);
          }
        }}
      />

      {/* Delete Titleholder Confirmation */}
      <ConfirmDialog
        open={Boolean(deleteTarget)}
        title={deleteTarget?.published ? 'Delete live titleholder?' : 'Delete draft titleholder?'}
        description={
          deleteTarget
            ? deleteTarget.published
              ? `Delete "${deleteTarget.fullName}" (${deleteTarget.title}) from this edition? It will be removed from the mobile app immediately. You can undo right after.`
              : `Delete draft "${deleteTarget.fullName}" (${deleteTarget.title})? This entry is currently hidden and not visible on the mobile app. You can undo right after.`
            : ''
        }
        confirmLabel="Delete"
        destructive
        loading={deleteMutation.isPending}
        onClose={() => setDeleteTarget(null)}
        onConfirm={() => {
          if (deleteTarget) {
            deleteMutation.mutate(deleteTarget);
          }
        }}
      />
    </OrganizerAppShell>
  );
}
