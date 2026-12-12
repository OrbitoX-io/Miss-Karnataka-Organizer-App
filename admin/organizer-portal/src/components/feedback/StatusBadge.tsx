import React from 'react';

type BadgeTone = 'violet' | 'gold' | 'green' | 'crimson' | 'neutral';

const TONE_CLASSES: Record<BadgeTone, string> = {
  violet: 'bg-[#F0EAF7] text-[#6E4A97] border-[#E0D4EE]',
  gold: 'bg-[#F8EFDF] text-[#946A2C] border-[#ECDABA]',
  green: 'bg-[#E8F3ED] text-[#356F52] border-[#C9E2D4]',
  crimson: 'bg-[#F8E9E8] text-[#A24B47] border-[#ECCAC8]',
  neutral: 'bg-[#F3EFF5] text-[#66586D] border-[#E4DCE7]',
};

const DOT_CLASSES: Record<BadgeTone, string> = {
  violet: 'bg-[#7955A5]',
  gold: 'bg-[#C9A24D]',
  green: 'bg-[#438A6C]',
  crimson: 'bg-[#B3261E]',
  neutral: 'bg-[#8B7F90]',
};

const STATE_MAP: Record<string, { label: string; tone: BadgeTone }> = {
  // Editions
  DRAFT: { label: 'Draft', tone: 'neutral' },
  SCHEDULED: { label: 'Scheduled', tone: 'violet' },
  REGISTRATION_OPEN: { label: 'Registration Open', tone: 'green' },
  REGISTRATION_CLOSED: { label: 'Registration Closed', tone: 'gold' },
  IN_PROGRESS: { label: 'In Progress', tone: 'violet' },
  COMPLETED: { label: 'Completed', tone: 'green' },
  ARCHIVED: { label: 'Archived', tone: 'neutral' },

  // Applications & Reviews
  ELIGIBILITY_REVIEW_REQUIRED: { label: 'Eligibility Review', tone: 'gold' },
  PAYMENT_REQUIRED: { label: 'Payment Pending', tone: 'gold' },
  SUBMITTED: { label: 'Submitted', tone: 'violet' },
  WITHDRAWAL_REQUESTED: { label: 'Withdrawal Requested', tone: 'crimson' },
  WITHDRAWN: { label: 'Withdrawn', tone: 'neutral' },
  NOT_STARTED: { label: 'Not Started', tone: 'neutral' },
  INCOMPLETE: { label: 'Incomplete', tone: 'gold' },
  IN_REVIEW: { label: 'In Review', tone: 'gold' },
  UNDER_REVIEW: { label: 'Under Review', tone: 'violet' },
  ACTION_REQUIRED: { label: 'Action Required', tone: 'crimson' },
  RESUBMITTED: { label: 'Resubmitted', tone: 'violet' },
  VERIFIED: { label: 'Verified', tone: 'green' },
  NOT_APPROVED: { label: 'Not Approved', tone: 'crimson' },
  APPROVED: { label: 'Approved', tone: 'green' },
  REUPLOAD_REQUESTED: { label: 'Re-upload Requested', tone: 'crimson' },
  REJECTED: { label: 'Rejected', tone: 'crimson' },
  PENDING_REVIEW: { label: 'Pending Review', tone: 'gold' },
  AVAILABLE_FOR_REVIEW: { label: 'Ready for Review', tone: 'violet' },
  PENDING_VALIDATION: { label: 'Validating', tone: 'gold' },
  NOT_UPLOADED: { label: 'Not Uploaded', tone: 'neutral' },
  PASSED: { label: 'Passed', tone: 'green' },
  MANUAL_REVIEW: { label: 'Manual Review', tone: 'gold' },

  // Selection
  PENDING: { label: 'Pending', tone: 'neutral' },
  INVITED: { label: 'Invited', tone: 'violet' },
  ATTENDED: { label: 'Attended', tone: 'gold' },
  ADVANCED: { label: 'Advanced', tone: 'green' },
  NOT_ADVANCED: { label: 'Not Advanced', tone: 'crimson' },
  WINNER: { label: 'Winner', tone: 'gold' },
  RUNNER_UP: { label: 'Runner-Up', tone: 'violet' },
  TITLE_HOLDER: { label: 'Title Holder', tone: 'gold' },
  NOT_SELECTED: { label: 'Not Selected', tone: 'neutral' },

  // Payments & Refunds
  ORDER_CREATED: { label: 'Order Created', tone: 'neutral' },
  AUTHORIZED: { label: 'Authorized', tone: 'violet' },
  CAPTURED: { label: 'Captured', tone: 'green' },
  FAILED: { label: 'Failed', tone: 'crimson' },
  REFUND_PENDING: { label: 'Refund Pending', tone: 'gold' },
  PARTIALLY_REFUNDED: { label: 'Partially Refunded', tone: 'gold' },
  REFUNDED: { label: 'Refunded', tone: 'neutral' },
  EXCEPTION: { label: 'Exception', tone: 'crimson' },
  REQUESTED: { label: 'Requested', tone: 'gold' },
  PROCESSING: { label: 'Processing', tone: 'violet' },
  PROCESSED: { label: 'Processed', tone: 'green' },

  // Broadcast & Notifications & Leads
  LIVE: { label: 'Live Now', tone: 'crimson' },
  ENDED: { label: 'Ended', tone: 'neutral' },
  REPLAY_AVAILABLE: { label: 'Replay Available', tone: 'green' },
  SENDING: { label: 'Sending', tone: 'violet' },
  SENT: { label: 'Sent', tone: 'green' },
  CANCELLED: { label: 'Cancelled', tone: 'neutral' },
  NEW: { label: 'New Lead', tone: 'violet' },
  CONTACTED: { label: 'Contacted', tone: 'gold' },
  QUALIFIED: { label: 'Qualified', tone: 'violet' },
  PROPOSAL_SENT: { label: 'Proposal Sent', tone: 'gold' },
  WON: { label: 'Won', tone: 'green' },
  LOST: { label: 'Lost', tone: 'crimson' },
  CLOSED: { label: 'Closed', tone: 'neutral' },

  // Privacy & General
  ACTIVE: { label: 'Active', tone: 'green' },
  DISABLED: { label: 'Disabled', tone: 'crimson' },
  EXPIRED: { label: 'Expired', tone: 'neutral' },
};

export function StatusBadge({
  status,
  label,
  tone,
}: {
  status: string;
  label?: string;
  tone?: BadgeTone;
}) {
  const normalized = status?.toUpperCase?.() || 'UNKNOWN';
  const mapped = STATE_MAP[normalized];
  const resolvedTone = tone ?? mapped?.tone ?? 'neutral';
  const resolvedLabel =
    label ??
    mapped?.label ??
    normalized
      .replace(/_/g, ' ')
      .toLowerCase()
      .replace(/^\w/, (c) => c.toUpperCase());

  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-[11px] font-semibold leading-none whitespace-nowrap ${TONE_CLASSES[resolvedTone]}`}
    >
      <span
        className={`h-1.5 w-1.5 rounded-full ${DOT_CLASSES[resolvedTone]}`}
        aria-hidden="true"
      />
      <span>{resolvedLabel}</span>
    </span>
  );
}
