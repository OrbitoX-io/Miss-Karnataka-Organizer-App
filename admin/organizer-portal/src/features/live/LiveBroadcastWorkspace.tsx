'use client';

import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Radio, Tv } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { livestreamService } from '../../services/livestream.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { BroadcastRecord } from '../../services/api/types';
import { extractYouTubeVideoId, formatIstDateTime } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { AlertBanner, EmptyState, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DateField,
  FormActions,
  FormField,
  PrimaryButton,
  SelectField,
  TextInput
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

const BROADCAST_STATES: BroadcastRecord['state'][] = [
  'DRAFT',
  'SCHEDULED',
  'LIVE',
  'ENDED',
  'REPLAY_AVAILABLE'
];

function toLocalInput(iso: string | null): string {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function LiveBroadcastWorkspace() {
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [title, setTitle] = useState('');
  const [rawUrlOrId, setRawUrlOrId] = useState('');
  const [state, setState] = useState<BroadcastRecord['state']>('DRAFT');
  const [plannedStartAt, setPlannedStartAt] = useState('');

  const broadcastQuery = useQuery({
    queryKey: ['public', 'broadcast', selectedEditionId],
    queryFn: () => livestreamService.getBroadcast(selectedEditionId!),
    enabled: Boolean(selectedEditionId)
  });

  useEffect(() => {
    const b = broadcastQuery.data;
    if (!b) return;
    setTitle(b.title);
    setRawUrlOrId(b.youtubeVideoId);
    setState(b.state);
    setPlannedStartAt(toLocalInput(b.plannedStartAt));
  }, [broadcastQuery.data]);

  const parsedVideoId = extractYouTubeVideoId(rawUrlOrId);

  const upsertMutation = useMutation({
    mutationFn: () => {
      if (!parsedVideoId) {
        throw new Error('Provide a valid 11-character YouTube video ID or YouTube Live URL.');
      }
      return livestreamService.upsertBroadcast(selectedEditionId!, {
        youtubeVideoId: parsedVideoId,
        title: title.trim(),
        state,
        plannedStartAt: plannedStartAt ? new Date(plannedStartAt).toISOString() : undefined
      });
    },
    onSuccess: async (saved) => {
      await queryClient.invalidateQueries({ queryKey: ['public', 'broadcast', selectedEditionId] });
      notify({
        title: `Broadcast updated (${saved.state})`,
        description: `Video ID: ${saved.youtubeVideoId}`,
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Broadcast update failed', description: getErrorMessage(err), tone: 'error' })
  });

  const liveRecord = broadcastQuery.data;

  return (
    <OrganizerAppShell section="Live Broadcast">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · LIVE OPERATIONS` : 'BROADCAST'}
        title="Live Broadcast Control"
        description="Configure the official YouTube Live stream URL, broadcast lifecycle state, and replay availability."
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to configure its live broadcast."
        />
      ) : broadcastQuery.isLoading ? (
        <LoadingSkeleton className="h-72" />
      ) : broadcastQuery.error ? (
        <ErrorState error={broadcastQuery.error} onRetry={() => void broadcastQuery.refetch()} />
      ) : (
        <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1fr_1.1fr]">
          <PanelCard
            title="Stream configuration"
            subtitle="Authoritative broadcast state is persisted and audited by the backend."
            action={
              <StatusBadge
                status={liveRecord?.state || 'DRAFT'}
                label={`Backend state: ${liveRecord?.state || 'NOT CONFIGURED'}`}
              />
            }
          >
            <form
              onSubmit={(e) => {
                e.preventDefault();
                upsertMutation.mutate();
              }}
              className="space-y-4"
            >
              <FormField label="Broadcast title" htmlFor="live-title" required>
                <TextInput
                  id="live-title"
                  required
                  placeholder="Miss Karnataka 2027 Grand Finale"
                  value={title}
                  onChange={(e) => setTitle(e.target.value)}
                />
              </FormField>

              <FormField
                label="YouTube Video ID or Stream URL"
                htmlFor="live-url"
                hint={
                  parsedVideoId
                    ? `Validated YouTube ID: ${parsedVideoId}`
                    : 'Paste full YouTube URL (youtube.com/watch?v=... or youtu.be/...) or 11-character video ID.'
                }
                error={rawUrlOrId && !parsedVideoId ? 'Invalid YouTube URL or 11-char video ID.' : undefined}
                required
              >
                <TextInput
                  id="live-url"
                  required
                  placeholder="https://www.youtube.com/watch?v=dQw4w9WgXcQ"
                  value={rawUrlOrId}
                  onChange={(e) => setRawUrlOrId(e.target.value)}
                />
              </FormField>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <FormField label="Broadcast state" htmlFor="live-state" required>
                  <SelectField
                    id="live-state"
                    value={state}
                    onChange={(e) => setState(e.target.value as BroadcastRecord['state'])}
                  >
                    {BROADCAST_STATES.map((s) => (
                      <option key={s} value={s}>
                        {s}
                      </option>
                    ))}
                  </SelectField>
                </FormField>
                <FormField label="Scheduled start (IST)" htmlFor="live-start">
                  <DateField
                    id="live-start"
                    value={plannedStartAt}
                    onChange={(e) => setPlannedStartAt(e.target.value)}
                  />
                </FormField>
              </div>

              {liveRecord && (
                <p className="m-0 text-[11px] text-[var(--muted)]">
                  Last backend update: {formatIstDateTime(liveRecord.updatedAt)}
                </p>
              )}

              <FormActions>
                <PrimaryButton type="submit" disabled={upsertMutation.isPending || !parsedVideoId}>
                  <Radio className="h-4 w-4" />
                  {upsertMutation.isPending ? 'Saving…' : 'Save Broadcast State'}
                </PrimaryButton>
              </FormActions>
            </form>
          </PanelCard>

          <PanelCard
            title="Player preview"
            subtitle="Preview reflects the validated YouTube ID; backend state controls public visibility."
          >
            {parsedVideoId ? (
              <div className="space-y-3">
                <div className="aspect-video overflow-hidden rounded-xl border border-[var(--line)] bg-black">
                  <iframe
                    src={`https://www.youtube-nocookie.com/embed/${parsedVideoId}`}
                    title={title || 'Miss Karnataka Broadcast Preview'}
                    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
                    allowFullScreen
                    className="h-full w-full border-0"
                  />
                </div>
                {liveRecord?.state !== 'LIVE' && (
                  <AlertBanner tone="info" title="Not currently LIVE">
                    Saving a stream URL does not mark the event LIVE. Set state to{' '}
                    <code>LIVE</code> and save when the broadcast begins.
                  </AlertBanner>
                )}
              </div>
            ) : (
              <div className="flex aspect-video flex-col items-center justify-center gap-2 rounded-xl border border-dashed border-[var(--line)] bg-[#FAF7FB] text-center text-xs text-[var(--muted)]">
                <Tv className="h-7 w-7 text-[#8B7F90]" />
                <span>Enter a valid YouTube video ID or URL to preview the embed player.</span>
              </div>
            )}
          </PanelCard>
        </div>
      )}
    </OrganizerAppShell>
  );
}
