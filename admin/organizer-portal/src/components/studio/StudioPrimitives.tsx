'use client';

import React, { useEffect, useRef, useState, type ReactNode } from 'react';
import Link from 'next/link';
import {
  ArrowUpRight,
  Check,
  CheckCircle2,
  ChevronDown,
  ChevronLeft,
  ChevronRight,
  Circle,
  Clock,
} from 'lucide-react';
import type { PageantEdition } from '../../services/api/types';
import type { ReadinessStepItem } from '../../features/overview/overview-utils';

export type StudioTone = 'violet' | 'green' | 'amber' | 'rose';

const STAT_ICON_TONE: Record<StudioTone, string> = {
  violet: 'bg-[#f1eaff] text-[#8056c7]',
  green: 'bg-[#e9f7f0] text-[#479b7a]',
  amber: 'bg-[#fff4e7] text-[#be8b46]',
  rose: 'bg-[#fcecf5] text-[#c16f9e]',
};

export function StudioPageHeader({
  eyebrow,
  title,
  description,
  actions,
}: {
  eyebrow: string;
  title: string;
  description?: string;
  actions?: ReactNode;
}) {
  return (
    <section className="flex flex-col justify-between gap-3 px-0.5 pt-1 sm:flex-row sm:items-end">
      <div className="min-w-0">
        <div className="text-[10px] font-bold tracking-[0.15em] text-[#a18bae] uppercase">
          {eyebrow}
        </div>
        <h1 className="m-0 mt-1.5 text-[24px] font-bold tracking-[-0.03em] text-[#241d30] sm:text-[30px]">
          {title}
        </h1>
        {description && (
          <p className="mt-1 mb-0 max-w-2xl text-[12px] leading-relaxed text-[#91889d]">
            {description}
          </p>
        )}
      </div>
      {actions && <div className="flex shrink-0 flex-wrap items-center gap-2">{actions}</div>}
    </section>
  );
}

export function StudioStatCard({
  label,
  value,
  note,
  icon,
  tone = 'violet',
  href,
  loading = false,
}: {
  label: string;
  value: string | number;
  note?: string;
  icon: ReactNode;
  tone?: StudioTone;
  href?: string;
  loading?: boolean;
}) {
  const card = (
    <article className="mk-glass-panel group flex h-full items-center gap-3 rounded-[18px] p-3.5 transition-all hover:border-[#dfd1f4] hover:bg-white">
      <span
        className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-[13px] ${STAT_ICON_TONE[tone]}`}
      >
        {icon}
      </span>
      <div className="min-w-0 flex-1">
        <div className="flex items-center justify-between gap-1">
          <small className="truncate text-[10.5px] font-semibold text-[#8c849a]">{label}</small>
          {href && (
            <ArrowUpRight
              className="h-3 w-3 shrink-0 text-[#8d63d7] opacity-0 transition-opacity group-hover:opacity-100"
              aria-hidden="true"
            />
          )}
        </div>
        <strong className="mt-0.5 block text-[21px] font-extrabold tracking-[-0.03em] text-[#211b2b] tabular-nums">
          {loading ? (
            <span className="inline-block h-6 w-12 animate-pulse rounded-md bg-[#ede6f7]" />
          ) : (
            value
          )}
        </strong>
        {note && <span className="mt-0.5 block truncate text-[10px] text-[#988ea2]">{note}</span>}
      </div>
    </article>
  );

  if (href) {
    return (
      <Link href={href} className="block no-underline">
        {card}
      </Link>
    );
  }
  return card;
}

export function GlassPanel({
  id,
  title,
  subtitle,
  action,
  children,
  className = '',
  noPadding = false,
}: {
  id?: string;
  title?: string;
  subtitle?: string;
  action?: ReactNode;
  children: ReactNode;
  className?: string;
  noPadding?: boolean;
}) {
  return (
    <section
      id={id}
      className={`mk-glass-panel min-w-0 rounded-[21px] ${noPadding ? 'overflow-hidden pt-4 pb-2' : 'p-4 sm:p-5'} ${className}`}
    >
      {(title || subtitle || action) && (
        <header
          className={`flex flex-wrap items-start justify-between gap-2.5 ${
            noPadding ? 'px-4 pb-2.5' : 'mb-3'
          }`}
        >
          <div className="min-w-0">
            {title && (
              <h3 className="m-0 text-[14px] font-bold tracking-[-0.015em] text-[#211b2b]">
                {title}
              </h3>
            )}
            {subtitle && <p className="mt-0.5 mb-0 text-[10.5px] text-[#a29aaa]">{subtitle}</p>}
          </div>
          {action && <div className="min-w-0 max-w-full">{action}</div>}
        </header>
      )}
      {children}
    </section>
  );
}

export function FilterPillGroup<T extends string>({
  options,
  value,
  onChange,
  ariaLabel,
  size = 'md',
}: {
  options: ReadonlyArray<{ value: T; label: string; count?: number }>;
  value: T;
  onChange: (next: T) => void;
  ariaLabel: string;
  size?: 'sm' | 'md';
}) {
  return (
    <div
      role="group"
      aria-label={ariaLabel}
      className={
        size === 'sm'
          ? 'inline-flex flex-wrap gap-0.5 rounded-[9px] bg-[#f5f1f9] p-0.5'
          : 'inline-flex flex-wrap items-center gap-1.5'
      }
    >
      {options.map((opt) => {
        const active = value === opt.value;
        if (size === 'sm') {
          return (
            <button
              key={opt.value}
              type="button"
              onClick={() => onChange(opt.value)}
              aria-pressed={active}
              className={`rounded-[7px] border-0 px-2 py-1 text-[10px] transition-all ${
                active
                  ? 'bg-white font-bold text-[#7350a9] shadow-[0_2px_7px_rgba(74,55,111,0.08)]'
                  : 'bg-transparent font-medium text-[#9b91a5] hover:text-[#6f49b7]'
              }`}
            >
              {opt.label}
            </button>
          );
        }
        return (
          <button
            key={opt.value}
            type="button"
            onClick={() => onChange(opt.value)}
            aria-pressed={active}
            className={`inline-flex items-center gap-1.5 rounded-full border px-3 py-1.5 text-[10.5px] font-bold transition-all ${
              active
                ? 'border-[#30253e] bg-[#30253e] text-white shadow-[0_5px_12px_rgba(48,37,62,0.14)]'
                : 'border-[#84709f]/15 bg-white/80 text-[#726580] hover:border-[#d7c6ed] hover:bg-white'
            }`}
          >
            <span>{opt.label}</span>
            {typeof opt.count === 'number' && (
              <span
                className={`rounded-full px-1.5 py-0.2 text-[9.5px] tabular-nums ${
                  active ? 'bg-white/20 text-white' : 'bg-white text-[#6f49b7]'
                }`}
              >
                {opt.count}
              </span>
            )}
          </button>
        );
      })}
    </div>
  );
}

export function EditionReadinessBar({
  steps,
  completedCount,
  totalCount,
  percentage,
}: {
  steps: ReadinessStepItem[];
  completedCount: number;
  totalCount: number;
  percentage: number;
}) {
  return (
    <GlassPanel
      id="readiness"
      title="Edition launch readiness"
      subtitle={
        completedCount === totalCount
          ? 'All edition launch prerequisites are configured and active.'
          : `${totalCount - completedCount} setup step${totalCount - completedCount > 1 ? 's' : ''} remaining before full launch.`
      }
      action={
        <div className="text-[10.5px] text-[#958a9f]">
          <b className="font-bold text-[#6e4da7] tabular-nums">
            {completedCount} of {totalCount}
          </b>{' '}
          complete ({percentage}%)
        </div>
      }
    >
      <div className="mb-3.5 h-1.5 w-full overflow-hidden rounded-full bg-[#eee8f5]">
        <div
          className="h-full rounded-full bg-gradient-to-r from-[#b28be7] to-[#d78bc9] transition-[width] duration-300"
          style={{ width: `${percentage}%` }}
        />
      </div>

      <div className="grid grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-5">
        {steps.map((step) => (
          <Link
            key={step.id}
            href={step.href}
            className={`flex items-center gap-2 rounded-xl border px-2.5 py-2 text-[11px] font-medium no-underline transition-colors ${
              step.done
                ? 'border-[#d6ece2] bg-[#f4fbf7] text-[#4c826e] hover:border-[#b5ddc9]'
                : 'border-[var(--lav-line)] bg-white/75 text-[#6c6278] hover:border-[#cbb6eb] hover:bg-white'
            }`}
          >
            {step.done ? (
              <CheckCircle2 className="h-3.5 w-3.5 shrink-0 text-[#5c9c84]" />
            ) : (
              <Circle className="h-3.5 w-3.5 shrink-0 text-[#9b80c5]" />
            )}
            <span className="min-w-0 truncate leading-tight">{step.label}</span>
          </Link>
        ))}
      </div>
    </GlassPanel>
  );
}

export function CircularProgressRing({
  percentage,
  ariaLabel,
}: {
  percentage: number;
  ariaLabel: string;
}) {
  const clamped = Math.max(0, Math.min(100, Math.round(percentage)));
  return (
    <div
      className="relative flex h-16 w-16 shrink-0 items-center justify-center rounded-full"
      style={{
        background: `conic-gradient(#906bc9 0 ${clamped}%, #eee8f5 ${clamped}% 100%)`,
      }}
      aria-label={ariaLabel}
    >
      <div className="flex h-[52px] w-[52px] items-center justify-center rounded-full bg-white text-[14px] font-extrabold text-[#7651b5] tabular-nums">
        {clamped}%
      </div>
    </div>
  );
}

export function DistrictBreakdownList({
  districts,
  totalApplications,
  maxItems = 4,
}: {
  districts: Array<{
    districtId: string | null;
    districtCode: string;
    districtName: string;
    applicationCount: number;
  }>;
  totalApplications: number;
  maxItems?: number;
}) {
  if (districts.length === 0) {
    return (
      <p className="m-0 text-[11px] text-[#8c849a]">
        No district registration totals recorded yet.
      </p>
    );
  }
  const safeTotal = totalApplications || 1;
  return (
    <div className="space-y-2 text-[11px]">
      {districts.slice(0, maxItems).map((d) => {
        const pct = Math.round((d.applicationCount / safeTotal) * 100);
        return (
          <div key={d.districtId ?? d.districtCode} className="space-y-1">
            <div className="flex items-center justify-between gap-2">
              <span className="truncate font-semibold text-[#211b2b]">{d.districtName}</span>
              <span className="shrink-0 text-[10.5px] text-[#8c849a] tabular-nums">
                {d.applicationCount} ({pct}%)
              </span>
            </div>
            <div className="h-1.5 w-full overflow-hidden rounded-full bg-[#eee8f5]">
              <div
                className="h-full rounded-full bg-gradient-to-r from-[#b28be7] to-[#d78bc9]"
                style={{ width: `${Math.max(4, pct)}%` }}
              />
            </div>
          </div>
        );
      })}
    </div>
  );
}

export function SetupProgressCard({
  title = 'Setup progress',
  edition,
  steps,
  percentage,
  completedCount,
  totalCount,
  detailHref,
  detailLabel = 'View checklist',
}: {
  title?: string;
  edition: PageantEdition | null;
  steps: ReadinessStepItem[];
  percentage: number;
  completedCount: number;
  totalCount: number;
  detailHref?: string;
  detailLabel?: string;
}) {
  return (
    <section className="mk-glass-panel rounded-[21px] p-4">
      <div className="flex items-center justify-between gap-2">
        <h3 className="m-0 text-[13px] font-bold text-[#211b2b]">{title}</h3>
        {detailHref && (
          <Link
            href={detailHref}
            className="inline-flex items-center gap-0.5 text-[10px] font-bold text-[#8d67bd] no-underline hover:underline"
          >
            {detailLabel}
            <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
          </Link>
        )}
      </div>

      {!edition ? (
        <p className="mt-3 mb-0 text-[11px] text-[#8c849a]">
          Select or create an edition to track configuration progress.
        </p>
      ) : (
        <>
          <div className="mt-3.5 flex items-center gap-3 pb-3.5 border-b border-[var(--lav-line)]">
            <CircularProgressRing
              percentage={percentage}
              ariaLabel={`Edition setup ${percentage}% complete`}
            />
            <div className="min-w-0">
              <strong className="block truncate text-[12.5px] font-extrabold text-[#211b2b]">
                {edition.editionLabel || edition.title}
              </strong>
              <p className="mt-0.5 mb-0 text-[10.5px] leading-snug text-[#8c849a]">
                {completedCount === totalCount
                  ? 'All setup prerequisites are complete.'
                  : `${completedCount} of ${totalCount} setup milestones completed.`}
              </p>
            </div>
          </div>

          <div className="mt-3 space-y-2.5">
            {steps.map((step) => (
              <Link
                key={step.id}
                href={step.href}
                className="flex items-start gap-2.5 text-[11px] text-[#6d6479] no-underline transition-colors hover:text-[#211b2b]"
              >
                {step.done ? (
                  <span
                    aria-label="Completed"
                    className="mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center rounded-[7px] bg-[#eaf6ef] text-[#499879]"
                  >
                    <Check className="h-3 w-3" strokeWidth={2.75} />
                  </span>
                ) : (
                  <span
                    aria-label="Pending"
                    className="mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center rounded-[7px] bg-[#f2edf8] text-[#9b80c5]"
                  >
                    <Clock className="h-3 w-3" strokeWidth={2.5} />
                  </span>
                )}
                <div className="min-w-0 flex-1">
                  <b className="block truncate text-[11px] font-bold text-[#211b2b]">
                    {step.label}
                  </b>
                  <small className="block text-[9.5px] text-[#8c849a]">
                    {step.done ? 'Configured & active' : 'Action needed'}
                  </small>
                </div>
              </Link>
            ))}
          </div>
        </>
      )}
    </section>
  );
}

/**
 * Shared lavender cursor pagination footer for directory and queue panels.
 */
export function DirectoryPagination({
  pageLabel,
  hasPrevious,
  hasNext,
  onPrevious,
  onNext,
}: {
  pageLabel: string;
  hasPrevious: boolean;
  hasNext: boolean;
  onPrevious: () => void;
  onNext: () => void;
}) {
  return (
    <footer className="flex flex-wrap items-center justify-between gap-2 border-t border-[var(--lav-line)] px-4 py-2.5 text-[11px] text-[#a097a8]">
      <span className="font-medium tabular-nums">{pageLabel}</span>
      <div className="flex items-center gap-1.5">
        <button
          type="button"
          onClick={onPrevious}
          disabled={!hasPrevious}
          className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#eae3f0] bg-white px-2.5 text-[11px] font-bold text-[#6e5f80] transition-colors hover:bg-[#faf7fd] disabled:cursor-not-allowed disabled:opacity-45"
        >
          <ChevronLeft className="h-3.5 w-3.5" aria-hidden="true" />
          Previous
        </button>
        <button
          type="button"
          onClick={onNext}
          disabled={!hasNext}
          className="inline-flex h-7 items-center gap-1 rounded-[9px] border border-[#eae3f0] bg-white px-2.5 text-[11px] font-bold text-[#6e5f80] transition-colors hover:bg-[#faf7fd] disabled:cursor-not-allowed disabled:opacity-45"
        >
          Next
          <ChevronRight className="h-3.5 w-3.5" aria-hidden="true" />
        </button>
      </div>
    </footer>
  );
}

export interface StudioDropdownOption {
  value: string;
  label: string;
  description?: string;
}

/**
 * Custom lavender glass dropdown matching the header EditionSwitcher design.
 */
export function StudioDropdown({
  id,
  value,
  onChange,
  options,
  ariaLabel,
  placeholder = 'Select…',
  className = '',
  menuAlign = 'left',
  disabled = false,
}: {
  id?: string;
  value: string;
  onChange: (value: string) => void;
  options: StudioDropdownOption[];
  ariaLabel?: string;
  placeholder?: string;
  className?: string;
  menuAlign?: 'left' | 'right';
  disabled?: boolean;
}) {
  const [open, setOpen] = useState(false);
  const containerRef = useRef<HTMLDivElement | null>(null);
  const triggerRef = useRef<HTMLButtonElement | null>(null);

  useEffect(() => {
    if (!open) return;
    const onPointerDown = (event: MouseEvent) => {
      if (
        containerRef.current &&
        event.target instanceof Node &&
        !containerRef.current.contains(event.target)
      ) {
        setOpen(false);
      }
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        setOpen(false);
        triggerRef.current?.focus();
      }
    };
    document.addEventListener('mousedown', onPointerDown);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onPointerDown);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [open]);

  const activeOption = options.find((opt) => opt.value === value);
  const displayLabel = activeOption?.label ?? placeholder;
  const hasSelection = value !== '';

  return (
    <div ref={containerRef} className={`relative min-w-0 ${className}`}>
      <button
        ref={triggerRef}
        id={id}
        type="button"
        aria-label={ariaLabel}
        aria-haspopup="listbox"
        aria-expanded={open}
        disabled={disabled}
        onClick={() => setOpen((prev) => !prev)}
        className={`flex h-8 w-full items-center justify-between gap-2 rounded-[10px] border px-2.5 text-[11px] font-semibold transition-all focus:outline-none disabled:cursor-not-allowed disabled:opacity-55 ${
          open
            ? 'border-[#c6b0ea] bg-white text-[#241d30] shadow-[0_6px_18px_rgba(111,73,183,0.12)]'
            : hasSelection
              ? 'border-[#d6c2ef] bg-[#f6f1fd] text-[#5c3ea3] hover:border-[#c6b0ea] hover:bg-white'
              : 'border-[#eae3f0] bg-white/90 text-[#5f5270] hover:border-[#d7c6ed] hover:bg-white'
        }`}
      >
        <span className="min-w-0 flex-1 truncate text-left">{displayLabel}</span>
        <ChevronDown
          className={`h-3.5 w-3.5 shrink-0 transition-transform duration-150 ${
            open ? 'rotate-180 text-[#6f49b7]' : 'text-[#978ca5]'
          }`}
          aria-hidden="true"
        />
      </button>

      {open && (
        <div
          role="listbox"
          aria-label={ariaLabel || placeholder}
          className={`absolute z-40 mt-1.5 max-h-64 w-full min-w-[205px] overflow-y-auto rounded-[15px] border border-white/95 bg-white/97 p-1.5 shadow-[0_18px_45px_rgba(68,50,104,0.17)] backdrop-blur-xl ${
            menuAlign === 'right' ? 'right-0' : 'left-0'
          }`}
        >
          {options.map((opt) => {
            const isSelected = opt.value === value;
            return (
              <button
                key={opt.value || '__empty__'}
                type="button"
                role="option"
                aria-selected={isSelected}
                onClick={() => {
                  onChange(opt.value);
                  setOpen(false);
                }}
                className={`flex w-full items-center justify-between gap-2 rounded-[10px] px-2.5 py-1.5 text-left text-[11px] transition-colors ${
                  isSelected
                    ? 'bg-gradient-to-r from-[#f3edff] to-[#faf6ff] font-bold text-[#5c3ea3]'
                    : 'font-medium text-[#473c57] hover:bg-[#f7f3fc]'
                }`}
              >
                <span className="min-w-0 flex-1 truncate">
                  <span className="block truncate">{opt.label}</span>
                  {opt.description && (
                    <span className="block truncate text-[9.5px] font-normal text-[#998fa5]">
                      {opt.description}
                    </span>
                  )}
                </span>
                {isSelected && (
                  <Check className="h-3.5 w-3.5 shrink-0 text-[#7a52c4]" aria-hidden="true" />
                )}
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
}
