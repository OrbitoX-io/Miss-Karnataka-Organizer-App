'use client';

import React, { useEffect, useState } from 'react';
import { FileText, Lock, RefreshCw, ZoomIn, ZoomOut, Download } from 'lucide-react';
import { portfolioService } from '../../services/portfolio.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { LoadingSkeleton } from '../feedback/States';

type ProtectedAssetResult = Awaited<ReturnType<typeof portfolioService.fetchProtectedAssetBlob>>;

// Coalesce StrictMode double-mounts onto the same single-use HTTP ticket request
// so a single-use pre-issued ticket is never consumed twice on initial mount.
const inFlightPreIssuedFetches = new Map<string, Promise<ProtectedAssetResult>>();

function fetchWithPreIssuedCoalescing(
  assetId: string,
  ticket: string,
  variant: 'preview' | 'original',
  side?: 'FRONT' | 'BACK'
): Promise<ProtectedAssetResult> {
  const cacheKey = `${assetId}:${variant}:${side || 'FRONT'}:${ticket}`;
  const existing = inFlightPreIssuedFetches.get(cacheKey);
  if (existing) {
    return existing;
  }

  const promise = side
    ? portfolioService.fetchProtectedAssetBlob(assetId, ticket, variant, side)
    : portfolioService.fetchProtectedAssetBlob(assetId, ticket, variant);
  inFlightPreIssuedFetches.set(cacheKey, promise);
  promise.finally(() => {
    setTimeout(() => {
      if (inFlightPreIssuedFetches.get(cacheKey) === promise) {
        inFlightPreIssuedFetches.delete(cacheKey);
      }
    }, 2000);
  });
  return promise;
}

/**
 * Streams private contestant portfolio or identity assets via single-use signed tickets
 * into an ephemeral memory object URL, revoking it immediately on unmount or refresh.
 * Never persists sensitive media URLs or bytes in browser storage.
 */
export function SecureImageViewer({
  assetId,
  alt,
  variant = 'preview',
  side,
  purpose,
  preIssuedTicket,
  className = 'aspect-[3/4] w-full'
}: {
  assetId: string;
  alt: string;
  variant?: 'preview' | 'original';
  side?: 'FRONT' | 'BACK';
  purpose?: string;
  preIssuedTicket?: string | null;
  className?: string;
}) {
  const [objectUrl, setObjectUrl] = useState<string | null>(null);
  const [contentType, setContentType] = useState<string>('image/jpeg');
  const [loading, setLoading] = useState<boolean>(true);
  const [error, setError] = useState<string | null>(null);
  const [zoomed, setZoomed] = useState<boolean>(false);
  const [reloadNonce, setReloadNonce] = useState<number>(0);

  useEffect(() => {
    let active = true;
    let createdUrl: string | null = null;

    async function loadSecureMedia() {
      setLoading(true);
      setError(null);
      try {
        const usablePreIssued = reloadNonce === 0 ? preIssuedTicket : null;
        const result = usablePreIssued
          ? await fetchWithPreIssuedCoalescing(assetId, usablePreIssued, variant, side)
          : await (async () => {
              const issued = await portfolioService.issuePreviewTicket(
                assetId,
                variant,
                purpose
              );
              return side
                ? portfolioService.fetchProtectedAssetBlob(
                    assetId,
                    issued.ticket,
                    variant,
                    side
                  )
                : portfolioService.fetchProtectedAssetBlob(
                    assetId,
                    issued.ticket,
                    variant
                  );
            })();

        if (!active) return;
        createdUrl = URL.createObjectURL(result.blob);
        setContentType(result.contentType);
        setObjectUrl(createdUrl);
      } catch (err) {
        if (!active) return;
        setError(getErrorMessage(err, 'Unable to stream encrypted asset.'));
      } finally {
        if (active) setLoading(false);
      }
    }

    void loadSecureMedia();

    return () => {
      active = false;
      if (createdUrl) {
        URL.revokeObjectURL(createdUrl);
      }
    };
  }, [assetId, variant, side, purpose, preIssuedTicket, reloadNonce]);

  if (loading) {
    return <LoadingSkeleton className={className} />;
  }

  if (error || !objectUrl) {
    return (
      <div
        className={`flex flex-col items-center justify-center gap-2 rounded-xl border border-dashed border-[#DFD2E6] bg-[#FAF7FB] p-4 text-center ${className}`}
      >
        <Lock className="h-5 w-5 text-[#8B7F90]" aria-hidden="true" />
        <p className="m-0 text-[11px] font-medium text-[#66586D]">
          {error || 'Media unavailable'}
        </p>
        <button
          type="button"
          onClick={() => setReloadNonce((n) => n + 1)}
          className="inline-flex items-center gap-1 rounded-lg border border-[#E5DCE8] bg-white px-2.5 py-1 text-[11px] font-semibold text-[#5E4A68] hover:bg-[#F4EFF7]"
        >
          <RefreshCw className="h-3 w-3" />
          Retry stream
        </button>
      </div>
    );
  }

  if (contentType === 'application/pdf') {
    return (
      <div className="space-y-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4">
        <div className="flex items-center justify-between gap-2">
          <div className="flex items-center gap-2 text-xs font-semibold text-[var(--ink)]">
            <FileText className="h-4 w-4 text-[#7955A5]" />
            <span>Encrypted Identity PDF Loaded</span>
          </div>
          <a
            href={objectUrl}
            download="identity-document.pdf"
            className="inline-flex items-center gap-1 rounded-lg border border-[#E5DCE8] bg-white px-2.5 py-1 text-[11px] font-semibold text-[#5E4A68] no-underline hover:bg-[#F7F3F9]"
          >
            <Download className="h-3 w-3" />
            Save local copy
          </a>
        </div>
        <iframe
          src={objectUrl}
          title={alt}
          className="h-[420px] w-full rounded-lg border border-[var(--line)] bg-white"
        />
      </div>
    );
  }

  return (
    <div className={`group relative overflow-hidden rounded-xl border border-[var(--line)] bg-[#1F1426] ${className}`}>
      <img
        src={objectUrl}
        alt={alt}
        className={`h-full w-full object-cover transition-transform duration-200 ${
          zoomed ? 'scale-150 cursor-zoom-out' : 'cursor-zoom-in'
        }`}
        onClick={() => setZoomed((z) => !z)}
      />
      <button
        type="button"
        onClick={() => setZoomed((z) => !z)}
        aria-label={zoomed ? 'Zoom out' : 'Zoom in'}
        className="absolute right-2.5 bottom-2.5 flex h-8 w-8 items-center justify-center rounded-lg bg-[#28192F]/80 text-[#F2DFB8] opacity-90 backdrop-blur-xs hover:bg-[#28192F]"
      >
        {zoomed ? <ZoomOut className="h-4 w-4" /> : <ZoomIn className="h-4 w-4" />}
      </button>
    </div>
  );
}
