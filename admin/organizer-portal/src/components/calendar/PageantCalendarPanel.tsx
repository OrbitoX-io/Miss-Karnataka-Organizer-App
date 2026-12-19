'use client';

import React, { useMemo, useState } from 'react';
import Link from 'next/link';
import { ChevronLeft, ChevronRight, MapPin, Plus } from 'lucide-react';
import type { EventScheduleRecord } from '../../services/api/types';
import { formatIstMonthDay } from '../../lib/format';
import { ErrorState, LoadingSkeleton } from '../feedback/States';
import {
  buildMonthCalendarCells,
  getDateKeyInTimezone,
  getTodayPartsInTimezone,
} from '../../features/overview/overview-utils';

const WEEKDAYS = ['M', 'T', 'W', 'T', 'F', 'S', 'S'] as const;

export function PageantCalendarPanel({
  schedules,
  isLoading,
  error,
  onRetry,
  timezone = 'Asia/Kolkata',
  canCreateSchedule = false,
  showCreateButton = true,
  subtitle,
  eventsHeading = 'Upcoming',
  registrationClosesAt,
}: {
  schedules: EventScheduleRecord[];
  isLoading: boolean;
  error: unknown;
  onRetry?: () => void;
  timezone?: string;
  canCreateSchedule?: boolean;
  showCreateButton?: boolean;
  subtitle?: string;
  eventsHeading?: string;
  registrationClosesAt?: string | null;
}) {
  const todayParts = useMemo(() => getTodayPartsInTimezone(timezone), [timezone]);
  const [viewYear, setViewYear] = useState(todayParts.year);
  const [viewMonthIndex, setViewMonthIndex] = useState(todayParts.month - 1);
  const [selectedDateKey, setSelectedDateKey] = useState<string | null>(null);

  const monthLabel = useMemo(() => {
    const dt = new Date(Date.UTC(viewYear, viewMonthIndex, 1));
    return new Intl.DateTimeFormat('en-IN', {
      timeZone: 'UTC',
      month: 'long',
      year: 'numeric',
    }).format(dt);
  }, [viewYear, viewMonthIndex]);

  const calendarCells = useMemo(
    () => buildMonthCalendarCells(viewYear, viewMonthIndex),
    [viewYear, viewMonthIndex],
  );

  const regCloseDateKey = useMemo(
    () => getDateKeyInTimezone(registrationClosesAt, timezone),
    [registrationClosesAt, timezone],
  );

  const schedulesByDateKey = useMemo(() => {
    const map = new Map<string, EventScheduleRecord[]>();
    for (const item of schedules) {
      const key = getDateKeyInTimezone(item.startsAt, timezone);
      if (!key) continue;
      const existing = map.get(key) ?? [];
      existing.push(item);
      map.set(key, existing);
    }
    return map;
  }, [schedules, timezone]);

  const displayedEvents = useMemo(() => {
    if (selectedDateKey) {
      return [...(schedulesByDateKey.get(selectedDateKey) ?? [])].sort(
        (a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime(),
      );
    }
    const nowMs = Date.now();
    const upcoming = schedules
      .filter((item) => new Date(item.endsAt || item.startsAt).getTime() >= nowMs)
      .sort((a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime());

    if (upcoming.length > 0) {
      return upcoming.slice(0, 3);
    }
    return [...schedules]
      .sort((a, b) => new Date(b.startsAt).getTime() - new Date(a.startsAt).getTime())
      .slice(0, 2);
  }, [schedules, schedulesByDateKey, selectedDateKey]);

  const selectedDateLabel = useMemo(() => {
    if (!selectedDateKey) return null;
    const [y, m, d] = selectedDateKey.split('-').map(Number);
    return new Intl.DateTimeFormat('en-IN', {
      timeZone: 'UTC',
      day: 'numeric',
      month: 'short',
    }).format(new Date(Date.UTC(y, m - 1, d)));
  }, [selectedDateKey]);

  const handlePrevMonth = () => {
    if (viewMonthIndex === 0) {
      setViewYear((y) => y - 1);
      setViewMonthIndex(11);
    } else {
      setViewMonthIndex((m) => m - 1);
    }
  };

  const handleNextMonth = () => {
    if (viewMonthIndex === 11) {
      setViewYear((y) => y + 1);
      setViewMonthIndex(0);
    } else {
      setViewMonthIndex((m) => m + 1);
    }
  };

  return (
    <section className="mk-glass-panel rounded-[21px] p-4">
      <div className="flex items-center justify-between gap-2">
        <h3 className="m-0 text-[13px] font-bold text-[#211b2b]">{monthLabel}</h3>
        <div className="flex gap-1.5">
          <button
            type="button"
            onClick={handlePrevMonth}
            aria-label="Previous month"
            className="flex h-6 w-6 items-center justify-center rounded-[7px] border-0 bg-[#f5f1fa] text-[#92869e] transition-colors hover:bg-[#ece2fa] hover:text-[#6f49b7]"
          >
            <ChevronLeft className="h-3.5 w-3.5" />
          </button>
          <button
            type="button"
            onClick={handleNextMonth}
            aria-label="Next month"
            className="flex h-6 w-6 items-center justify-center rounded-[7px] border-0 bg-[#f5f1fa] text-[#92869e] transition-colors hover:bg-[#ece2fa] hover:text-[#6f49b7]"
          >
            <ChevronRight className="h-3.5 w-3.5" />
          </button>
        </div>
      </div>

      <p className="mt-1 mb-3 text-[10px] text-[#9c93a7]">
        {subtitle ?? `Your pageant calendar (${timezone})`}
      </p>

      <div className="grid grid-cols-7 gap-1 text-center" role="grid" aria-label={monthLabel}>
        {WEEKDAYS.map((dayName, idx) => (
          <span key={`${dayName}-${idx}`} className="py-1 text-[9px] font-bold text-[#b1a9b8]">
            {dayName}
          </span>
        ))}
        {calendarCells.map((cell) => {
          const isToday = cell.dateKey === todayParts.dateKey;
          const isSelected = cell.dateKey === selectedDateKey;
          const isRegClose = Boolean(regCloseDateKey && cell.dateKey === regCloseDateKey);
          const dayEvents = schedulesByDateKey.get(cell.dateKey) ?? [];
          const hasEvents = dayEvents.length > 0 || isRegClose;

          let cellClasses = 'text-[#82798c] hover:bg-[#f4effb]';
          if (!cell.inMonth) {
            cellClasses = 'text-[#c9c3ce] hover:bg-[#f7f4fb]';
          }
          if (hasEvents && !isToday) {
            cellClasses =
              'text-[#9d5c9d] font-bold shadow-[inset_0_0_0_1.4px_#d88bc9] hover:bg-[#f9eafa]';
          }
          if (isSelected && !isToday) {
            cellClasses = 'bg-[#f2e8fb] text-[#784eaa] font-extrabold';
          }
          if (isToday) {
            cellClasses =
              'bg-[#956bd0] text-white font-bold shadow-[0_4px_9px_rgba(149,107,208,0.24)]';
          }

          return (
            <button
              key={cell.dateKey}
              type="button"
              onClick={() =>
                setSelectedDateKey((prev) => (prev === cell.dateKey ? null : cell.dateKey))
              }
              aria-label={`${cell.dateKey}${dayEvents.length > 0 ? `, ${dayEvents.length} scheduled event${dayEvents.length > 1 ? 's' : ''}` : ''}`}
              aria-pressed={isSelected}
              className={`mx-auto flex h-7 w-7 items-center justify-center rounded-full border-0 text-[10px] tabular-nums transition-colors ${cellClasses}`}
            >
              {cell.day}
            </button>
          );
        })}
      </div>

      {registrationClosesAt && (
        <div className="mt-3 flex items-center gap-2 text-[10px] text-[#8c849a]">
          <span className="h-2 w-2 shrink-0 rounded-full bg-[#d88bc9]" aria-hidden="true" />
          <span>
            Registration closes · {formatIstMonthDay(registrationClosesAt).day}{' '}
            {formatIstMonthDay(registrationClosesAt).month}
          </span>
        </div>
      )}

      <div className="mt-4 space-y-2">
        <div className="flex items-center justify-between gap-2">
          <h4 className="m-0 text-[12px] font-bold text-[#211b2b]">
            {selectedDateLabel ? `Events on ${selectedDateLabel}` : eventsHeading}
          </h4>
          {selectedDateKey ? (
            <button
              type="button"
              onClick={() => setSelectedDateKey(null)}
              className="border-0 bg-transparent p-0 text-[10px] font-bold text-[#8d67bd] hover:underline"
            >
              Show upcoming
            </button>
          ) : (
            <Link
              href="/events"
              className="text-[10px] font-bold text-[#8d67bd] no-underline hover:underline"
            >
              View all
            </Link>
          )}
        </div>

        {isLoading ? (
          <div className="space-y-2">
            <LoadingSkeleton className="h-16" />
            <LoadingSkeleton className="h-16" />
          </div>
        ) : error ? (
          <ErrorState title="Unable to load schedule" error={error} onRetry={onRetry} />
        ) : displayedEvents.length === 0 ? (
          <div className="rounded-[14px] border border-dashed border-[var(--lav-line)] bg-[#faf7fd]/85 p-3 text-center text-[11px] text-[#8c849a]">
            {selectedDateLabel
              ? `No events scheduled on ${selectedDateLabel}.`
              : 'No events scheduled for this edition yet.'}
          </div>
        ) : (
          <div className="space-y-2">
            {displayedEvents.map((item, idx) => {
              const dt = formatIstMonthDay(item.startsAt);
              return (
                <Link
                  key={item.id}
                  href={`/events?scheduleId=${encodeURIComponent(item.id)}`}
                  className="block rounded-[14px] border border-white/95 bg-[#faf7fd]/95 p-3 no-underline transition-all hover:border-[#e3d3f6] hover:bg-white"
                >
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-1.5">
                      <span
                        className={`rounded-full px-2 py-0.5 text-[8.5px] font-bold tracking-wide uppercase ${
                          idx % 2 === 1
                            ? 'bg-[#f9eafa] text-[#ae6ba6]'
                            : 'bg-[#f0e7fb] text-[#8f64b7]'
                        }`}
                      >
                        {item.scheduleType.replaceAll('_', ' ')}
                      </span>
                      <span
                        className={`rounded-full px-1.5 py-0.5 text-[8px] font-semibold ${
                          item.published
                            ? 'bg-[#e9f6f1] text-[#4f9b83]'
                            : 'bg-[#f3eef5] text-[#8c849a]'
                        }`}
                      >
                        {item.published ? 'Published' : 'Draft'}
                      </span>
                    </div>
                    <span className="text-[9.5px] font-semibold text-[#8e83a0] tabular-nums">
                      {dt.day} {dt.month}
                    </span>
                  </div>
                  <b className="mt-2 block truncate text-[11.5px] font-bold text-[#211b2b]">
                    {item.title}
                  </b>
                  <small className="mt-1 flex items-center gap-1 truncate text-[10px] text-[#8c849a]">
                    <MapPin className="h-3 w-3 shrink-0 text-[#9c79d1]" aria-hidden="true" />
                    <span className="truncate">
                      {dt.time} · {item.venueDetails || 'Venue TBA'}
                    </span>
                  </small>
                </Link>
              );
            })}
          </div>
        )}
      </div>

      {showCreateButton && canCreateSchedule && (
        <Link
          href="/events?create=1"
          className="mt-3 flex h-10 w-full items-center justify-center gap-1.5 rounded-[13px] bg-[#201927] text-[11px] font-bold text-white no-underline shadow-[0_8px_18px_rgba(35,25,44,0.15)] transition-all hover:-translate-y-0.5 hover:bg-[#352742]"
        >
          <span>Create event</span>
          <Plus className="h-3.5 w-3.5" aria-hidden="true" />
        </Link>
      )}
    </section>
  );
}
