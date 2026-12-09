import React from 'react';
import {
  AlertCircle,
  AlertTriangle,
  CheckCircle2,
  Circle,
  Clock,
  RefreshCw,
  XCircle
} from 'lucide-react';
import { formatIstDateTime } from '../../lib/format';
import type { CanonicalKycStatus } from '../../services/api/types';

export interface KycStatusPresentation {
  status: CanonicalKycStatus;
  label: string;
  displayMessage: string;
  badgeClasses: string;
  dotClasses: string;
  iconColor: string;
}

export const KYC_STATUS_META: Record<CanonicalKycStatus, KycStatusPresentation> = {
  NOT_STARTED: {
    status: 'NOT_STARTED',
    label: 'Not Started',
    displayMessage: 'Complete your KYC',
    badgeClasses: 'bg-[#F3EFF5] text-[#5E5466] border-[#E0D8E5]',
    dotClasses: 'bg-[#8B7F90]',
    iconColor: 'text-[#8B7F90]'
  },
  INCOMPLETE: {
    status: 'INCOMPLETE',
    label: 'Incomplete',
    displayMessage: 'Your KYC details are incomplete',
    badgeClasses: 'bg-[#FEF7E6] text-[#92580A] border-[#F4DB9A]',
    dotClasses: 'bg-[#D97706]',
    iconColor: 'text-[#D97706]'
  },
  PENDING_REVIEW: {
    status: 'PENDING_REVIEW',
    label: 'Pending Review',
    displayMessage: 'KYC Submitted — Pending Review',
    badgeClasses: 'bg-[#FFF8EB] text-[#946200] border-[#F1D59B]',
    dotClasses: 'bg-[#D97706]',
    iconColor: 'text-[#D97706]'
  },
  UNDER_REVIEW: {
    status: 'UNDER_REVIEW',
    label: 'Under Review',
    displayMessage: 'Your KYC is currently under review',
    badgeClasses: 'bg-[#EFF6FF] text-[#1E40AF] border-[#BFDBFE]',
    dotClasses: 'bg-[#2563EB]',
    iconColor: 'text-[#2563EB]'
  },
  ACTION_REQUIRED: {
    status: 'ACTION_REQUIRED',
    label: 'Action Required',
    displayMessage: 'Action Required — Update Your KYC',
    badgeClasses: 'bg-[#FFF3EC] text-[#B84110] border-[#F6C8B0]',
    dotClasses: 'bg-[#EA580C]',
    iconColor: 'text-[#EA580C]'
  },
  VERIFIED: {
    status: 'VERIFIED',
    label: 'KYC Verified',
    displayMessage: 'KYC Verified',
    badgeClasses: 'bg-[#E8F3ED] text-[#1E623C] border-[#BFE0CD]',
    dotClasses: 'bg-[#16A34A]',
    iconColor: 'text-[#16A34A]'
  },
  REJECTED: {
    status: 'REJECTED',
    label: 'Not Approved',
    displayMessage: 'KYC Not Approved',
    badgeClasses: 'bg-[#F8E9E8] text-[#991B1B] border-[#ECCAC8]',
    dotClasses: 'bg-[#DC2626]',
    iconColor: 'text-[#DC2626]'
  }
};

export function toCanonicalKycStatus(
  raw: string | null | undefined,
  opts?: { hasAsset?: boolean; assetState?: string | null; hasMaskedNumber?: boolean }
): CanonicalKycStatus {
  switch (raw) {
    case 'VERIFIED':
      return 'VERIFIED';
    case 'UNDER_REVIEW':
      return 'UNDER_REVIEW';
    case 'REUPLOAD_REQUESTED':
    case 'ACTION_REQUIRED':
      return 'ACTION_REQUIRED';
    case 'REJECTED':
      return 'REJECTED';
    case 'INCOMPLETE':
      return 'INCOMPLETE';
    case 'PENDING_REVIEW': {
      const hasFile =
        Boolean(opts?.hasAsset) &&
        opts?.assetState != null &&
        opts?.assetState !== 'NOT_UPLOADED' &&
        opts?.assetState !== 'DELETED';
      if (
        opts &&
        opts.assetState === 'REJECTED'
      ) {
        return 'INCOMPLETE';
      }
      if (opts && hasFile && opts.hasMaskedNumber === false) {
        return 'INCOMPLETE';
      }
      return 'PENDING_REVIEW';
    }
    case 'NOT_STARTED':
    default:
      if (
        opts?.hasAsset &&
        opts.assetState &&
        opts.assetState !== 'NOT_UPLOADED' &&
        opts.assetState !== 'DELETED'
      ) {
        return 'INCOMPLETE';
      }
      return 'NOT_STARTED';
  }
}

export function KycStatusIcon({
  status,
  className = 'h-3.5 w-3.5'
}: {
  status: CanonicalKycStatus;
  className?: string;
}) {
  const color = KYC_STATUS_META[status].iconColor;
  switch (status) {
    case 'VERIFIED':
      return <CheckCircle2 className={`${className} ${color}`} aria-hidden="true" />;
    case 'UNDER_REVIEW':
      return <RefreshCw className={`${className} ${color}`} aria-hidden="true" />;
    case 'PENDING_REVIEW':
      return <Clock className={`${className} ${color}`} aria-hidden="true" />;
    case 'ACTION_REQUIRED':
      return <AlertCircle className={`${className} ${color}`} aria-hidden="true" />;
    case 'INCOMPLETE':
      return <AlertTriangle className={`${className} ${color}`} aria-hidden="true" />;
    case 'REJECTED':
      return <XCircle className={`${className} ${color}`} aria-hidden="true" />;
    case 'NOT_STARTED':
    default:
      return <Circle className={`${className} ${color}`} aria-hidden="true" />;
  }
}

export function KycStatusBadge({
  status,
  showMessage = false,
  className = ''
}: {
  status: string | null | undefined;
  showMessage?: boolean;
  className?: string;
}) {
  const canonical = toCanonicalKycStatus(status);
  const meta = KYC_STATUS_META[canonical];

  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-semibold tracking-tight ${meta.badgeClasses} ${className}`}
      data-kyc-status={canonical}
    >
      <KycStatusIcon status={canonical} className="h-3.5 w-3.5 shrink-0" />
      <span>{showMessage ? meta.displayMessage : meta.label}</span>
    </span>
  );
}

export function KycProgressCard({
  title,
  status,
  documentType,
  maskedIdNumber,
  versionNumber,
  timestampLabel,
  feedback,
  note
}: {
  title: string;
  status: string | null | undefined;
  documentType?: string | null;
  maskedIdNumber?: string | null;
  versionNumber?: number | null;
  timestampLabel?: string | null;
  feedback?: string | null;
  note?: string | null;
}) {
  const canonical = toCanonicalKycStatus(status);
  const meta = KYC_STATUS_META[canonical];

  return (
    <div className="rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3.5 text-xs">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-2">
          <KycStatusIcon status={canonical} className="h-4 w-4 shrink-0" />
          <span className="font-semibold text-[var(--ink)]">{title}</span>
          {versionNumber != null && (
            <span className="rounded bg-[#F1EBF7] px-1.5 py-0.5 font-mono text-[10px] font-semibold text-[#5E3E82]">
              v{versionNumber}
            </span>
          )}
        </div>
        <KycStatusBadge status={canonical} />
      </div>
      <p className="mt-1.5 mb-0 font-medium text-[var(--ink)]">{meta.displayMessage}</p>
      <p className="mt-1 mb-0 text-[11px] text-[var(--muted)]">
        {documentType || 'KYC document not selected'}
        {maskedIdNumber ? (
          <span className="ml-2 font-mono font-semibold text-[var(--ink)]">
            {maskedIdNumber}
          </span>
        ) : null}
        {timestampLabel ? <span className="ml-2">· {timestampLabel}</span> : null}
      </p>
      {feedback ? (
        <div className="mt-2 rounded-lg border border-[#F6C8B0] bg-[#FFF3EC] px-2.5 py-1.5 text-[11px] text-[#B84110]">
          <strong>Organizer Note:</strong> {feedback}
        </div>
      ) : null}
      {note ? <p className="mt-1.5 mb-0 text-[11px] text-[var(--muted)]">{note}</p> : null}
    </div>
  );
}

export interface KycTimelineEventItem {
  id: string;
  title: string;
  detail?: string | null;
  status: string;
  createdAt: string;
}

export function KycStatusTimeline({ items }: { items: KycTimelineEventItem[] }) {
  if (items.length === 0) {
    return (
      <p className="m-0 text-xs text-[var(--muted)]">
        No KYC review activity recorded yet.
      </p>
    );
  }

  return (
    <ol className="m-0 list-none space-y-3 p-0">
      {items.map((item) => {
        const canonical = toCanonicalKycStatus(item.status);
        return (
          <li
            key={item.id}
            className="flex items-start gap-2.5 border-l-2 border-[#E6DCEB] pl-3 text-xs"
          >
            <KycStatusIcon status={canonical} className="mt-0.5 h-4 w-4 shrink-0" />
            <div className="min-w-0 flex-1">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <strong className="text-[var(--ink)]">{item.title}</strong>
                <span className="text-[11px] text-[var(--muted)]">
                  {formatIstDateTime(item.createdAt)}
                </span>
              </div>
              {item.detail && (
                <p className="mt-0.5 mb-0 text-[11px] text-[var(--muted)]">{item.detail}</p>
              )}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

