'use client';

import React, { useMemo, useState } from 'react';
import Link from 'next/link';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ArrowDown,
  ArrowUp,
  CheckCircle2,
  Clock,
  Copy,
  Edit3,
  ExternalLink,
  Eye,
  Film,
  ListVideo,
  Plus,
  Radio,
  Search,
  Sparkles,
  Star,
  Trash2,
  Tv,
  Wand2,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { videosService } from '../../services/videos.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { StageVideoChapter, StageVideoRecord } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import {
  STAGE_VIDEO_CATEGORIES,
  formatSecondsClock,
  parseClockToSeconds,
  parseDescriptionChapters,
  parseYouTubeInput,
} from '../../lib/youtube';
import { MetricCard, PanelCard } from '../../components/cards/Cards';
import { ConfirmDialog, ModalDialog } from '../../components/dialogs/ConfirmDialog';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton,
} from '../../components/feedback/States';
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

interface ChapterEditorRow {
  key: string;
  startInput: string;
  title: string;
}

export interface VideoEditorDraft {
  id: string | null;
  youtubeUrlOrId: string;
  title: string;
  slug: string;
  category: string;
  customCategory: string;
  instructor: string;
  durationInput: string;
  viewsLabel: string;
  description: string;
  tagsInput: string;
  isFeatured: boolean;
  isLiveStream: boolean;
  published: boolean;
  chapters: ChapterEditorRow[];
}

export function createEmptyDraft(): VideoEditorDraft {
  return {
    id: null,
    youtubeUrlOrId: '',
    title: '',
    slug: '',
    category: STAGE_VIDEO_CATEGORIES[0],
    customCategory: '',
    instructor: '',
    durationInput: '10:00',
    viewsLabel: 'Stage Academy',
    description: '',
    tagsInput: '',
    isFeatured: false,
    isLiveStream: false,
    published: true,
    chapters: [
      { key: 'ch_0', startInput: '00:00', title: 'Introduction & Overview' },
    ],
  };
}

export function draftFromRecord(record: StageVideoRecord): VideoEditorDraft {
  const isPreset = (STAGE_VIDEO_CATEGORIES as readonly string[]).includes(record.category);
  return {
    id: record.id,
    youtubeUrlOrId: record.watchUrl || record.youtubeVideoId,
    title: record.title,
    slug: record.slug,
    category: isPreset ? record.category : '__CUSTOM__',
    customCategory: isPreset ? '' : record.category,
    instructor: record.instructor,
    durationInput: record.durationLabel || formatSecondsClock(record.totalSeconds),
    viewsLabel: record.viewsLabel,
    description: record.description,
    tagsInput: record.tags.join(', '),
    isFeatured: record.isFeatured,
    isLiveStream: record.isLiveStream,
    published: record.published,
    chapters: record.chapters.map((ch, idx) => ({
      key: `ch_${idx}_${ch.startSeconds}`,
      startInput: formatSecondsClock(ch.startSeconds),
      title: ch.title,
    })),
  };
}

export function buildOptionalStageVideoSlugPayload(slug: string): { slug: string } | Record<string, never> {
  const trimmedSlug = slug.trim();
  return trimmedSlug ? { slug: trimmedSlug } : {};
}

function buildNormalizedChapters(
  rows: ChapterEditorRow[],
  totalSeconds: number,
): StageVideoChapter[] {
  const parsed = rows
    .map((row) => ({
      title: row.title.trim(),
      startSeconds: parseClockToSeconds(row.startInput) ?? -1,
    }))
    .filter((row) => row.title.length > 0 && row.startSeconds >= 0)
    .sort((a, b) => a.startSeconds - b.startSeconds);

  return parsed.map((row, idx) => {
    const nextStart = parsed[idx + 1]?.startSeconds;
    const endSeconds =
      nextStart && nextStart > row.startSeconds
        ? nextStart
        : Math.max(row.startSeconds + 30, totalSeconds);
    return {
      title: row.title,
      startSeconds: row.startSeconds,
      endSeconds,
    };
  });
}

export function VideosWorkspace() {
  const { hasCapability } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [searchQuery, setSearchQuery] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('All');
  const [publishedFilter, setPublishedFilter] = useState<'' | 'true' | 'false'>('');

  const [studioOpen, setStudioOpen] = useState(false);
  const [draft, setDraft] = useState<VideoEditorDraft>(createEmptyDraft);
  const [previewTab, setPreviewTab] = useState<'player' | 'mobile'>('player');
  const [chapterPasteOpen, setChapterPasteOpen] = useState(false);
  const [chapterPasteRaw, setChapterPasteRaw] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<StageVideoRecord | null>(null);
  const [lastResolvedVideoId, setLastResolvedVideoId] = useState<string | null>(null);

  const canManage = hasCapability('CONTENT_MANAGE');

  const videosQuery = useQuery({
    queryKey: ['admin', 'stage-videos', selectedEditionId],
    queryFn: () => videosService.listVideos(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
  });

  const allVideos = videosQuery.data?.items ?? [];
  const summary = videosQuery.data?.summary;

  const availableCategories = useMemo(() => {
    const merged = new Set<string>(STAGE_VIDEO_CATEGORIES);
    for (const v of allVideos) {
      if (v.category) merged.add(v.category);
    }
    return ['All', ...Array.from(merged)];
  }, [allVideos]);

  const isFiltered = Boolean(
    searchQuery.trim() || categoryFilter !== 'All' || publishedFilter !== '',
  );

  const filteredVideos = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return allVideos.filter((video) => {
      if (publishedFilter === 'true' && !video.published) return false;
      if (publishedFilter === 'false' && video.published) return false;
      if (categoryFilter !== 'All' && video.category !== categoryFilter) return false;
      if (q) {
        const hay = `${video.title} ${video.instructor} ${video.category} ${video.youtubeVideoId} ${video.tags.join(' ')} ${video.description}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [allVideos, categoryFilter, publishedFilter, searchQuery]);

  const parsedClient = useMemo(
    () => parseYouTubeInput(draft.youtubeUrlOrId),
    [draft.youtubeUrlOrId],
  );

  const resolvedCategory =
    draft.category === '__CUSTOM__' ? draft.customCategory.trim() : draft.category.trim();

  const resolvedDurationSeconds = useMemo(() => {
    const parsed = parseClockToSeconds(draft.durationInput);
    return parsed && parsed >= 10 ? parsed : 600;
  }, [draft.durationInput]);

  const normalizedDraftChapters = useMemo(
    () => buildNormalizedChapters(draft.chapters, resolvedDurationSeconds),
    [draft.chapters, resolvedDurationSeconds],
  );

  const invalidateVideos = async () => {
    await queryClient.invalidateQueries({ queryKey: ['admin', 'stage-videos', selectedEditionId] });
  };

  const resolveMutation = useMutation({
    mutationFn: (urlOrId: string) => videosService.resolveYouTubeUrl(selectedEditionId!, urlOrId),
    onSuccess: (res) => {
      setLastResolvedVideoId(res.youtubeVideoId);
      setDraft((prev) => ({
        ...prev,
        title: prev.title.trim() ? prev.title : res.suggestedTitle || prev.title,
        instructor: prev.instructor.trim()
          ? prev.instructor
          : res.suggestedInstructor || prev.instructor,
        isLiveStream: prev.isLiveStream || res.isLiveHint,
      }));
      notify({
        title: res.resolvedFromOembed ? 'YouTube metadata synced' : 'YouTube link validated',
        description: res.suggestedTitle
          ? `Detected "${res.suggestedTitle}" (${res.youtubeVideoId})`
          : `Validated video ID ${res.youtubeVideoId}`,
        tone: res.resolvedFromOembed ? 'success' : 'info',
      });
    },
    onError: (err) => {
      notify({
        title: 'Could not analyze link',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const saveMutation = useMutation({
    mutationFn: async () => {
      if (!parsedClient) {
        throw new Error('Paste a valid YouTube link or 11-character video ID.');
      }
      if (draft.title.trim().length < 2) {
        throw new Error('Lesson title must be at least 2 characters.');
      }
      if (!resolvedCategory) {
        throw new Error('Select or enter a Stage Academy category.');
      }
      if (draft.instructor.trim().length < 2) {
        throw new Error('Instructor or channel credit is required.');
      }

      const tags = draft.tagsInput
        .split(',')
        .map((t) => t.trim())
        .filter(Boolean)
        .slice(0, 12);

      const payload = {
        youtubeUrlOrId: draft.youtubeUrlOrId.trim(),
        title: draft.title.trim(),
        ...buildOptionalStageVideoSlugPayload(draft.slug),
        category: resolvedCategory,
        instructor: draft.instructor.trim(),
        totalSeconds: resolvedDurationSeconds,
        durationLabel: formatSecondsClock(resolvedDurationSeconds),
        viewsLabel: draft.viewsLabel.trim() || 'Stage Academy',
        description: draft.description.trim(),
        isFeatured: draft.isFeatured,
        isLiveStream: draft.isLiveStream,
        startAtSeconds: parsedClient.startAtSeconds,
        tags,
        chapters: normalizedDraftChapters,
        published: draft.published,
      };

      if (draft.id) {
        return videosService.updateVideo(selectedEditionId!, draft.id, payload);
      }
      return videosService.createVideo(selectedEditionId!, payload);
    },
    onSuccess: async (saved) => {
      await invalidateVideos();
      setStudioOpen(false);
      notify({
        title: draft.id ? 'Stage lesson updated' : 'Stage lesson added',
        description: `"${saved.title}" is now ${saved.published ? 'live in Contestant Mobile' : 'saved as draft'}.`,
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'Save failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const quickToggleMutation = useMutation({
    mutationFn: ({
      videoId,
      patch,
    }: {
      videoId: string;
      patch: { published?: boolean; isFeatured?: boolean };
    }) => videosService.updateVideo(selectedEditionId!, videoId, patch),
    onSuccess: async (updated, vars) => {
      await invalidateVideos();
      const actionLabel =
        vars.patch.isFeatured !== undefined
          ? updated.isFeatured
            ? 'Pinned as Featured Hero'
            : 'Removed from Hero Spotlight'
          : updated.published
            ? 'Published to Contestant App'
            : 'Moved to Draft';
      notify({
        title: actionLabel,
        description: updated.title,
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'Quick update failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const reorderMutation = useMutation({
    mutationFn: (orderedIds: string[]) => videosService.reorderVideos(selectedEditionId!, orderedIds),
    onSuccess: async () => {
      await invalidateVideos();
      notify({ title: 'Playlist order saved', tone: 'success' });
    },
    onError: (err) => {
      notify({
        title: 'Could not reorder playlist',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (videoId: string) => videosService.deleteVideo(selectedEditionId!, videoId),
    onSuccess: async () => {
      await invalidateVideos();
      setDeleteTarget(null);
      notify({ title: 'Stage lesson deleted', tone: 'success' });
    },
    onError: (err) => {
      notify({
        title: 'Delete failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const openCreateStudio = () => {
    setDraft(createEmptyDraft());
    setLastResolvedVideoId(null);
    setChapterPasteOpen(false);
    setChapterPasteRaw('');
    setPreviewTab('player');
    setStudioOpen(true);
  };

  const openEditStudio = (video: StageVideoRecord) => {
    setDraft(draftFromRecord(video));
    setLastResolvedVideoId(video.youtubeVideoId);
    setChapterPasteOpen(false);
    setChapterPasteRaw('');
    setPreviewTab('player');
    setStudioOpen(true);
  };

  const handleLinkChange = (value: string) => {
    setDraft((prev) => ({ ...prev, youtubeUrlOrId: value }));
    const parsed = parseYouTubeInput(value);
    if (
      parsed &&
      canManage &&
      selectedEditionId &&
      parsed.youtubeVideoId !== lastResolvedVideoId &&
      value.includes('youtu')
    ) {
      resolveMutation.mutate(value);
    }
  };

  const handleImportDescriptionChapters = () => {
    const imported = parseDescriptionChapters(chapterPasteRaw, resolvedDurationSeconds);
    if (imported.length === 0) {
      notify({
        title: 'No timestamps detected',
        description: 'Use lines like "00:00 Warm-up" or "02:30 Runway Walk".',
        tone: 'error',
      });
      return;
    }

    setDraft((prev) => ({
      ...prev,
      chapters: imported.map((item, idx) => ({
        key: `imp_${Date.now()}_${idx}`,
        startInput: formatSecondsClock(item.startSeconds),
        title: item.title,
      })),
    }));
    setChapterPasteOpen(false);
    setChapterPasteRaw('');
    notify({
      title: `Imported ${imported.length} chapters`,
      description: 'Timestamps were sorted and sequenced automatically.',
      tone: 'success',
    });
  };

  const handleMoveOrder = (index: number, direction: -1 | 1) => {
    const nextIndex = index + direction;
    if (nextIndex < 0 || nextIndex >= allVideos.length) return;
    const ids = allVideos.map((v) => v.id);
    const [moved] = ids.splice(index, 1);
    ids.splice(nextIndex, 0, moved!);
    reorderMutation.mutate(ids);
  };

  const copyText = (value: string, label: string) => {
    void navigator.clipboard.writeText(value);
    notify({ title: `${label} copied`, description: value, tone: 'info' });
  };

  const featuredVideo = allVideos.find((v) => v.id === summary?.featuredVideoId);

  return (
    <OrganizerAppShell section="Video Academy">
      <PageHeader
        eyebrow={
          selectedEdition ? `${selectedEdition.editionLabel} · STAGE ACADEMY STUDIO` : 'STAGE ACADEMY'
        }
        title="YouTube & Stage Academy Controller"
        description="Add YouTube links, auto-pull titles and channels, author clickable timestamp chapters, pin the Hero Spotlight, and sync playlists directly to Contestant Mobile."
        actions={
          <>
            <Link
              href="/live"
              className="inline-flex items-center gap-2 rounded-[10px] border border-[#E5DCE8] bg-white px-4 py-2.5 text-xs font-semibold text-[#5E4A68] no-underline transition-colors hover:bg-[#F9F6FA]"
            >
              <Radio className="h-4 w-4 text-[#A24B47]" />
              Live Broadcast
            </Link>
            <PermissionGate capability="CONTENT_MANAGE">
              <PrimaryButton onClick={openCreateStudio} disabled={!selectedEditionId}>
                <Plus className="h-4 w-4" />
                Add YouTube Lesson
              </PrimaryButton>
            </PermissionGate>
          </>
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select a pageant edition"
          description="Choose an edition in the header bar to configure its Stage Academy YouTube catalog."
        />
      ) : videosQuery.isLoading ? (
        <div className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
            {[1, 2, 3, 4].map((i) => (
              <LoadingSkeleton key={i} className="h-28" />
            ))}
          </div>
          <LoadingSkeleton className="h-80" />
        </div>
      ) : videosQuery.error ? (
        <ErrorState error={videosQuery.error} onRetry={() => void videosQuery.refetch()} />
      ) : (
        <div className="space-y-5">
          <ResponsiveGrid cols={4}>
            <MetricCard
              title="Curated Lessons"
              value={summary?.totalCount ?? allVideos.length}
              note="Configured for this edition"
              icon={<Film className="h-4 w-4" />}
              tone="violet"
            />
            <MetricCard
              title="Live in Contestant App"
              value={summary?.publishedCount ?? 0}
              note={`${summary?.draftCount ?? 0} draft lessons hidden`}
              icon={<CheckCircle2 className="h-4 w-4" />}
              tone="green"
            />
            <MetricCard
              title="Hero Spotlight"
              value={featuredVideo ? featuredVideo.category : 'Auto'}
              note={featuredVideo ? featuredVideo.title : 'First published video leads hero'}
              icon={<Sparkles className="h-4 w-4" />}
              tone="gold"
            />
            <MetricCard
              title="Interactive Chapters"
              value={summary?.totalChapters ?? 0}
              note="Timestamp jump points across playlist"
              icon={<ListVideo className="h-4 w-4" />}
              tone="neutral"
            />
          </ResponsiveGrid>

          <PanelCard
            title="Stage Academy Playlist & Link Queue"
            subtitle="Reorder lessons, pin one Featured Hero Spotlight, or toggle publish state immediately."
            action={
              <div className="flex flex-wrap items-center gap-2">
                <div className="relative">
                  <Search className="pointer-events-none absolute top-1/2 left-3 h-3.5 w-3.5 -translate-y-1/2 text-[#8B7F90]" />
                  <input
                    type="search"
                    value={searchQuery}
                    onChange={(e) => setSearchQuery(e.target.value)}
                    placeholder="Search title, ID, instructor…"
                    aria-label="Search stage videos"
                    className="w-48 rounded-[10px] border border-[#E5DCE8] bg-white py-2 pr-3 pl-8 text-xs text-[var(--ink)] placeholder:text-[#A095A3] focus:border-[#7955A5] focus:outline-none sm:w-56"
                  />
                </div>
                <SelectField
                  value={categoryFilter}
                  onChange={(e) => setCategoryFilter(e.target.value)}
                  aria-label="Filter by category"
                  className="!w-auto py-2 text-xs"
                >
                  {availableCategories.map((cat) => (
                    <option key={cat} value={cat}>
                      {cat}
                    </option>
                  ))}
                </SelectField>
                <SelectField
                  value={publishedFilter}
                  onChange={(e) => setPublishedFilter(e.target.value as '' | 'true' | 'false')}
                  aria-label="Filter by publish status"
                  className="!w-auto py-2 text-xs"
                >
                  <option value="">All states</option>
                  <option value="true">Published</option>
                  <option value="false">Drafts</option>
                </SelectField>
              </div>
            }
          >
            {allVideos.length === 0 ? (
              <div className="py-6">
                <EmptyState
                  title="No YouTube lessons added yet"
                  description="Paste any YouTube video, Shorts, or Live replay URL to build your Contestant Stage Academy playlist."
                  action={
                    <PermissionGate capability="CONTENT_MANAGE">
                      <PrimaryButton onClick={openCreateStudio}>
                        <Plus className="h-4 w-4" />
                        Add First YouTube Lesson
                      </PrimaryButton>
                    </PermissionGate>
                  }
                />
              </div>
            ) : filteredVideos.length === 0 ? (
              <EmptyState
                title="No matching videos"
                description="Clear or relax your search query and filters to view playlist items."
              />
            ) : (
              <div className="space-y-3">
                {isFiltered && (
                  <AlertBanner tone="info" title="Filtered view">
                    Reordering arrows are paused while filters or search are active. Reset filters to adjust playlist order.
                  </AlertBanner>
                )}

                {filteredVideos.map((video, idx) => (
                  <article
                    key={video.id}
                    className="flex flex-col gap-4 rounded-xl border border-[#ECE4F0] bg-[#FCFAFD] p-3.5 transition-colors hover:border-[#D7C7E3] lg:flex-row lg:items-center lg:justify-between"
                  >
                    <div className="flex min-w-0 flex-1 flex-col gap-3.5 sm:flex-row sm:items-start">
                      {/* Order Controls */}
                      {canManage && !isFiltered && (
                        <div className="flex flex-row gap-1 sm:flex-col sm:pt-1">
                          <button
                            type="button"
                            onClick={() => handleMoveOrder(idx, -1)}
                            disabled={idx === 0 || reorderMutation.isPending}
                            title="Move up"
                            aria-label={`Move ${video.title} up`}
                            className="flex h-7 w-7 items-center justify-center rounded-lg border border-[#E5DCE8] bg-white text-[#5E4A68] hover:bg-[#F4EEF8] disabled:opacity-35"
                          >
                            <ArrowUp className="h-3.5 w-3.5" />
                          </button>
                          <button
                            type="button"
                            onClick={() => handleMoveOrder(idx, 1)}
                            disabled={idx === filteredVideos.length - 1 || reorderMutation.isPending}
                            title="Move down"
                            aria-label={`Move ${video.title} down`}
                            className="flex h-7 w-7 items-center justify-center rounded-lg border border-[#E5DCE8] bg-white text-[#5E4A68] hover:bg-[#F4EEF8] disabled:opacity-35"
                          >
                            <ArrowDown className="h-3.5 w-3.5" />
                          </button>
                        </div>
                      )}

                      {/* YouTube Thumbnail Preview */}
                      <button
                        type="button"
                        onClick={() => openEditStudio(video)}
                        className="group relative h-28 w-full shrink-0 overflow-hidden rounded-xl border border-[#E5DCE8] bg-[#1A1730] text-left sm:w-48"
                      >
                        <img
                          src={video.thumbnailUrl}
                          alt={video.title}
                          className="h-full w-full object-cover transition-transform duration-300 group-hover:scale-105"
                        />
                        <div className="absolute inset-0 bg-gradient-to-t from-black/75 via-black/15 to-transparent" />
                        <span className="absolute right-2 bottom-2 rounded-md bg-black/80 px-1.5 py-0.5 text-[10px] font-bold text-white tabular-nums">
                          {video.durationLabel}
                        </span>
                        {video.isLiveStream && (
                          <span className="absolute top-2 left-2 rounded-full bg-[#B3261E] px-2 py-0.5 text-[9px] font-bold tracking-wider text-white uppercase">
                            Live / Replay
                          </span>
                        )}
                      </button>

                      {/* Metadata */}
                      <div className="min-w-0 flex-1 space-y-1.5">
                        <div className="flex flex-wrap items-center gap-2">
                          <StatusBadge
                            status={video.published ? 'APPROVED' : 'DRAFT'}
                            label={video.published ? 'Published' : 'Draft'}
                          />
                          {video.isFeatured && (
                            <span className="inline-flex items-center gap-1 rounded-full border border-[#ECDABA] bg-[#F8EFDF] px-2.5 py-0.5 text-[10px] font-bold text-[#946A2C]">
                              <Star className="h-3 w-3 fill-[#C9A24D] text-[#C9A24D]" />
                              Hero Spotlight
                            </span>
                          )}
                          <span className="rounded-full bg-[#F1EBF7] px-2.5 py-0.5 text-[10px] font-semibold text-[#6E4A97]">
                            {video.category}
                          </span>
                          <span className="text-[11px] font-medium text-[#7A6B82]">
                            {video.chapters.length} chapter{video.chapters.length === 1 ? '' : 's'}
                          </span>
                        </div>

                        <h3 className="font-editorial m-0 truncate text-lg font-semibold text-[var(--ink)]">
                          {video.title}
                        </h3>

                        <p className="m-0 line-clamp-2 text-xs text-[var(--muted)]">
                          {video.description || 'No description provided yet.'}
                        </p>

                        <div className="flex flex-wrap items-center gap-x-4 gap-y-1 pt-0.5 text-[11px] text-[#6B5D73]">
                          <span>
                            Instructor: <strong className="font-semibold text-[var(--ink)]">{video.instructor}</strong>
                          </span>
                          <button
                            type="button"
                            onClick={() => copyText(video.youtubeVideoId, 'YouTube ID')}
                            className="inline-flex items-center gap-1 font-mono text-[11px] text-[#7955A5] hover:underline"
                          >
                            ID: {video.youtubeVideoId}
                            <Copy className="h-3 w-3" />
                          </button>
                          <a
                            href={video.watchUrl}
                            target="_blank"
                            rel="noreferrer"
                            className="inline-flex items-center gap-1 font-medium text-[#6E4A97] no-underline hover:underline"
                          >
                            YouTube <ExternalLink className="h-3 w-3" />
                          </a>
                          <span className="text-[#918298]">
                            Updated {formatIstDateTime(video.updatedAt)}
                          </span>
                        </div>

                        {video.tags.length > 0 && (
                          <div className="flex flex-wrap gap-1.5 pt-1">
                            {video.tags.map((tag) => (
                              <span
                                key={tag}
                                className="rounded-md border border-[#E9DFEE] bg-white px-2 py-0.5 text-[10px] font-medium text-[#5E4A68]"
                              >
                                #{tag}
                              </span>
                            ))}
                          </div>
                        )}
                      </div>
                    </div>

                    {/* Per-item Organizer Controller Actions */}
                    <PermissionGate capability="CONTENT_MANAGE">
                      <div className="flex flex-wrap items-center gap-2 lg:shrink-0">
                        <SecondaryButton
                          className="px-3 py-1.5 text-[11px]"
                          disabled={quickToggleMutation.isPending}
                          onClick={() =>
                            quickToggleMutation.mutate({
                              videoId: video.id,
                              patch: { isFeatured: !video.isFeatured },
                            })
                          }
                        >
                          <Star
                            className={`h-3.5 w-3.5 ${
                              video.isFeatured
                                ? 'fill-[#C9A24D] text-[#C9A24D]'
                                : 'text-[#8B7F90]'
                            }`}
                          />
                          {video.isFeatured ? 'Spotlighted' : 'Spotlight'}
                        </SecondaryButton>

                        <SecondaryButton
                          className="px-3 py-1.5 text-[11px]"
                          disabled={quickToggleMutation.isPending}
                          onClick={() =>
                            quickToggleMutation.mutate({
                              videoId: video.id,
                              patch: { published: !video.published },
                            })
                          }
                        >
                          <Eye className="h-3.5 w-3.5" />
                          {video.published ? 'Unpublish' : 'Publish'}
                        </SecondaryButton>

                        <SecondaryButton
                          className="px-3 py-1.5 text-[11px]"
                          onClick={() => openEditStudio(video)}
                        >
                          <Edit3 className="h-3.5 w-3.5" />
                          Edit
                        </SecondaryButton>

                        <button
                          type="button"
                          onClick={() => setDeleteTarget(video)}
                          aria-label={`Delete ${video.title}`}
                          className="flex h-8 w-8 items-center justify-center rounded-[10px] border border-[#ECCAC8] bg-[#FFF8F8] text-[#A24B47] transition-colors hover:bg-[#FBEAEA]"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      </div>
                    </PermissionGate>
                  </article>
                ))}
              </div>
            )}
          </PanelCard>
        </div>
      )}

      {/* Smart Stage Video Studio Modal */}
      <ModalDialog
        open={studioOpen}
        onClose={() => setStudioOpen(false)}
        title={draft.id ? 'Edit Stage Academy Video' : 'Add YouTube Lesson'}
        eyebrow="SMART VIDEO STUDIO · CONTENT_MANAGE"
        description="Paste any YouTube watch, Shorts, Live, or youtu.be link. Chapters and mobile preview sync live."
        maxWidthClass="max-w-5xl"
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            saveMutation.mutate();
          }}
          className="grid grid-cols-1 gap-6 lg:grid-cols-[1.2fr_0.95fr]"
        >
          {/* Left: Smart Metadata & Chapter Editor */}
          <div className="space-y-4">
            <div className="rounded-xl border border-[#E4D7EE] bg-[#FAF6FE] p-4 space-y-3">
              <FormField
                label="YouTube Link or 11-Character Video ID"
                htmlFor="studio-yt-url"
                required
                hint={
                  parsedClient
                    ? `Detected ID: ${parsedClient.youtubeVideoId}${parsedClient.startAtSeconds > 0 ? ` · Starts at ${formatSecondsClock(parsedClient.startAtSeconds)}` : ''}${parsedClient.isShortsHint ? ' · Shorts format' : ''}`
                    : 'Supports youtube.com/watch?v=..., youtu.be/..., /shorts/..., /live/..., or video ID.'
                }
                error={
                  draft.youtubeUrlOrId.trim() && !parsedClient
                    ? 'Enter a valid YouTube link or 11-character ID.'
                    : undefined
                }
              >
                <div className="flex flex-col gap-2 sm:flex-row">
                  <TextInput
                    id="studio-yt-url"
                    required
                    placeholder="https://www.youtube.com/watch?v=M7lc1UVf-VE"
                    value={draft.youtubeUrlOrId}
                    onChange={(e) => handleLinkChange(e.target.value)}
                  />
                  <SecondaryButton
                    type="button"
                    disabled={!parsedClient || resolveMutation.isPending}
                    onClick={() => resolveMutation.mutate(draft.youtubeUrlOrId)}
                    className="shrink-0 whitespace-nowrap"
                  >
                    <Wand2 className="h-3.5 w-3.5 text-[#7955A5]" />
                    {resolveMutation.isPending ? 'Analyzing…' : 'Auto-Fetch Info'}
                  </SecondaryButton>
                </div>
              </FormField>
            </div>

            <FormField label="Lesson title" htmlFor="studio-title" required>
              <TextInput
                id="studio-title"
                required
                placeholder="Mastering the Crown Runway Walk & Poise"
                value={draft.title}
                onChange={(e) => setDraft((p) => ({ ...p, title: e.target.value }))}
              />
            </FormField>

            <FormField
              label="Slug (optional)"
              htmlFor="studio-slug"
              hint="Used in the video URL. Leave blank during creation to use the backend-generated slug."
            >
              <TextInput
                id="studio-slug"
                maxLength={90}
                placeholder="runway-poise-masterclass"
                value={draft.slug}
                onChange={(e) => setDraft((p) => ({ ...p, slug: e.target.value }))}
              />
            </FormField>

            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <FormField label="Category" htmlFor="studio-cat" required>
                <SelectField
                  id="studio-cat"
                  value={draft.category}
                  onChange={(e) => setDraft((p) => ({ ...p, category: e.target.value }))}
                >
                  {STAGE_VIDEO_CATEGORIES.map((cat) => (
                    <option key={cat} value={cat}>
                      {cat}
                    </option>
                  ))}
                  <option value="__CUSTOM__">Custom category…</option>
                </SelectField>
              </FormField>

              <FormField label="Instructor / Mentor" htmlFor="studio-instructor" required>
                <TextInput
                  id="studio-instructor"
                  required
                  placeholder="Kavya Menon · Miss Karnataka Coach"
                  value={draft.instructor}
                  onChange={(e) => setDraft((p) => ({ ...p, instructor: e.target.value }))}
                />
              </FormField>
            </div>

            {draft.category === '__CUSTOM__' && (
              <FormField label="Custom category name" htmlFor="studio-custom-cat" required>
                <TextInput
                  id="studio-custom-cat"
                  required
                  placeholder="e.g. Regional Round Briefings"
                  value={draft.customCategory}
                  onChange={(e) => setDraft((p) => ({ ...p, customCategory: e.target.value }))}
                />
              </FormField>
            )}

            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <FormField
                label="Duration (MM:SS or HH:MM:SS)"
                htmlFor="studio-duration"
                hint={`Computed: ${resolvedDurationSeconds} seconds`}
              >
                <TextInput
                  id="studio-duration"
                  placeholder="14:20"
                  value={draft.durationInput}
                  onChange={(e) => setDraft((p) => ({ ...p, durationInput: e.target.value }))}
                />
              </FormField>

              <FormField label="Display badge / Views label" htmlFor="studio-views">
                <TextInput
                  id="studio-views"
                  placeholder="12.4K views · Must Watch"
                  value={draft.viewsLabel}
                  onChange={(e) => setDraft((p) => ({ ...p, viewsLabel: e.target.value }))}
                />
              </FormField>
            </div>

            <FormField label="Skill tags (comma separated)" htmlFor="studio-tags">
              <TextInput
                id="studio-tags"
                placeholder="Posture, Runway Turns, Stage Presence"
                value={draft.tagsInput}
                onChange={(e) => setDraft((p) => ({ ...p, tagsInput: e.target.value }))}
              />
            </FormField>

            <FormField label="Lesson description" htmlFor="studio-desc">
              <TextAreaField
                id="studio-desc"
                rows={3}
                placeholder="What contestants will learn and how it impacts round scoring…"
                value={draft.description}
                onChange={(e) => setDraft((p) => ({ ...p, description: e.target.value }))}
              />
            </FormField>

            {/* Publication & Spotlight Toggles */}
            <div className="grid grid-cols-1 gap-2 rounded-xl border border-[#ECE4F0] bg-[#FCFAFD] p-3.5 sm:grid-cols-3">
              <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-[var(--ink)]">
                <input
                  type="checkbox"
                  checked={draft.published}
                  onChange={(e) => setDraft((p) => ({ ...p, published: e.target.checked }))}
                  className="accent-[#7955A5]"
                />
                <span>Published in app</span>
              </label>

              <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-[var(--ink)]">
                <input
                  type="checkbox"
                  checked={draft.isFeatured}
                  onChange={(e) => setDraft((p) => ({ ...p, isFeatured: e.target.checked }))}
                  className="accent-[#C9A24D]"
                />
                <span>Featured spotlight</span>
              </label>

              <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-[var(--ink)]">
                <input
                  type="checkbox"
                  checked={draft.isLiveStream}
                  onChange={(e) => setDraft((p) => ({ ...p, isLiveStream: e.target.checked }))}
                  className="accent-[#B3261E]"
                />
                <span>Live replay badge</span>
              </label>
            </div>

            {/* Smart Timestamped Chapter Editor */}
            <div className="space-y-3 rounded-xl border border-[#ECE4F0] bg-[#FCFAFD] p-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <h3 className="font-editorial m-0 text-base font-semibold text-[var(--ink)]">
                    Interactive Video Chapters
                  </h3>
                  <p className="m-0 text-[11px] text-[var(--muted)]">
                    Contestants tap these timestamps in the mobile player to jump directly to key moments.
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <SecondaryButton
                    type="button"
                    onClick={() => setChapterPasteOpen((o) => !o)}
                    className="px-2.5 py-1.5 text-[11px]"
                  >
                    <Wand2 className="h-3 w-3 text-[#7955A5]" />
                    Paste YouTube Timestamps
                  </SecondaryButton>
                  <SecondaryButton
                    type="button"
                    onClick={() =>
                      setDraft((p) => ({
                        ...p,
                        chapters: [
                          ...p.chapters,
                          {
                            key: `ch_${Date.now()}`,
                            startInput: formatSecondsClock(
                              Math.min(
                                resolvedDurationSeconds - 30,
                                (p.chapters.length || 1) * 120,
                              ),
                            ),
                            title: '',
                          },
                        ],
                      }))
                    }
                    className="px-2.5 py-1.5 text-[11px]"
                  >
                    <Plus className="h-3 w-3" />
                    Chapter
                  </SecondaryButton>
                </div>
              </div>

              {chapterPasteOpen && (
                <div className="space-y-2 rounded-lg border border-[#DECFF0] bg-white p-3">
                  <TextAreaField
                    rows={4}
                    placeholder={'00:00 Warm-up & Breathing\n02:15 Stage Turns & Pose\n06:40 Q&A Confidence Tips'}
                    value={chapterPasteRaw}
                    onChange={(e) => setChapterPasteRaw(e.target.value)}
                  />
                  <div className="flex justify-end gap-2">
                    <SecondaryButton
                      type="button"
                      onClick={() => setChapterPasteOpen(false)}
                      className="px-2.5 py-1 text-[11px]"
                    >
                      Close
                    </SecondaryButton>
                    <PrimaryButton
                      type="button"
                      onClick={handleImportDescriptionChapters}
                      className="px-3 py-1 text-[11px]"
                    >
                      Import Chapters
                    </PrimaryButton>
                  </div>
                </div>
              )}

              <div className="space-y-2">
                {draft.chapters.map((row, rowIndex) => (
                  <div key={row.key} className="flex items-center gap-2">
                    <div className="relative w-24 shrink-0">
                      <Clock className="pointer-events-none absolute top-1/2 left-2.5 h-3 w-3 -translate-y-1/2 text-[#8B7F90]" />
                      <TextInput
                        value={row.startInput}
                        onChange={(e) => {
                          const val = e.target.value;
                          setDraft((p) => ({
                            ...p,
                            chapters: p.chapters.map((c, i) =>
                              i === rowIndex ? { ...c, startInput: val } : c,
                            ),
                          }));
                        }}
                        placeholder="00:00"
                        aria-label={`Chapter ${rowIndex + 1} start timestamp`}
                        className="pl-7 py-2 font-mono text-xs"
                      />
                    </div>
                    <TextInput
                      value={row.title}
                      onChange={(e) => {
                        const val = e.target.value;
                        setDraft((p) => ({
                          ...p,
                          chapters: p.chapters.map((c, i) =>
                            i === rowIndex ? { ...c, title: val } : c,
                          ),
                        }));
                      }}
                      placeholder="Chapter title (e.g. Posture & Turns)"
                      aria-label={`Chapter ${rowIndex + 1} title`}
                      className="py-2 text-xs"
                    />
                    <button
                      type="button"
                      onClick={() =>
                        setDraft((p) => ({
                          ...p,
                          chapters: p.chapters.filter((_, i) => i !== rowIndex),
                        }))
                      }
                      aria-label={`Remove chapter ${rowIndex + 1}`}
                      className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-[#E5DCE8] bg-white text-[#8B7F90] hover:text-[#A24B47]"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                    </button>
                  </div>
                ))}
              </div>
            </div>
          </div>

          {/* Right: Interactive Player + Mobile Pastel Couture Preview */}
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <span className="text-xs font-bold tracking-wider text-[#6E4A97] uppercase">
                Live Studio Preview
              </span>
              <div className="inline-flex rounded-lg border border-[#E5DCE8] bg-[#F7F4FC] p-0.5 text-[11px] font-semibold">
                <button
                  type="button"
                  onClick={() => setPreviewTab('player')}
                  className={`rounded-md px-2.5 py-1 transition-colors ${
                    previewTab === 'player'
                      ? 'bg-[#28192F] text-white'
                      : 'text-[#65556E] hover:text-[#28192F]'
                  }`}
                >
                  YouTube Player
                </button>
                <button
                  type="button"
                  onClick={() => setPreviewTab('mobile')}
                  className={`rounded-md px-2.5 py-1 transition-colors ${
                    previewTab === 'mobile'
                      ? 'bg-[#28192F] text-white'
                      : 'text-[#65556E] hover:text-[#28192F]'
                  }`}
                >
                  Mobile Card
                </button>
              </div>
            </div>

            {previewTab === 'player' ? (
              parsedClient ? (
                <div className="space-y-3">
                  <div className="aspect-video overflow-hidden rounded-2xl border border-[#DECFF0] bg-black shadow-sm">
                    <iframe
                      key={parsedClient.embedUrl}
                      src={parsedClient.embedUrl}
                      title={draft.title || 'Stage Academy Preview'}
                      allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
                      allowFullScreen
                      className="h-full w-full border-0"
                    />
                  </div>
                  <div className="rounded-xl border border-[#ECE4F0] bg-[#FAF6FE] p-3 text-[11px] text-[#5E4A68]">
                    <div className="flex items-center justify-between gap-2">
                      <span className="font-semibold text-[var(--ink)]">
                        {parsedClient.watchUrl}
                      </span>
                      <a
                        href={parsedClient.watchUrl}
                        target="_blank"
                        rel="noreferrer"
                        className="inline-flex items-center gap-1 font-semibold text-[#7955A5] no-underline hover:underline"
                      >
                        Open <ExternalLink className="h-3 w-3" />
                      </a>
                    </div>
                  </div>
                </div>
              ) : (
                <div className="flex aspect-video flex-col items-center justify-center gap-2 rounded-2xl border border-dashed border-[#DFD2EC] bg-[#F7F4FC] p-6 text-center text-xs text-[var(--muted)]">
                  <Tv className="h-8 w-8 text-[#8874CB]" />
                  <span>
                    Paste a valid YouTube link or video ID on the left to preview playback instantly.
                  </span>
                </div>
              )
            ) : (
              /* Pastel Couture Mobile Card Preview */
              <div className="rounded-[28px] border border-[#E6DDF8] bg-[#F7F4FC] p-4 shadow-inner">
                <div className="overflow-hidden rounded-[22px] border border-white bg-white/90 shadow-md">
                  <div className="relative h-44 w-full bg-[#1A1730]">
                    {parsedClient ? (
                      <img
                        src={parsedClient.thumbnailUrl}
                        alt={draft.title || 'Lesson thumbnail'}
                        className="h-full w-full object-cover"
                      />
                    ) : (
                      <div className="flex h-full items-center justify-center text-xs text-white/60">
                        YouTube Thumbnail Preview
                      </div>
                    )}
                    <div className="absolute inset-0 bg-gradient-to-t from-[#1A1730]/85 via-transparent to-transparent" />
                    <div className="absolute top-3 left-3 flex items-center gap-1.5">
                      {draft.isFeatured && (
                        <span className="rounded-full bg-[#D7B982] px-2.5 py-0.5 text-[9px] font-bold tracking-wider text-[#1A1730] uppercase">
                          Featured
                        </span>
                      )}
                      {draft.isLiveStream && (
                        <span className="rounded-full bg-[#F26B5E] px-2.5 py-0.5 text-[9px] font-bold tracking-wider text-white uppercase">
                          Live
                        </span>
                      )}
                    </div>
                    <span className="absolute right-3 bottom-3 rounded-full bg-black/75 px-2.5 py-1 text-[10px] font-bold text-white tabular-nums">
                      {formatSecondsClock(resolvedDurationSeconds)}
                    </span>
                  </div>
                  <div className="space-y-2 p-4">
                    <div className="flex items-center justify-between gap-2">
                      <span className="text-[10px] font-extrabold tracking-widest text-[#8874CB] uppercase">
                        {resolvedCategory || 'Category'}
                      </span>
                      <span className="text-[11px] font-medium text-[#5E5776]">
                        {draft.viewsLabel || 'Stage Academy'}
                      </span>
                    </div>
                    <h4 className="font-editorial m-0 text-xl leading-snug font-semibold text-[#1A1730]">
                      {draft.title || 'Your Lesson Title Here'}
                    </h4>
                    <p className="m-0 text-xs text-[#5E5776]">
                      with {draft.instructor || 'Mentor Name'}
                    </p>
                    {normalizedDraftChapters.length > 0 && (
                      <div className="mt-2 space-y-1 border-t border-[#EEE7F8] pt-2.5">
                        <p className="m-0 text-[10px] font-bold tracking-wider text-[#8874CB] uppercase">
                          Chapters ({normalizedDraftChapters.length})
                        </p>
                        {normalizedDraftChapters.slice(0, 4).map((ch, i) => (
                          <div
                            key={`${ch.title}_${i}`}
                            className="flex items-center justify-between text-[11px] text-[#1A1730]"
                          >
                            <span className="truncate">{ch.title}</span>
                            <span className="font-mono text-[10px] text-[#8874CB]">
                              {formatSecondsClock(ch.startSeconds)}
                            </span>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                </div>
              </div>
            )}

            <FormActions className="border-t border-[#EFE8F3] pt-4">
              <SecondaryButton type="button" onClick={() => setStudioOpen(false)}>
                Cancel
              </SecondaryButton>
              <PrimaryButton
                type="submit"
                disabled={saveMutation.isPending || !parsedClient}
              >
                <CheckCircle2 className="h-4 w-4" />
                {saveMutation.isPending
                  ? 'Saving…'
                  : draft.id
                    ? 'Save Video Changes'
                    : 'Publish to Stage Academy'}
              </PrimaryButton>
            </FormActions>
          </div>
        </form>
      </ModalDialog>

      <ConfirmDialog
        open={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        onConfirm={() => {
          if (deleteTarget) {
            deleteMutation.mutate(deleteTarget.id);
          }
        }}
        title="Delete Stage Academy Video?"
        description={
          deleteTarget
            ? `"${deleteTarget.title}" will be permanently removed from ${selectedEdition?.editionLabel ?? 'this edition'} and hidden from Contestant Mobile.`
            : ''
        }
        confirmLabel="Delete Video"
        destructive
        loading={deleteMutation.isPending}
      />
    </OrganizerAppShell>
  );
}
