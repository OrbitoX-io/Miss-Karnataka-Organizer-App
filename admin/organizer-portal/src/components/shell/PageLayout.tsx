'use client';

import React, { type ReactNode } from 'react';
import { motion } from 'framer-motion';
import { MOTION } from '../../design-tokens';
import { MysorePalaceDecoration } from '../branding/BrandMarks';

export function PageHeader({
  eyebrow = 'OFFICIAL PAGEANT OPERATIONS',
  title,
  description,
  actions,
}: {
  eyebrow?: string;
  title: string;
  description?: string;
  actions?: ReactNode;
}) {
  return (
    <div className="mb-6 flex flex-col justify-between gap-4 sm:flex-row sm:items-end">
      <div className="min-w-0">
        <p className="mb-1.5 text-[10px] font-bold tracking-[0.18em] text-[#A2865A] uppercase">
          {eyebrow}
        </p>
        <h1 className="font-editorial m-0 text-[28px] font-semibold leading-[1.12] tracking-[-0.015em] text-[#2E2035] sm:text-[32px]">
          {title}
        </h1>
        {description && (
          <p className="mt-1.5 max-w-2xl text-[13px] leading-relaxed text-[var(--muted)]">
            {description}
          </p>
        )}
      </div>
      {actions && <div className="flex flex-wrap items-center gap-2.5">{actions}</div>}
    </div>
  );
}

export function PageContainer({ children }: { children: ReactNode }) {
  return (
    <motion.div
      initial={MOTION.pageEntrance.initial}
      animate={MOTION.pageEntrance.animate}
      transition={MOTION.pageEntrance.transition}
      className="mx-auto w-full max-w-[1640px] px-4 py-6 sm:px-7 lg:px-9 lg:py-8"
    >
      {children}
    </motion.div>
  );
}

export function PageSection({
  title,
  description,
  children,
  className = '',
}: {
  title?: string;
  description?: string;
  children: ReactNode;
  className?: string;
}) {
  return (
    <section className={`space-y-4 ${className}`}>
      {(title || description) && (
        <div>
          {title && (
            <h2 className="font-editorial m-0 text-xl font-semibold text-[var(--ink)]">{title}</h2>
          )}
          {description && <p className="mt-1 text-xs text-[var(--muted)]">{description}</p>}
        </div>
      )}
      {children}
    </section>
  );
}

export function ResponsiveGrid({
  cols = 4,
  children,
  className = '',
}: {
  cols?: 2 | 3 | 4;
  children: ReactNode;
  className?: string;
}) {
  const colClass =
    cols === 2
      ? 'grid-cols-1 md:grid-cols-2'
      : cols === 3
        ? 'grid-cols-1 md:grid-cols-2 xl:grid-cols-3'
        : 'grid-cols-1 sm:grid-cols-2 xl:grid-cols-4';
  return <div className={`grid gap-4 ${colClass} ${className}`}>{children}</div>;
}

export function PageFooter() {
  return (
    <footer className="mx-auto mt-8 w-full max-w-[1640px] pb-4">
      <div className="relative overflow-hidden rounded-[20px] border border-white/95 bg-white/65 px-6 pt-5 pb-4 text-center shadow-[0_6px_20px_rgba(92,72,130,0.04)]">
        <div className="mx-auto max-w-2xl">
          <MysorePalaceDecoration opacity={0.22} />
        </div>
        <p className="mt-2 text-[10px] font-semibold tracking-[0.14em] text-[#9a8e9d] uppercase">
          Miss Karnataka Organizer Control Center · Official Operations · Timezone: Asia/Kolkata
          (IST)
        </p>
      </div>
    </footer>
  );
}
