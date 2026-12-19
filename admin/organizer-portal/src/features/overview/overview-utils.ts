import type { AuditLogItem, PageantEdition } from '../../services/api/types';
import { humanizeEnum } from '../contestants/contestant-labels';

const DEFAULT_TZ = 'Asia/Kolkata';

export function getIstGreeting(now = new Date()): string {
  const hourStr = new Intl.DateTimeFormat('en-IN', {
    timeZone: DEFAULT_TZ,
    hour: 'numeric',
    hour12: false,
  }).format(now);
  const hour = Number(hourStr);
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

export function formatIstWelcomeDate(now = new Date(), timeZone = DEFAULT_TZ): string {
  const weekday = new Intl.DateTimeFormat('en-IN', {
    timeZone,
    weekday: 'long',
  }).format(now);
  const datePart = new Intl.DateTimeFormat('en-IN', {
    timeZone,
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(now);
  return `${weekday} · ${datePart}`;
}

export function getTodayPartsInTimezone(
  timeZone = DEFAULT_TZ,
  now = new Date(),
): { year: number; month: number; day: number; dateKey: string } {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(now);

  const year = Number(parts.find((p) => p.type === 'year')?.value ?? now.getFullYear());
  const month = Number(parts.find((p) => p.type === 'month')?.value ?? now.getMonth() + 1);
  const day = Number(parts.find((p) => p.type === 'day')?.value ?? now.getDate());
  const dateKey = `${String(year).padStart(4, '0')}-${String(month).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
  return { year, month, day, dateKey };
}

export function getDateKeyInTimezone(
  value: string | Date | null | undefined,
  timeZone = DEFAULT_TZ,
): string {
  if (!value) return '';
  const dt = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(dt.getTime())) return '';
  return getTodayPartsInTimezone(timeZone, dt).dateKey;
}

export interface CalendarGridCell {
  dateKey: string;
  day: number;
  inMonth: boolean;
}

/**
 * Builds a Monday-first 6x7 (42 cell) calendar grid for the given year & 0-indexed month.
 */
export function buildMonthCalendarCells(year: number, monthIndex: number): CalendarGridCell[] {
  const firstDayOffset = (new Date(Date.UTC(year, monthIndex, 1)).getUTCDay() + 6) % 7;
  const daysInMonth = new Date(Date.UTC(year, monthIndex + 1, 0)).getUTCDate();
  const prevMonthDays = new Date(Date.UTC(year, monthIndex, 0)).getUTCDate();

  const cells: CalendarGridCell[] = [];
  for (let i = 0; i < 42; i++) {
    let cellYear = year;
    let cellMonth = monthIndex;
    let day: number;
    let inMonth = true;

    if (i < firstDayOffset) {
      day = prevMonthDays - firstDayOffset + i + 1;
      inMonth = false;
      cellMonth -= 1;
      if (cellMonth < 0) {
        cellMonth = 11;
        cellYear -= 1;
      }
    } else if (i >= firstDayOffset + daysInMonth) {
      day = i - firstDayOffset - daysInMonth + 1;
      inMonth = false;
      cellMonth += 1;
      if (cellMonth > 11) {
        cellMonth = 0;
        cellYear += 1;
      }
    } else {
      day = i - firstDayOffset + 1;
    }

    const dateKey = `${String(cellYear).padStart(4, '0')}-${String(cellMonth + 1).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
    cells.push({ dateKey, day, inMonth });
  }
  return cells;
}

export interface ReadinessStepItem {
  id: string;
  label: string;
  shortLabel: string;
  done: boolean;
  href: string;
}

export function computeEditionReadiness(
  edition: PageantEdition,
  stageCount: number,
  publishedScheduleCount: number,
): {
  steps: ReadinessStepItem[];
  completedCount: number;
  totalCount: number;
  percentage: number;
} {
  const steps: ReadinessStepItem[] = [
    {
      id: 'eligibility',
      label: 'Eligibility rules',
      shortLabel: 'Eligibility rules',
      done: Boolean(edition.activeEligibilityVersionId),
      href: `/editions/${edition.id}?tab=eligibility`,
    },
    {
      id: 'fees',
      label: 'Registration fees',
      shortLabel: 'Registration fees',
      done: Boolean(edition.activeFeeVersionId),
      href: `/editions/${edition.id}?tab=fees`,
    },
    {
      id: 'stages',
      label: `Selection stages (${stageCount})`,
      shortLabel: 'Selection stages',
      done: stageCount > 0,
      href: '/selection',
    },
    {
      id: 'schedules',
      label: `Published schedule (${publishedScheduleCount})`,
      shortLabel: 'Published schedule',
      done: publishedScheduleCount > 0,
      href: '/events',
    },
    {
      id: 'publication',
      label: `Edition live (${humanizeEnum(edition.state)})`,
      shortLabel: 'Edition publication',
      done: edition.state !== 'DRAFT',
      href: `/editions/${edition.id}?tab=operations`,
    },
  ];

  const completedCount = steps.filter((s) => s.done).length;
  const totalCount = steps.length;
  const percentage = totalCount > 0 ? Math.round((completedCount / totalCount) * 100) : 0;

  return { steps, completedCount, totalCount, percentage };
}

export type ActivityIconKey =
  | 'application'
  | 'identity'
  | 'portfolio'
  | 'schedule'
  | 'selection'
  | 'payment'
  | 'notification'
  | 'edition'
  | 'default';

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function describeAuditActivity(
  item: AuditLogItem,
  eventId?: string,
): {
  title: string;
  subtitle: string;
  href: string;
  iconKey: ActivityIconKey;
} {
  const action = item.action.toUpperCase();
  const isUuid = Boolean(item.entityId && UUID_PATTERN.test(item.entityId));
  const shortId = item.entityId ? item.entityId.slice(0, 8) : '';

  let href = '/audit';
  if (item.entityType === 'APPLICATION' && isUuid) {
    href = `/contestants/${item.entityId}`;
  } else if (item.entityType === 'PAYMENT_ORDER' || item.entityType === 'PAYMENT_REFUND') {
    href = '/finance';
  } else if (item.entityType === 'EVENT_SCHEDULE') {
    href = isUuid ? `/events?scheduleId=${item.entityId}` : '/events';
  } else if (item.entityType === 'NOTIFICATION_CAMPAIGN') {
    href = '/notifications';
  } else if (item.entityType === 'SELECTION_STAGE') {
    href = '/selection';
  } else if (item.entityType === 'SPONSOR' || item.entityType === 'PUBLIC_MEDIA_ASSET') {
    href = '/sponsors';
  } else if (item.entityType === 'EVENT' && eventId) {
    href = `/editions/${eventId}`;
  }

  if (action.includes('APPLICATION_SUBMITTED') || action === 'PAYMENT_CAPTURED_AND_SUBMITTED') {
    return {
      title: 'New application submitted',
      subtitle: shortId ? `Application · ${shortId}` : 'Contestant intake',
      href,
      iconKey: 'application',
    };
  }
  if (action === 'APPLICATION_CREATED') {
    return {
      title: 'Application draft created',
      subtitle: shortId ? `Application · ${shortId}` : 'Contestant draft',
      href,
      iconKey: 'application',
    };
  }
  if (action.startsWith('IDENTITY_VERIFICATION_')) {
    const outcome = action.replace('IDENTITY_VERIFICATION_', '');
    return {
      title:
        outcome === 'VERIFIED'
          ? 'Identity verified'
          : outcome === 'STARTED'
            ? 'KYC review started'
            : `KYC ${humanizeEnum(outcome).toLowerCase()}`,
      subtitle: 'KYC document review',
      href,
      iconKey: 'identity',
    };
  }
  if (action.startsWith('PORTFOLIO_ASSET_')) {
    const outcome = action.replace('PORTFOLIO_ASSET_', '');
    return {
      title: `Portfolio ${humanizeEnum(outcome).toLowerCase()}`,
      subtitle: item.reasonCode ? `Reason: ${item.reasonCode}` : 'Photo slot review',
      href,
      iconKey: 'portfolio',
    };
  }
  if (action.startsWith('APPLICATION_REVIEW_')) {
    const outcome = action.replace('APPLICATION_REVIEW_', '');
    return {
      title: `Application ${humanizeEnum(outcome).toLowerCase()}`,
      subtitle: 'Overall organizer review',
      href,
      iconKey: 'application',
    };
  }
  if (action.startsWith('SELECTION_STAGE_')) {
    const result = action.replace('SELECTION_STAGE_', '');
    return {
      title:
        result === 'CREATED'
          ? 'Selection stage created'
          : `Selection ${humanizeEnum(result).toLowerCase()}`,
      subtitle: 'Selection pipeline',
      href,
      iconKey: 'selection',
    };
  }
  if (action.includes('SCHEDULE')) {
    return {
      title: action.includes('CREATED') ? 'Event schedule created' : 'Schedule updated',
      subtitle: 'Events & schedule',
      href,
      iconKey: 'schedule',
    };
  }
  if (action.startsWith('NOTIFICATION_CAMPAIGN_')) {
    const stage = action.replace('NOTIFICATION_CAMPAIGN_', '');
    return {
      title: `Notification ${humanizeEnum(stage).toLowerCase()}`,
      subtitle: 'Organizer broadcast',
      href,
      iconKey: 'notification',
    };
  }
  if (action.includes('REFUND') || action.includes('PAYMENT')) {
    return {
      title: humanizeEnum(action),
      subtitle: 'Finance & payments',
      href,
      iconKey: 'payment',
    };
  }
  if (
    action.startsWith('EVENT_') ||
    action.includes('ELIGIBILITY') ||
    action.includes('FEE_VERSION')
  ) {
    return {
      title: humanizeEnum(action),
      subtitle: 'Edition configuration',
      href,
      iconKey: 'edition',
    };
  }

  return {
    title: humanizeEnum(action),
    subtitle: humanizeEnum(item.entityType),
    href,
    iconKey: 'default',
  };
}
