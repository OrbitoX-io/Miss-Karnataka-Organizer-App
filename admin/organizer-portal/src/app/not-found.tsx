import React from 'react';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';
import { CrownMark } from '../components/branding/BrandMarks';

export default function NotFound() {
  return (
    <main className="flex min-h-screen items-center justify-center bg-[#f6f1fc] px-4 py-12">
      <div className="w-full max-w-md rounded-[22px] border border-white/95 bg-white/90 p-8 text-center shadow-[0_18px_40px_rgba(69,48,105,0.08)]">
        <div className="mx-auto mb-4 flex h-12 w-12 items-center justify-center rounded-[14px] bg-[#211a2b] p-2">
          <CrownMark className="h-7 w-7" />
        </div>
        <div className="text-[10.5px] font-extrabold tracking-[0.14em] text-[#8d63d7] uppercase">
          Page Not Found · 404
        </div>
        <h1 className="font-editorial mt-2 text-2xl font-semibold text-[#211a2b]">
          Route not available
        </h1>
        <p className="mt-2 text-xs leading-relaxed text-[#6b6078]">
          The requested organizer studio page could not be found. Return to your workspace overview
          to continue.
        </p>
        <div className="mt-6 flex justify-center">
          <Link
            href="/overview"
            className="inline-flex h-10 items-center gap-2 rounded-[12px] bg-[#211a2b] px-4 text-xs font-bold text-white transition-colors hover:bg-[#342845]"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
            <span>Back to Overview</span>
          </Link>
        </div>
      </div>
    </main>
  );
}
