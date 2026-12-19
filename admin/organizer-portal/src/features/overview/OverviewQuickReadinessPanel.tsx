'use client';

import React from 'react';
import Link from 'next/link';
import { ArrowUpRight, Check, Clock } from 'lucide-react';
import type { PageantEdition } from '../../services/api/types';
import type { ReadinessStepItem } from './overview-utils';

export function OverviewQuickReadinessPanel({
  edition,
  steps,
  canReadEdition,
}: {
  edition: PageantEdition | null;
  steps: ReadinessStepItem[];
  canReadEdition: boolean;
}) {
  const manageHref = edition ? `/editions/${edition.id}` : '/editions';

  return (
    <section className="mk-glass-panel rounded-[21px] p-4">
      <div className="flex items-center justify-between gap-2">
        <h3 className="m-0 text-[13px] font-bold text-[#211b2b]">Quick overview</h3>
        <a
          href="#readiness"
          className="text-[10px] font-bold text-[#8d67bd] no-underline hover:underline"
        >
          Details
        </a>
      </div>

      {!edition ? (
        <p className="mt-3 mb-0 text-[11px] text-[#8c849a]">
          Select an edition to view configuration status.
        </p>
      ) : (
        <div className="mt-3 divide-y divide-[var(--lav-line)]">
          {steps.map((step) => (
            <Link
              key={step.id}
              href={step.href}
              className="flex items-center justify-between gap-2 py-2.5 text-[11px] text-[#6d6479] no-underline transition-colors hover:text-[#211b2b]"
            >
              <span className="truncate font-medium">{step.shortLabel}</span>
              {step.done ? (
                <span
                  aria-label="Completed"
                  className="flex h-4 w-4 shrink-0 items-center justify-center rounded-full bg-[#eaf6f0] text-[#5b9b81]"
                >
                  <Check className="h-2.5 w-2.5" strokeWidth={2.75} />
                </span>
              ) : (
                <span
                  aria-label="Pending"
                  className="flex h-4 w-4 shrink-0 items-center justify-center rounded-full bg-[#f4eefa] text-[#9677ba]"
                >
                  <Clock className="h-2.5 w-2.5" strokeWidth={2.5} />
                </span>
              )}
            </Link>
          ))}
        </div>
      )}

      {canReadEdition && (
        <Link
          href={manageHref}
          className="mt-3 flex h-10 w-full items-center justify-center gap-1.5 rounded-[13px] bg-[#201927] text-[11px] font-bold text-white no-underline shadow-[0_8px_18px_rgba(35,25,44,0.15)] transition-all hover:-translate-y-0.5 hover:bg-[#352742]"
        >
          <span>Manage edition</span>
          <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
        </Link>
      )}
    </section>
  );
}
