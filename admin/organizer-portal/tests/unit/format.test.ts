import { describe, expect, it } from 'vitest';
import {
  extractYouTubeVideoId,
  formatBytes,
  formatCompactInrFromPaise,
  formatInrFromPaise,
  formatIstDate,
  formatIstMonthDay,
  getInitials
} from '../../src/lib/format';

describe('format utilities', () => {
  it('formats paise into INR currency properly', () => {
    expect(formatInrFromPaise(250000)).toBe('₹2,500');
    expect(formatInrFromPaise(295050)).toBe('₹2,950.50');
    expect(formatInrFromPaise(0)).toBe('₹0');
    expect(formatCompactInrFromPaise(248000000)).toBe('₹24.80 L');
    expect(formatCompactInrFromPaise(1500000000)).toBe('₹1.50 Cr');
  });

  it('formats timestamps in Asia/Kolkata timezone', () => {
    const iso = '2027-01-17T04:30:00.000Z'; // 10:00 AM IST
    expect(formatIstDate(iso)).toContain('2027');
    const parts = formatIstMonthDay(iso);
    expect(parts.month).toBe('JAN');
    expect(parts.day).toBe('17');
    expect(parts.time.toLowerCase()).toContain('10:00');
  });

  it('extracts valid YouTube video IDs from URLs and raw IDs', () => {
    expect(extractYouTubeVideoId('dQw4w9WgXcQ')).toBe('dQw4w9WgXcQ');
    expect(extractYouTubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ')).toBe('dQw4w9WgXcQ');
    expect(extractYouTubeVideoId('https://youtu.be/dQw4w9WgXcQ?t=10')).toBe('dQw4w9WgXcQ');
    expect(extractYouTubeVideoId('https://youtube.com/live/dQw4w9WgXcQ')).toBe('dQw4w9WgXcQ');
    expect(extractYouTubeVideoId('https://example.com/not-youtube')).toBeNull();
    expect(extractYouTubeVideoId('short')).toBeNull();
  });

  it('generates initials and formats byte sizes', () => {
    expect(getInitials('Ananya Sharma')).toBe('AS');
    expect(getInitials('Priya')).toBe('PR');
    expect(getInitials(null, 'MK')).toBe('MK');
    expect(formatBytes(512)).toBe('512 B');
    expect(formatBytes(2048)).toBe('2.0 KB');
  });
});
