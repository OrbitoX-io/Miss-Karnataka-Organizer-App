import type {
  AdminApplicationDetail,
  ApplicationReviewState,
  ApplicationState,
  AssetSlot,
  IdentityVerificationState,
  PaymentState,
} from '../../services/api/types';

export const PORTFOLIO_SLOTS_ORDER: Exclude<AssetSlot, 'IDENTITY_DOCUMENT'>[] = [
  'CLOSE_UP',
  'MID_LENGTH',
  'FULL_LENGTH',
  'NO_MAKEUP',
];

export const PORTFOLIO_SLOT_LABELS: Record<AssetSlot, string> = {
  CLOSE_UP: 'Close-Up Portrait',
  MID_LENGTH: 'Mid-Length Shot',
  FULL_LENGTH: 'Full-Length Silhouette',
  NO_MAKEUP: 'No Make-Up Natural',
  IDENTITY_DOCUMENT: 'KYC Document',
};

export const APPLICATION_STATE_OPTIONS: Array<{ value: ApplicationState; label: string }> = [
  { value: 'DRAFT', label: 'Draft' },
  { value: 'ELIGIBILITY_REVIEW_REQUIRED', label: 'Eligibility Review' },
  { value: 'PAYMENT_REQUIRED', label: 'Payment Pending' },
  { value: 'SUBMITTED', label: 'Submitted' },
  { value: 'WITHDRAWAL_REQUESTED', label: 'Withdrawal Requested' },
  { value: 'WITHDRAWN', label: 'Withdrawn' },
];

export const REVIEW_STATE_OPTIONS: Array<{ value: ApplicationReviewState; label: string }> = [
  { value: 'NOT_STARTED', label: 'Not Started' },
  { value: 'IN_REVIEW', label: 'In Review' },
  { value: 'ACTION_REQUIRED', label: 'Action Required' },
  { value: 'RESUBMITTED', label: 'Resubmitted' },
  { value: 'VERIFIED', label: 'Verified' },
  { value: 'NOT_APPROVED', label: 'Not Approved' },
];

export const IDENTITY_STATE_OPTIONS: Array<{
  value: IdentityVerificationState | 'INCOMPLETE';
  label: string;
}> = [
  { value: 'NOT_STARTED', label: 'KYC Missing' },
  { value: 'INCOMPLETE', label: 'KYC Incomplete' },
  { value: 'PENDING_REVIEW', label: 'KYC Pending' },
  { value: 'UNDER_REVIEW', label: 'KYC Under Review' },
  { value: 'REUPLOAD_REQUESTED', label: 'KYC Action Required' },
  { value: 'VERIFIED', label: 'KYC Verified' },
  { value: 'REJECTED', label: 'KYC Not Approved' },
];

export const PAYMENT_STATE_OPTIONS: Array<{ value: PaymentState; label: string }> = [
  { value: 'NOT_STARTED', label: 'Not Started' },
  { value: 'ORDER_CREATED', label: 'Order Created' },
  { value: 'PENDING', label: 'Pending' },
  { value: 'AUTHORIZED', label: 'Authorized' },
  { value: 'CAPTURED', label: 'Captured' },
  { value: 'FAILED', label: 'Failed' },
  { value: 'REFUND_PENDING', label: 'Refund Pending' },
  { value: 'PARTIALLY_REFUNDED', label: 'Partially Refunded' },
  { value: 'REFUNDED', label: 'Refunded' },
  { value: 'EXCEPTION', label: 'Exception' },
];

const ALL_STATE_LABELS: Record<string, string> = Object.fromEntries([
  ...APPLICATION_STATE_OPTIONS.map((o) => [o.value, o.label]),
  ...REVIEW_STATE_OPTIONS.map((o) => [o.value, o.label]),
  ...IDENTITY_STATE_OPTIONS.map((o) => [o.value, o.label]),
  ...PAYMENT_STATE_OPTIONS.map((o) => [o.value, o.label]),
  ['PASSED', 'Passed'],
  ['FAILED', 'Failed'],
  ['MANUAL_REVIEW', 'Manual Review'],
  ['NOT_EVALUATED', 'Not Evaluated'],
  ['APPROVED', 'Approved'],
  ['UNDER_REVIEW', 'Under Review'],
  ['INCOMPLETE', 'Incomplete'],
  ['AVAILABLE_FOR_REVIEW', 'Ready for Review'],
  ['PENDING_VALIDATION', 'Validating'],
  ['NOT_UPLOADED', 'Not Uploaded'],
  ['INVITED', 'Invited'],
  ['ATTENDED', 'Attended'],
  ['ADVANCED', 'Advanced'],
  ['NOT_ADVANCED', 'Not Advanced'],
  ['WINNER', 'Winner'],
  ['RUNNER_UP', 'Runner-Up'],
  ['TITLE_HOLDER', 'Title Holder'],
  ['NOT_SELECTED', 'Not Selected'],
  ['NONE', 'None'],
]);

export function humanizeEnum(raw: string | null | undefined): string {
  if (!raw) return '—';
  const upper = raw.toUpperCase();
  if (ALL_STATE_LABELS[upper]) return ALL_STATE_LABELS[upper];
  return raw
    .replaceAll('_', ' ')
    .toLowerCase()
    .replace(/\b\w/g, (c) => c.toUpperCase());
}

export function getContestantCodeSummary(app: {
  contestantCode?: string | null;
  applicationState?: ApplicationState | string;
}): { label: string; isCode: boolean } {
  if (app.contestantCode) {
    return { label: app.contestantCode, isCode: true };
  }
  switch (app.applicationState) {
    case 'DRAFT':
      return { label: 'Draft (not submitted)', isCode: false };
    case 'ELIGIBILITY_REVIEW_REQUIRED':
      return { label: 'Pending eligibility clearance', isCode: false };
    case 'PAYMENT_REQUIRED':
      return { label: 'Locked · awaiting fee or free submit', isCode: false };
    case 'WITHDRAWAL_REQUESTED':
      return { label: 'Withdrawal requested', isCode: false };
    case 'WITHDRAWN':
      return { label: 'Withdrawn', isCode: false };
    default:
      return { label: 'Pending code assignment', isCode: false };
  }
}

export interface UnifiedHistoryItem {
  id: string;
  category: 'Status' | 'Portfolio' | 'Identity' | 'Eligibility' | 'Application' | 'Selection';
  title: string;
  detail?: string;
  outcome?: string;
  reasonCode?: string | null;
  createdAt: string;
}

const SCOPE_LABELS: Record<string, string> = {
  PORTFOLIO_SLOT: 'Portfolio Photo',
  IDENTITY: 'KYC (Identity Document)',
  ELIGIBILITY: 'Eligibility',
  APPLICATION_OVERALL: 'Overall Application',
};

function scrubRawTokens(text: string): string {
  let out = text;
  for (const [slot, label] of Object.entries(PORTFOLIO_SLOT_LABELS)) {
    out = out.replaceAll(slot, label);
  }
  return out
    .replaceAll('ACTION_REQUIRED', 'Action Required')
    .replaceAll('IN_REVIEW', 'In Review')
    .replaceAll('NOT_APPROVED', 'Not Approved')
    .replaceAll('REUPLOAD_REQUESTED', 'Re-upload Requested')
    .replaceAll('AVAILABLE_FOR_REVIEW', 'Ready for Review');
}

export function buildUnifiedHistory(app: AdminApplicationDetail): UnifiedHistoryItem[] {
  const assetSlotById = new Map(app.assets.map((a) => [a.id, a.slot]));
  const items: UnifiedHistoryItem[] = [];

  // Map review records cleanly
  for (const rev of app.reviews) {
    const targetSlot = rev.targetAssetId ? assetSlotById.get(rev.targetAssetId) : undefined;
    const slotLabel = targetSlot ? PORTFOLIO_SLOT_LABELS[targetSlot] : undefined;
    const outcomeLabel = humanizeEnum(rev.outcome);

    const category: UnifiedHistoryItem['category'] =
      rev.scope === 'PORTFOLIO_SLOT'
        ? 'Portfolio'
        : rev.scope === 'IDENTITY'
          ? 'Identity'
          : rev.scope === 'ELIGIBILITY'
            ? 'Eligibility'
            : 'Application';

    const title = slotLabel
      ? `${slotLabel} · ${outcomeLabel}`
      : `${SCOPE_LABELS[rev.scope] ?? humanizeEnum(rev.scope)} · ${outcomeLabel}`;

    items.push({
      id: `rev-${rev.id}`,
      category,
      title,
      detail: rev.notes ?? undefined,
      outcome: rev.outcome,
      reasonCode: rev.reasonCode,
      createdAt: rev.createdAt,
    });
  }

  // Merge status events while skipping redundant review duplicates created within 3 seconds
  for (const ev of app.statusEvents ?? []) {
    const evTime = new Date(ev.createdAt).getTime();
    const isDuplicateOfReview = items.some((existing) => {
      const diff = Math.abs(new Date(existing.createdAt).getTime() - evTime);
      if (diff > 3000) return false;
      if (
        ev.dimension === 'REVIEW' ||
        ev.dimension === 'IDENTITY' ||
        ev.dimension === 'ELIGIBILITY'
      ) {
        return existing.outcome === ev.toState;
      }
      return false;
    });
    if (isDuplicateOfReview) continue;

    const category: UnifiedHistoryItem['category'] =
      ev.dimension === 'IDENTITY'
        ? 'Identity'
        : ev.dimension === 'ELIGIBILITY'
          ? 'Eligibility'
          : ev.dimension === 'SELECTION'
            ? 'Selection'
            : ev.dimension === 'MEDIA' || ev.dimension === 'REVIEW'
              ? 'Portfolio'
              : 'Status';

    let title = `${humanizeEnum(ev.dimension)} · ${humanizeEnum(ev.toState)}`;
    if (ev.dimension === 'SELECTION' && ev.toState.includes(':')) {
      const [stageCode, res] = ev.toState.split(':');
      title = `${humanizeEnum(stageCode)} · ${humanizeEnum(res)}`;
    } else if (ev.dimension === 'MEDIA' && ev.toState === 'AVAILABLE_FOR_REVIEW') {
      const matchedSlot = Object.entries(PORTFOLIO_SLOT_LABELS).find(([k]) =>
        ev.publicMessage?.includes(k),
      );
      title = matchedSlot ? `${matchedSlot[1]} Validated` : 'Media Validated';
    }

    items.push({
      id: `ev-${ev.id}`,
      category,
      title,
      detail: ev.publicMessage ? scrubRawTokens(ev.publicMessage) : undefined,
      outcome: ev.toState.includes(':') ? ev.toState.split(':')[1] : ev.toState,
      createdAt: ev.createdAt,
    });
  }

  return items.sort((a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime());
}
