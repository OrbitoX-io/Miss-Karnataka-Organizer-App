import { extractYouTubeVideoId } from './format';

export const STAGE_VIDEO_CATEGORIES = [
  'Runway & Poise',
  'Judges Q&A',
  'Portfolio & Camera',
  'Winner Stories',
  'Grooming & Styling',
  'Auditions & Replays',
] as const;

export interface ParsedYouTubeClientMeta {
  youtubeVideoId: string;
  startAtSeconds: number;
  isShortsHint: boolean;
  isLiveHint: boolean;
  watchUrl: string;
  embedUrl: string;
  thumbnailUrl: string;
}

export interface ParsedChapterDraft {
  title: string;
  startSeconds: number;
  endSeconds: number;
}

export function parseClockToSeconds(raw: string): number | null {
  const trimmed = raw.trim().toLowerCase();
  if (!trimmed) return null;

  if (/^\d+$/.test(trimmed)) {
    return Number.parseInt(trimmed, 10);
  }

  if (/^\d+:\d{1,2}(?::\d{1,2})?$/.test(trimmed)) {
    const parts = trimmed.split(':').map((p) => Number.parseInt(p, 10));
    if (parts.length === 2) return parts[0]! * 60 + parts[1]!;
    if (parts.length === 3) return parts[0]! * 3600 + parts[1]! * 60 + parts[2]!;
  }

  const hms = trimmed.match(/^(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s?)?$/);
  if (hms && (hms[1] || hms[2] || hms[3])) {
    return (
      Number.parseInt(hms[1] ?? '0', 10) * 3600 +
      Number.parseInt(hms[2] ?? '0', 10) * 60 +
      Number.parseInt(hms[3] ?? '0', 10)
    );
  }

  return null;
}

export function formatSecondsClock(totalSeconds: number): string {
  const safe = Math.max(0, Math.round(totalSeconds));
  const hours = Math.floor(safe / 3600);
  const mins = Math.floor((safe % 3600) / 60);
  const secs = safe % 60;
  const pad = (v: number) => String(v).padStart(2, '0');
  if (hours > 0) return `${hours}:${pad(mins)}:${pad(secs)}`;
  return `${pad(mins)}:${pad(secs)}`;
}

export function parseYouTubeInput(raw: string): ParsedYouTubeClientMeta | null {
  const id = extractYouTubeVideoId(raw);
  if (!id) return null;

  let startAtSeconds = 0;
  let isShortsHint = false;
  let isLiveHint = false;

  const trimmed = raw.trim();
  if (trimmed !== id) {
    try {
      const candidate = /^https?:\/\//i.test(trimmed) ? trimmed : `https://${trimmed}`;
      const url = new URL(candidate);
      const rawStart =
        url.searchParams.get('t') ??
        url.searchParams.get('start') ??
        url.searchParams.get('time_continue');
      startAtSeconds = parseClockToSeconds(rawStart ?? '') ?? 0;
      isShortsHint = url.pathname.includes('/shorts/');
      isLiveHint = url.pathname.includes('/live/');
    } catch {
      // ignore URL hint parse failures when ID already validated
    }
  }

  const startSuffix = startAtSeconds > 0 ? `&t=${startAtSeconds}s` : '';
  const embedStart = startAtSeconds > 0 ? `?start=${startAtSeconds}&rel=0` : '?rel=0';
  return {
    youtubeVideoId: id,
    startAtSeconds,
    isShortsHint,
    isLiveHint,
    watchUrl: `https://www.youtube.com/watch?v=${id}${startSuffix}`,
    embedUrl: `https://www.youtube-nocookie.com/embed/${id}${embedStart}`,
    thumbnailUrl: `https://img.youtube.com/vi/${id}/hqdefault.jpg`,
  };
}

/**
 * Parses multiline YouTube description timestamps such as:
 * "00:00 Warm-up\n02:15 - Ramp walk posture\n05:40 Judges Q&A"
 */
export function parseDescriptionChapters(
  rawText: string,
  totalSeconds: number,
): ParsedChapterDraft[] {
  const lines = rawText
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);

  const rawItems: Array<{ startSeconds: number; title: string }> = [];
  for (const line of lines) {
    const match = line.match(
      /^(\d{1,2}:\d{2}(?::\d{2})?)\s*(?:[-–—:|•]\s*|\s+)(.+)$/,
    );
    if (!match) continue;
    const sec = parseClockToSeconds(match[1]!);
    const title = match[2]!.trim();
    if (sec !== null && title.length > 0) {
      rawItems.push({ startSeconds: sec, title });
    }
  }

  rawItems.sort((a, b) => a.startSeconds - b.startSeconds);

  return rawItems.map((item, idx) => {
    const nextStart = rawItems[idx + 1]?.startSeconds;
    const endSeconds =
      nextStart && nextStart > item.startSeconds
        ? nextStart
        : Math.max(item.startSeconds + 30, totalSeconds);
    return {
      title: item.title,
      startSeconds: item.startSeconds,
      endSeconds,
    };
  });
}
