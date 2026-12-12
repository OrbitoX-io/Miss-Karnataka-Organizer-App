'use client';

import React, { type ReactNode } from 'react';
import Link from 'next/link';
import { ArrowUpRight } from 'lucide-react';
import type { ToneVariant } from '../../design-tokens';

const ICON_TONE: Record<ToneVariant, string> = {
  violet: 'bg-[#F1EBF7] text-[#7955A5]',
  gold: 'bg-[#F7EFDF] text-[#A77B39]',
  green: 'bg-[#E9F3ED] text-[#438A6C]',
  crimson: 'bg-[#F8ECEB] text-[#AD5E5B]',
  neutral: 'bg-[#F3EFF5] text-[#6B5D73]',
};

export function MetricCard({
  title,
  value,
  note,
  icon,
  tone = 'violet',
  href,
  loading = false,
}: {
  title: string;
  value: string | number;
  note: string;
  icon: ReactNode;
  tone?: ToneVariant;
  href?: string;
  loading?: boolean;
}) {
  const body = (
    <article className="group flex h-full flex-col justify-between rounded-[15px] border border-[var(--line)] bg-[var(--white)] p-4.5 shadow-[var(--shadow-card)] transition-shadow hover:shadow-[0_14px_34px_rgba(48,32,55,0.09)]">
      <div className="flex items-center justify-between gap-2 text-xs font-medium text-[var(--muted)]">
        <span>{title}</span>
        <span
          className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-[10px] ${ICON_TONE[tone]}`}
        >
          {icon}
        </span>
      </div>
      <div className="font-editorial tabular-nums my-2 text-[30px] font-semibold leading-tight text-[var(--ink)]">
        {loading ? (
          <span className="inline-block h-8 w-20 animate-pulse rounded-lg bg-[#EFEAF2]" />
        ) : (
          value
        )}
      </div>
      <div className="flex items-center justify-between gap-2 text-[11px] text-[var(--muted)]">
        <span>{note}</span>
        {href && (
          <ArrowUpRight
            className="h-3.5 w-3.5 text-[#7955A5] opacity-60 transition-opacity group-hover:opacity-100"
            aria-hidden="true"
          />
        )}
      </div>
    </article>
  );

  if (href) {
    return (
      <Link href={href} className="block no-underline">
        {body}
      </Link>
    );
  }
  return body;
}

export function PanelCard({
  title,
  subtitle,
  action,
  children,
  className = '',
  noPadding = false,
}: {
  title?: string;
  subtitle?: string;
  action?: ReactNode;
  children: ReactNode;
  className?: string;
  noPadding?: boolean;
}) {
  return (
    <section
      className={`min-w-0 rounded-[15px] border border-[var(--line)] bg-[var(--white)] shadow-[var(--shadow-card)] ${className}`}
    >
      {(title || subtitle || action) && (
        <header className="flex flex-wrap items-start justify-between gap-3 px-5 pt-5">
          <div className="min-w-0">
            {title && (
              <h2 className="font-editorial m-0 text-[20px] font-semibold leading-snug text-[#34263B]">
                {title}
              </h2>
            )}
            {subtitle && (
              <p className="mt-1 text-[11px] leading-relaxed text-[var(--muted)]">{subtitle}</p>
            )}
          </div>
          {action && <div className="shrink-0">{action}</div>}
        </header>
      )}
      <div className={noPadding ? '' : 'px-5 py-4'}>{children}</div>
    </section>
  );
}

export function ActionCard({
  title,
  description,
  count,
  href,
  tone = 'violet',
  icon,
}: {
  title: string;
  description: string;
  count: string | number;
  href: string;
  tone?: ToneVariant;
  icon: ReactNode;
}) {
  return (
    <Link
      href={href}
      className="group flex items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[var(--sand)]/60 p-3.5 no-underline transition-colors hover:border-[#D5AD6A]/60 hover:bg-[#FAF6EE]"
    >
      <div className="flex min-w-0 items-center gap-3">
        <span
          className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${ICON_TONE[tone]}`}
        >
          {icon}
        </span>
        <div className="min-w-0">
          <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">{title}</p>
          <p className="mt-0.5 truncate text-[11px] text-[var(--muted)]">{description}</p>
        </div>
      </div>
      <div className="flex shrink-0 items-center gap-2">
        <span className="tabular-nums rounded-full bg-white px-2.5 py-0.5 text-xs font-bold text-[var(--ink)] shadow-xs">
          {count}
        </span>
        <ArrowUpRight className="h-4 w-4 text-[#7955A5] opacity-70 group-hover:opacity-100" />
      </div>
    </Link>
  );
}

export function ProfileCard({
  initials,
  title,
  subtitle,
  meta,
  badge,
}: {
  initials: string;
  title: string;
  subtitle: string;
  meta?: string;
  badge?: ReactNode;
}) {
  return (
    <div className="flex items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[var(--white)] p-3.5">
      <div className="flex min-w-0 items-center gap-3">
        <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-[#F1EBF7] text-xs font-bold text-[#6E4A97]">
          {initials}
        </div>
        <div className="min-w-0">
          <p className="m-0 truncate text-sm font-semibold text-[var(--ink)]">{title}</p>
          <p className="mt-0.5 truncate text-xs text-[var(--muted)]">{subtitle}</p>
          {meta && <p className="mt-0.5 truncate text-[11px] text-[var(--subtle)]">{meta}</p>}
        </div>
      </div>
      {badge && <div className="shrink-0">{badge}</div>}
    </div>
  );
}
