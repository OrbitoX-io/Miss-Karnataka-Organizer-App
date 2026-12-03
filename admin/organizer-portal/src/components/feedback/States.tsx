'use client';

import React, { type ReactNode } from 'react';
import { AlertTriangle, Lock, RefreshCw, ShieldAlert } from 'lucide-react';
import { MysorePalaceDecoration } from '../branding/BrandMarks';
import { getErrorMessage } from '../../services/api/error-handler';

export function LoadingSkeleton({ className = 'h-24 w-full' }: { className?: string }) {
  return (
    <div
      aria-hidden="true"
      className={`animate-pulse rounded-xl bg-[#EFEAF2] ${className}`}
    />
  );
}

export function TableSkeleton({ rows = 5, columns = 5 }: { rows?: number; columns?: number }) {
  return (
    <div className="space-y-3 p-4" aria-label="Loading records" role="status">
      <div className="grid gap-3" style={{ gridTemplateColumns: `repeat(${columns}, minmax(0, 1fr))` }}>
        {Array.from({ length: columns }).map((_, idx) => (
          <LoadingSkeleton key={idx} className="h-4 w-full" />
        ))}
      </div>
      {Array.from({ length: rows }).map((_, rowIdx) => (
        <div
          key={rowIdx}
          className="grid gap-3 border-t border-[var(--line)] pt-3"
          style={{ gridTemplateColumns: `repeat(${columns}, minmax(0, 1fr))` }}
        >
          {Array.from({ length: columns }).map((__, colIdx) => (
            <LoadingSkeleton key={colIdx} className="h-5 w-full" />
          ))}
        </div>
      ))}
    </div>
  );
}

export function EmptyState({
  title,
  description,
  action,
  showPalace = false
}: {
  title: string;
  description: string;
  action?: ReactNode;
  showPalace?: boolean;
}) {
  return (
    <div className="relative overflow-hidden rounded-2xl border border-[var(--line)] bg-[var(--white)] px-6 py-10 text-center">
      {showPalace && (
        <div className="mx-auto mb-3 max-w-md">
          <MysorePalaceDecoration opacity={0.42} />
        </div>
      )}
      <h3 className="font-editorial m-0 text-xl font-semibold text-[var(--ink)]">{title}</h3>
      <p className="mx-auto mt-2 max-w-md text-xs leading-relaxed text-[var(--muted)]">
        {description}
      </p>
      {action && <div className="mt-5 flex justify-center">{action}</div>}
    </div>
  );
}

export function ErrorState({
  title = 'Unable to load records',
  error,
  onRetry
}: {
  title?: string;
  error: unknown;
  onRetry?: () => void;
}) {
  const message = getErrorMessage(error);
  return (
    <div
      role="alert"
      className="flex flex-col items-start justify-between gap-4 rounded-2xl border border-[#ECCAC8] bg-[#FDF7F7] p-5 sm:flex-row sm:items-center"
    >
      <div className="flex items-start gap-3">
        <div className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#F8E9E8] text-[#A24B47]">
          <AlertTriangle className="h-4 w-4" aria-hidden="true" />
        </div>
        <div>
          <h3 className="m-0 text-sm font-semibold text-[#5E2422]">{title}</h3>
          <p className="mt-1 text-xs text-[#8A4A47]">{message}</p>
        </div>
      </div>
      {onRetry && (
        <button
          type="button"
          onClick={onRetry}
          className="inline-flex shrink-0 items-center gap-1.5 rounded-xl border border-[#E4B8B5] bg-white px-3.5 py-2 text-xs font-semibold text-[#7A3532] hover:bg-[#FAF1F1]"
        >
          <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
          Retry
        </button>
      )}
    </div>
  );
}

export function PermissionDeniedState({
  title = 'Restricted operation',
  description = 'Your current role does not include the required capability for this workspace. Contact a Super Administrator if you need scoped access.'
}: {
  title?: string;
  description?: string;
}) {
  return (
    <div
      role="status"
      className="rounded-2xl border border-[#ECDABA] bg-[#FBF6EC] p-6 text-center"
    >
      <div className="mx-auto mb-3 flex h-11 w-11 items-center justify-center rounded-full bg-[#F7EFDF] text-[#946A2C]">
        <Lock className="h-5 w-5" aria-hidden="true" />
      </div>
      <h3 className="font-editorial m-0 text-xl font-semibold text-[var(--ink)]">{title}</h3>
      <p className="mx-auto mt-2 max-w-lg text-xs leading-relaxed text-[var(--muted)]">
        {description}
      </p>
    </div>
  );
}

export function AlertBanner({
  tone = 'info',
  title,
  children
}: {
  tone?: 'info' | 'warning' | 'danger' | 'success';
  title: string;
  children?: ReactNode;
}) {
  const styles =
    tone === 'danger'
      ? 'border-[#ECCAC8] bg-[#F8ECEB] text-[#7A322F]'
      : tone === 'warning'
        ? 'border-[#ECDABA] bg-[#FBF2E2] text-[#7A5923]'
        : tone === 'success'
          ? 'border-[#C9E2D4] bg-[#E9F3ED] text-[#2C5B44]'
          : 'border-[#E0D4EE] bg-[#F4EFF9] text-[#4E366D]';

  return (
    <div className={`flex items-start gap-3 rounded-xl border px-4 py-3 text-xs ${styles}`}>
      <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
      <div>
        <strong className="font-semibold">{title}</strong>
        {children && <div className="mt-0.5 opacity-90">{children}</div>}
      </div>
    </div>
  );
}
