import React from 'react';

export function CrownMark({
  className = 'h-10 w-auto',
  decorative = true,
}: {
  className?: string;
  decorative?: boolean;
}) {
  return (
    <img
      src="/brand/miss-karnataka-crown.svg"
      alt={decorative ? '' : 'Miss Karnataka Crown'}
      aria-hidden={decorative ? true : undefined}
      className={`select-none object-contain ${className}`}
    />
  );
}

export function MissKarnatakaLogo({
  variant = 'sidebar',
  className = '',
}: {
  variant?: 'sidebar' | 'lockup' | 'studio';
  className?: string;
}) {
  if (variant === 'lockup') {
    return (
      <img
        src="/brand/miss-karnataka-lockup.svg"
        alt="Miss Karnataka"
        className={`h-auto w-52 select-none object-contain ${className}`}
      />
    );
  }

  if (variant === 'studio') {
    return (
      <div className={`flex items-center gap-2.5 ${className}`}>
        <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-[13px] bg-[#1e1928] p-1.5 shadow-[0_8px_18px_rgba(35,25,48,0.18)]">
          <CrownMark className="h-6 w-7" />
        </div>
        <div className="min-w-0">
          <div className="truncate text-[13.5px] font-extrabold tracking-[-0.03em] text-[#211b2b]">
            MISS KARNATAKA
          </div>
          <div className="mt-0.5 truncate text-[9px] font-semibold tracking-[0.16em] text-[#8c849a] uppercase">
            ORGANIZER STUDIO
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className={`flex flex-col items-center text-center ${className}`}>
      <CrownMark className="h-14 w-20" />
      <div className="font-editorial mt-1.5 text-[21px] font-semibold leading-[1.03] tracking-[0.14em] text-[#F2DFB8]">
        MISS
        <br />
        KARNATAKA
      </div>
      <div className="mt-2 text-[8.5px] font-semibold tracking-[0.16em] text-[#BBAEC2]">
        ORGANIZER CONTROL CENTER
      </div>
    </div>
  );
}

export function MysorePalaceDecoration({
  className = '',
  opacity = 0.28,
}: {
  className?: string;
  opacity?: number;
}) {
  return (
    <div
      aria-hidden="true"
      className={`pointer-events-none select-none overflow-hidden ${className}`}
      style={{ opacity }}
    >
      <img
        src="/brand/miss-karnataka-palace.svg"
        alt=""
        className="h-auto w-full object-contain object-bottom"
      />
    </div>
  );
}

export function EditionBranding({
  title,
  editionLabel,
}: {
  title: string;
  editionLabel?: string | null;
}) {
  return (
    <div className="inline-flex items-center gap-2 rounded-full border border-[#D5AD6A]/35 bg-[#F7EFDF] px-3 py-1 text-[11px] font-semibold text-[#8A6E3F]">
      <CrownMark className="h-3.5 w-5" />
      <span>{editionLabel || title}</span>
    </div>
  );
}
