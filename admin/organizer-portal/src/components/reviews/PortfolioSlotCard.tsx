'use client';

import React from 'react';
import { Check, History, ImageOff, RotateCcw, Upload, XCircle } from 'lucide-react';
import { PermissionGate } from '../../permissions/PermissionGate';
import type { ApplicationAssetSummary, AssetSlot } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { PORTFOLIO_SLOT_LABELS } from '../../features/contestants/contestant-labels';
import { StatusBadge } from '../feedback/StatusBadge';
import { SecureImageViewer } from '../media/SecureImageViewer';

const SLOT_DESCRIPTIONS: Record<Exclude<AssetSlot, 'IDENTITY_DOCUMENT'>, string> = {
  CLOSE_UP: 'Clear face · neutral expression',
  MID_LENGTH: 'Waist-up · uncluttered frame',
  FULL_LENGTH: 'Head-to-toe · natural posture',
  NO_MAKEUP: 'Natural light · minimal styling',
};

export function PortfolioSlotCard({
  slot,
  asset,
  contestantName,
  purpose = 'CONTESTANT_PROFILE_PREVIEW',
  isMutating = false,
  onApprove,
  onRequestReupload,
  onReject,
  onViewVersions,
  onAdminUpload,
}: {
  slot: Exclude<AssetSlot, 'IDENTITY_DOCUMENT'>;
  asset: ApplicationAssetSummary | undefined;
  contestantName: string;
  purpose?: string;
  isMutating?: boolean;
  onApprove: (asset: ApplicationAssetSummary) => void;
  onRequestReupload: (asset: ApplicationAssetSummary) => void;
  onReject: (asset: ApplicationAssetSummary) => void;
  onViewVersions: (asset: ApplicationAssetSummary) => void;
  onAdminUpload?: (slot: Exclude<AssetSlot, 'IDENTITY_DOCUMENT'>) => void;
}) {
  const slotTitle = PORTFOLIO_SLOT_LABELS[slot];
  const slotTip = SLOT_DESCRIPTIONS[slot];
  const isAvailable = asset && asset.state === 'AVAILABLE_FOR_REVIEW';
  const isAutoRejected = asset?.state === 'REJECTED';
  const hasUploadedState = asset && asset.state !== 'NOT_UPLOADED';

  return (
    <article className="flex flex-col justify-between gap-2.5 rounded-[18px] border border-white/95 bg-white/82 p-3 shadow-[0_8px_24px_rgba(92,72,130,0.055)] backdrop-blur-md transition-colors hover:border-[#e2d4f4]">
      <div className="space-y-2">
        <div className="flex items-start justify-between gap-2 px-0.5">
          <div className="min-w-0">
            <h3 className="m-0 truncate text-[12px] font-bold text-[#241d30]">{slotTitle}</h3>
            <p className="mt-0.5 mb-0 truncate text-[10px] text-[#9b91a8]">{slotTip}</p>
          </div>
          <StatusBadge status={asset?.reviewState || 'NOT_UPLOADED'} />
        </div>

        {isAvailable ? (
          <SecureImageViewer
            assetId={asset.id}
            alt={`${contestantName} — ${slotTitle}`}
            variant="preview"
            purpose={purpose}
            className="aspect-[4/5] w-full rounded-[13px] border-[#ece4f3]"
          />
        ) : (
          <div className="flex aspect-[4/5] flex-col items-center justify-center gap-2 rounded-[13px] border border-dashed border-[#d9cbe8] bg-gradient-to-br from-[#faf7fd] to-[#f6f0fb] p-4 text-center text-[11px] text-[#8f839c]">
            <ImageOff className="h-5 w-5 text-[#ab95c4]" aria-hidden="true" />
            <span className="font-medium">
              {isAutoRejected
                ? 'Upload rejected by automated validation'
                : hasUploadedState
                  ? `Processing upload (${asset.state.replaceAll('_', ' ').toLowerCase()})`
                  : 'No photograph uploaded yet'}
            </span>
          </div>
        )}

        {asset && hasUploadedState && (
          <div className="space-y-1.5 px-0.5 text-[10.5px] text-[#998fa5]">
            <div className="flex items-center justify-between gap-2">
              <span className="truncate">Updated {formatIstDateTime(asset.updatedAt)}</span>
              {asset.currentVersionNumber != null && (
                <span className="shrink-0 font-mono text-[10px] font-bold text-[#7553ad]">
                  v{asset.currentVersionNumber}
                </span>
              )}
            </div>
            {(isAutoRejected || asset.failureSource === 'AUTOMATED_VALIDATION') &&
              asset.validationFailureMessage && (
                <div className="rounded-[10px] border border-[#efc9d5] bg-[#fbeef4] px-2.5 py-1.5 text-[10.5px] text-[#9f4968]">
                  <p className="m-0 font-bold">
                    Automated security validation failed
                    {asset.validationFailureCode ? ` (${asset.validationFailureCode})` : ''}
                  </p>
                  <p className="mt-0.5 mb-0">{asset.validationFailureMessage}</p>
                </div>
              )}
            {asset.reviewFeedback && (
              <p className="m-0 rounded-[9px] bg-[#fbf4e9] px-2.5 py-1.5 text-[10.5px] leading-snug text-[#946431]">
                <span className="font-bold">Latest note:</span> {asset.reviewFeedback}
              </p>
            )}
            {!isAvailable && (
              <button
                type="button"
                onClick={() => onViewVersions(asset)}
                className="inline-flex items-center gap-1 pt-0.5 text-[10.5px] font-bold text-[#6f49b7] hover:underline"
              >
                <History className="h-3 w-3" aria-hidden="true" />
                Versions
              </button>
            )}
          </div>
        )}
      </div>

      {isAvailable && (
        <PermissionGate capability="PORTFOLIO_REVIEW">
          <div className="space-y-2 border-t border-[var(--lav-line)] pt-2.5">
            {asset.reviewState === 'APPROVED' ? (
              <div className="space-y-2">
                <div className="flex items-center gap-1.5 rounded-[10px] border border-[#cfe7da] bg-[#e9f6f0] px-2.5 py-1.5 text-[10.5px] font-bold text-[#3f7f64]">
                  <Check className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />
                  <span>Verified on current version</span>
                </div>
                <div className="flex items-center justify-between gap-2">
                  <button
                    type="button"
                    onClick={() => onViewVersions(asset)}
                    className="inline-flex h-7 items-center gap-1 rounded-[8px] border border-[#ebe3f2] bg-white px-2.5 text-[10.5px] font-bold text-[#6e5f80] transition-colors hover:bg-[#f7f3fc]"
                  >
                    <History className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                    Versions
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onRequestReupload(asset)}
                    className="inline-flex h-7 items-center gap-1 rounded-[8px] border border-[#ebe3f2] bg-white px-2.5 text-[10.5px] font-bold text-[#6e4a97] transition-colors hover:bg-[#f4effb] disabled:opacity-50"
                  >
                    <RotateCcw className="h-3 w-3" aria-hidden="true" />
                    Request Re-upload
                  </button>
                </div>
              </div>
            ) : asset.reviewState === 'REJECTED' ? (
              <div className="space-y-2">
                <div className="flex items-center gap-1.5 rounded-[10px] border border-[#f2d6e0] bg-[#fbeef4] px-2.5 py-1.5 text-[10.5px] font-bold text-[#a35170]">
                  <XCircle className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />
                  <span>Rejected · awaiting new upload</span>
                </div>
                <div className="flex items-center justify-between gap-2">
                  <button
                    type="button"
                    onClick={() => onViewVersions(asset)}
                    className="inline-flex h-7 items-center gap-1 rounded-[8px] border border-[#ebe3f2] bg-white px-2.5 text-[10.5px] font-bold text-[#6e5f80] transition-colors hover:bg-[#f7f3fc]"
                  >
                    <History className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                    Versions
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onRequestReupload(asset)}
                    className="inline-flex h-7 items-center gap-1 rounded-[8px] border border-[#ebe3f2] bg-white px-2.5 text-[10.5px] font-bold text-[#6e4a97] transition-colors hover:bg-[#f4effb] disabled:opacity-50"
                  >
                    <RotateCcw className="h-3 w-3" aria-hidden="true" />
                    Request Re-upload
                  </button>
                </div>
              </div>
            ) : (
              <div className="space-y-1.5">
                <div className="flex flex-wrap items-center gap-1.5">
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onApprove(asset)}
                    className="inline-flex h-7 flex-1 items-center justify-center gap-1 rounded-[9px] border border-[#d6ebe0] bg-[#eef7f2] px-2.5 text-[10.5px] font-bold text-[#3f7f64] transition-colors hover:bg-[#e3f3eb] disabled:opacity-50"
                  >
                    <Check className="h-3 w-3" aria-hidden="true" />
                    Approve
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onRequestReupload(asset)}
                    className="inline-flex h-7 flex-1 items-center justify-center gap-1 rounded-[9px] border border-[#ebe3f2] bg-white px-2.5 text-[10.5px] font-bold text-[#6a5c7a] transition-colors hover:border-[#d6c2ef] hover:bg-[#f7f3fc] disabled:opacity-50"
                  >
                    <RotateCcw className="h-3 w-3 text-[#8d63d7]" aria-hidden="true" />
                    Re-upload
                  </button>
                </div>
                <div className="flex items-center justify-between gap-2 pt-0.5">
                  <button
                    type="button"
                    onClick={() => onViewVersions(asset)}
                    className="inline-flex items-center gap-1 text-[10.5px] font-bold text-[#6f49b7] hover:underline"
                  >
                    <History className="h-3 w-3" aria-hidden="true" />
                    Versions
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onReject(asset)}
                    className="inline-flex items-center gap-1 rounded-[8px] border border-[#f2dfe7] bg-[#fff9fb] px-2 py-0.5 text-[10.5px] font-bold text-[#a9617a] transition-colors hover:bg-[#fceff4] disabled:opacity-50"
                  >
                    <XCircle className="h-3 w-3" aria-hidden="true" />
                    Reject
                  </button>
                </div>
              </div>
            )}
          </div>
        </PermissionGate>
      )}

      {onAdminUpload && (
        <PermissionGate capability="APPLICATION_DECIDE">
          <button
            type="button"
            disabled={isMutating}
            onClick={() => onAdminUpload(slot)}
            className="inline-flex h-8 w-full items-center justify-center gap-1.5 rounded-[10px] border border-dashed border-[#d6c2ef] bg-[#faf7fd] px-2.5 text-[10.5px] font-bold text-[#6f49b7] transition-colors hover:bg-[#f2eafc] disabled:opacity-50"
          >
            <Upload className="h-3 w-3" aria-hidden="true" />
            <span>{hasUploadedState ? 'Replace Photo (Help Centre)' : 'Upload Photo (Help Centre)'}</span>
          </button>
        </PermissionGate>
      )}
    </article>
  );
}
