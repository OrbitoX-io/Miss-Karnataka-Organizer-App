'use client';

import React from 'react';
import { Check, History, ImageOff, RotateCcw, XCircle } from 'lucide-react';
import { PermissionGate } from '../../permissions/PermissionGate';
import type { ApplicationAssetSummary, AssetSlot } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { PORTFOLIO_SLOT_LABELS } from '../../features/contestants/contestant-labels';
import { StatusBadge } from '../feedback/StatusBadge';
import { PrimaryButton, SecondaryButton } from '../forms/FormFields';
import { SecureImageViewer } from '../media/SecureImageViewer';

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
}) {
  const slotTitle = PORTFOLIO_SLOT_LABELS[slot];
  const isAvailable = asset && asset.state === 'AVAILABLE_FOR_REVIEW';
  const isAutoRejected = asset?.state === 'REJECTED';
  const hasUploadedState = asset && asset.state !== 'NOT_UPLOADED';

  return (
    <div className="flex flex-col justify-between space-y-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-3.5">
      <div className="space-y-2.5">
        <div className="flex items-center justify-between gap-2">
          <h3 className="m-0 text-xs font-semibold text-[var(--ink)]">{slotTitle}</h3>
          <StatusBadge status={asset?.reviewState || 'NOT_UPLOADED'} />
        </div>

        {isAvailable ? (
          <SecureImageViewer
            assetId={asset.id}
            alt={`${contestantName} — ${slotTitle}`}
            variant="preview"
            purpose={purpose}
            className="aspect-[3/4] w-full"
          />
        ) : (
          <div className="flex aspect-[3/4] flex-col items-center justify-center gap-2 rounded-xl border border-dashed border-[#DFD2E6] bg-[#FAF7FB] p-4 text-center text-[11px] text-[var(--muted)]">
            <ImageOff className="h-5 w-5 text-[#9D8DA5]" aria-hidden="true" />
            <span>
              {isAutoRejected
                ? 'Upload rejected by automated validation'
                : hasUploadedState
                  ? `Processing upload (${asset.state.replaceAll('_', ' ').toLowerCase()})`
                  : 'No photograph uploaded yet'}
            </span>
          </div>
        )}

        {asset && hasUploadedState && (
          <div className="space-y-1 text-[11px] text-[var(--muted)]">
            <div className="flex items-center justify-between gap-2">
              <span>Updated: {formatIstDateTime(asset.updatedAt)}</span>
              {asset.currentVersionNumber != null && (
                <span className="font-mono text-[10px] text-[#7955A5]">
                  v{asset.currentVersionNumber}
                </span>
              )}
            </div>
            {(isAutoRejected || asset.failureSource === 'AUTOMATED_VALIDATION') &&
              asset.validationFailureMessage && (
                <div className="rounded-lg border border-[#EBC7C5] bg-[#F8ECEB] px-2.5 py-1.5 text-[#A24B47]">
                  <p className="m-0 font-semibold">
                    Automated security validation failed
                    {asset.validationFailureCode ? ` (${asset.validationFailureCode})` : ''}
                  </p>
                  <p className="mt-0.5 mb-0">{asset.validationFailureMessage}</p>
                </div>
              )}
            {asset.reviewFeedback && (
              <p className="m-0 rounded-lg bg-[#F8EFDF] px-2.5 py-1.5 text-[#7A5923]">
                Feedback: {asset.reviewFeedback}
              </p>
            )}
            {!isAvailable && (
              <button
                type="button"
                onClick={() => onViewVersions(asset)}
                className="inline-flex items-center gap-1 pt-0.5 text-[11px] font-semibold text-[#7955A5] hover:underline"
              >
                <History className="h-3 w-3" />
                Versions
              </button>
            )}
          </div>
        )}
      </div>

      {isAvailable && (
        <PermissionGate capability="PORTFOLIO_REVIEW">
          <div className="space-y-2 border-t border-[var(--line)] pt-3">
            {asset.reviewState === 'APPROVED' ? (
              <div className="space-y-2">
                <div className="flex items-center gap-1.5 rounded-lg border border-[#BFE0CD] bg-[#E9F3ED] px-2.5 py-2 text-[11px] font-semibold text-[#2E6B4E]">
                  <Check className="h-3.5 w-3.5 shrink-0" />
                  <span>Verified on current version</span>
                </div>
                <div className="flex items-center justify-between gap-2 pt-0.5">
                  <button
                    type="button"
                    onClick={() => onViewVersions(asset)}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#7955A5] hover:underline"
                  >
                    <History className="h-3 w-3" />
                    Versions
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onRequestReupload(asset)}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#6E4A97] hover:underline disabled:opacity-50"
                  >
                    <RotateCcw className="h-3 w-3" />
                    Request Re-upload
                  </button>
                </div>
              </div>
            ) : asset.reviewState === 'REJECTED' ? (
              <div className="space-y-2">
                <div className="flex items-center gap-1.5 rounded-lg border border-[#EBC7C5] bg-[#F8ECEB] px-2.5 py-2 text-[11px] font-semibold text-[#A24B47]">
                  <XCircle className="h-3.5 w-3.5 shrink-0" />
                  <span>Rejected · awaiting new upload</span>
                </div>
                <div className="flex items-center justify-between gap-2 pt-0.5">
                  <button
                    type="button"
                    onClick={() => onViewVersions(asset)}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#7955A5] hover:underline"
                  >
                    <History className="h-3 w-3" />
                    Versions
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onRequestReupload(asset)}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#6E4A97] hover:underline disabled:opacity-50"
                  >
                    <RotateCcw className="h-3 w-3" />
                    Request Re-upload
                  </button>
                </div>
              </div>
            ) : (
              <>
                <div className="grid grid-cols-2 gap-2">
                  <PrimaryButton
                    type="button"
                    disabled={isMutating}
                    onClick={() => onApprove(asset)}
                    className="px-2.5 py-2 text-[11px]"
                  >
                    <Check className="h-3.5 w-3.5" />
                    Approve
                  </PrimaryButton>
                  <SecondaryButton
                    type="button"
                    disabled={isMutating}
                    onClick={() => onRequestReupload(asset)}
                    className="px-2.5 py-2 text-[11px]"
                  >
                    <RotateCcw className="h-3.5 w-3.5" />
                    Re-upload
                  </SecondaryButton>
                </div>
                <div className="flex items-center justify-between gap-2 pt-0.5">
                  <button
                    type="button"
                    onClick={() => onViewVersions(asset)}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#7955A5] hover:underline"
                  >
                    <History className="h-3 w-3" />
                    Versions
                  </button>
                  <button
                    type="button"
                    disabled={isMutating}
                    onClick={() => onReject(asset)}
                    className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#A24B47] hover:underline disabled:opacity-50"
                  >
                    <XCircle className="h-3 w-3" />
                    Reject
                  </button>
                </div>
              </>
            )}
          </div>
        </PermissionGate>
      )}
    </div>
  );
}
