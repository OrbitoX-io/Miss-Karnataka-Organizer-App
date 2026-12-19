import { afterEach, describe, expect, it, vi } from 'vitest';
import {
  formatSecondsClock,
  parseClockToSeconds,
  parseDescriptionChapters,
  parseYouTubeInput,
} from '../../src/lib/youtube';
import { registerTokenProvider } from '../../src/services/api/api-client';
import { videosService } from '../../src/services/videos.service';
import type { StageVideoRecord } from '../../src/services/api/types';
import {
  buildOptionalStageVideoSlugPayload,
  createEmptyDraft,
  draftFromRecord,
} from '../../src/features/videos/VideosWorkspace';

function jsonOk(data: unknown) {
  return new Response(
    JSON.stringify({
      data,
      meta: { requestId: 'req_vid', servedAt: '2026-12-16T10:00:00Z' },
    }),
    { status: 200, headers: { 'Content-Type': 'application/json' } },
  );
}

describe('Smart YouTube Studio utilities', () => {
  it('parses standard, short, live, shorts URLs, raw IDs, and start timestamps', () => {
    const watch = parseYouTubeInput('https://www.youtube.com/watch?v=M7lc1UVf-VE&t=1m45s');
    expect(watch?.youtubeVideoId).toBe('M7lc1UVf-VE');
    expect(watch?.startAtSeconds).toBe(105);

    const shorts = parseYouTubeInput('https://www.youtube.com/shorts/aqz-KE-bpKQ');
    expect(shorts?.youtubeVideoId).toBe('aqz-KE-bpKQ');
    expect(shorts?.isShortsHint).toBe(true);

    const live = parseYouTubeInput('https://youtu.be/5qap5aO4i9A?t=30');
    expect(live?.youtubeVideoId).toBe('5qap5aO4i9A');
    expect(live?.startAtSeconds).toBe(30);

    expect(parseYouTubeInput('https://example.com/watch?v=M7lc1UVf-VE')).toBeNull();
  });

  it('imports multiline YouTube description timestamps into sequenced chapters', () => {
    const imported = parseDescriptionChapters(
      '00:00 Warm-up\n02:15 - Runway Posture\n06:30 Finale Turns',
      600,
    );
    expect(imported).toEqual([
      { title: 'Warm-up', startSeconds: 0, endSeconds: 135 },
      { title: 'Runway Posture', startSeconds: 135, endSeconds: 390 },
      { title: 'Finale Turns', startSeconds: 390, endSeconds: 600 },
    ]);
  });

  it('formats and parses clock expressions cleanly', () => {
    expect(parseClockToSeconds('14:20')).toBe(860);
    expect(formatSecondsClock(860)).toBe('14:20');
    expect(formatSecondsClock(3665)).toBe('1:01:05');
  });
});

describe('videosService endpoints', () => {
  describe('Stage Video Studio slug draft payloads', () => {
    const existingVideo = {
      id: 'video-1',
      eventId: 'event-1',
      slug: 'runway-poise-masterclass',
      title: 'Runway Poise',
      published: true,
      sortOrder: 0,
      youtubeVideoId: 'M7lc1UVf-VE',
      sourceUrl: 'https://www.youtube.com/watch?v=M7lc1UVf-VE',
      category: 'Runway & Poise',
      instructor: 'Kavya Menon',
      durationLabel: '10:00',
      totalSeconds: 600,
      viewsLabel: 'Stage Academy',
      description: 'Posture and runway technique',
      isFeatured: false,
      isLiveStream: false,
      startAtSeconds: 0,
      tags: ['Runway', 'Poise'],
      chapters: [],
      watchUrl: 'https://www.youtube.com/watch?v=M7lc1UVf-VE',
      embedUrl: 'https://www.youtube.com/embed/M7lc1UVf-VE',
      thumbnailUrl: 'https://i.ytimg.com/vi/M7lc1UVf-VE/hqdefault.jpg',
      updatedAt: '2026-12-19T10:00:00Z',
    } as StageVideoRecord;

    it('creates with an explicitly supplied slug', () => {
      expect(buildOptionalStageVideoSlugPayload(' runway-poise ')).toEqual({
        slug: 'runway-poise',
      });
    });

    it('omits a blank create slug so backend generation remains in effect', () => {
      expect(buildOptionalStageVideoSlugPayload('   ')).toEqual({});
    });

    it('loads an existing record slug into the edit draft', () => {
      expect(draftFromRecord(existingVideo).slug).toBe(existingVideo.slug);
    });

    it('submits an expected changed slug during update', () => {
      expect(buildOptionalStageVideoSlugPayload('advanced-runway-poise')).toEqual({
        slug: 'advanced-runway-poise',
      });
    });

    it('preserves an unchanged existing slug by submitting it', () => {
      const draft = draftFromRecord(existingVideo);
      expect(buildOptionalStageVideoSlugPayload(draft.slug)).toEqual({
        slug: 'runway-poise-masterclass',
      });
    });

    it('keeps existing create defaults when slug is added to the draft', () => {
      expect(createEmptyDraft()).toMatchObject({
        id: null,
        slug: '',
        youtubeUrlOrId: '',
        published: true,
      });
    });
  });

  afterEach(() => {
    vi.restoreAllMocks();
    registerTokenProvider(() => null);
  });

  it('calls list, resolve, create, update, reorder, and delete endpoints', async () => {
    registerTokenProvider(() => 'tok_admin');
    const spy = vi.spyOn(globalThis, 'fetch').mockImplementation(async () =>
      jsonOk({ items: [], summary: { totalCount: 0 } }),
    );

    await videosService.listVideos('ev1', { published: true, category: 'Runway & Poise', search: 'walk' });
    await videosService.resolveYouTubeUrl('ev1', 'https://youtu.be/M7lc1UVf-VE');
    await videosService.createVideo('ev1', {
      youtubeUrlOrId: 'M7lc1UVf-VE',
      title: 'Runway',
      category: 'Runway & Poise',
      instructor: 'Kavya',
    });
    await videosService.updateVideo('ev1', 'v1', { published: false });
    await videosService.reorderVideos('ev1', ['v1', 'v2']);
    await videosService.deleteVideo('ev1', 'v1');
    await videosService.listPublishedVideos('ev1');

    const paths = spy.mock.calls.map((c) => new URL(String(c[0])).pathname);
    expect(paths[0]).toMatch(/\/admin\/events\/ev1\/videos$/);
    expect(paths[1]).toMatch(/\/admin\/events\/ev1\/videos\/resolve$/);
    expect(paths[2]).toMatch(/\/admin\/events\/ev1\/videos$/);
    expect(paths[3]).toMatch(/\/admin\/events\/ev1\/videos\/v1$/);
    expect(paths[4]).toMatch(/\/admin\/events\/ev1\/videos\/reorder$/);
    expect(paths[5]).toMatch(/\/admin\/events\/ev1\/videos\/v1$/);
    expect(paths[6]).toMatch(/\/public\/events\/ev1\/videos$/);
  });
});
