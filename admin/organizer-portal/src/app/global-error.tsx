'use client';

import React from 'react';
import { RefreshCw } from 'lucide-react';

export default function GlobalError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  return (
    <html lang="en">
      <body className="m-0 flex min-h-screen items-center justify-center bg-[#f6f1fc] px-4 py-12 font-sans text-[#211a2b]">
        <div className="w-full max-w-md rounded-[22px] border border-[#eae2f4] bg-white p-8 text-center shadow-[0_18px_40px_rgba(69,48,105,0.08)]">
          <div className="text-[10.5px] font-extrabold tracking-[0.14em] text-[#bf586b] uppercase">
            Application Recovery
          </div>
          <h1 className="mt-2 text-xl font-bold text-[#211a2b]">Something went wrong</h1>
          <p className="mt-2 text-xs leading-relaxed text-[#6b6078]">
            {error?.message || 'An unexpected rendering error occurred.'}
          </p>
          <div className="mt-6 flex justify-center gap-2.5">
            <button
              type="button"
              onClick={() => reset()}
              className="inline-flex h-10 items-center gap-2 rounded-[12px] bg-[#211a2b] px-4 text-xs font-bold text-white transition-colors hover:bg-[#342845]"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              <span>Retry</span>
            </button>
          </div>
        </div>
      </body>
    </html>
  );
}
