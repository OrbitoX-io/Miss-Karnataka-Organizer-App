'use client';

import React from 'react';

export interface TrendSeriesPoint {
  label: string;
  applications: number;
  verified: number;
}

export function ApplicationTrendChart({
  points,
  emptyLabel = 'No timeline data recorded for this edition yet.'
}: {
  points: TrendSeriesPoint[];
  emptyLabel?: string;
}) {
  if (points.length === 0) {
    return (
      <div className="flex h-[205px] items-center justify-center rounded-xl border border-dashed border-[var(--line)] bg-[#FCFAFC] px-4 text-center text-xs text-[var(--muted)]">
        {emptyLabel}
      </div>
    );
  }

  const maxVal = Math.max(
    4,
    ...points.map((p) => Math.max(p.applications, p.verified))
  );
  const width = 700;
  const height = 205;
  const left = 42;
  const right = 684;
  const top = 20;
  const bottom = 160;
  const spanX = right - left;
  const spanY = bottom - top;

  const getX = (index: number) =>
    points.length === 1 ? left + spanX / 2 : left + (index / (points.length - 1)) * spanX;
  const getY = (val: number) => bottom - (val / maxVal) * spanY;

  const buildPath = (values: number[]) =>
    values
      .map((val, idx) => `${idx === 0 ? 'M' : 'L'} ${getX(idx).toFixed(1)} ${getY(val).toFixed(1)}`)
      .join(' ');

  const appPath = buildPath(points.map((p) => p.applications));
  const verPath = buildPath(points.map((p) => p.verified));

  const ticks = [0, 0.25, 0.5, 0.75, 1].map((ratio) => ({
    value: Math.round(maxVal * ratio),
    y: bottom - ratio * spanY
  }));

  return (
    <div className="w-full">
      <div className="mb-2 flex flex-wrap items-center gap-4 text-[11px] font-medium text-[#7C6F83]">
        <span className="inline-flex items-center gap-1.5">
          <span className="h-2 w-2 rounded-full bg-[#7955A5]" />
          Applications
        </span>
        <span className="inline-flex items-center gap-1.5">
          <span className="h-2 w-2 rounded-full bg-[#D5AD6A]" />
          Verified / Paid
        </span>
      </div>
      <svg
        viewBox={`0 0 ${width} ${height}`}
        className="h-[205px] w-full overflow-visible"
        role="img"
        aria-label="Application and verification trend chart"
      >
        {ticks.map((tick) => (
          <g key={tick.y}>
            <line
              x1={left}
              y1={tick.y}
              x2={right}
              y2={tick.y}
              stroke="#EFEAF1"
              strokeWidth="1"
            />
            <text x="4" y={tick.y + 4} fontSize="10" fill="#988D9D">
              {tick.value}
            </text>
          </g>
        ))}

        <path
          d={appPath}
          fill="none"
          stroke="#7955A5"
          strokeWidth="3"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        <path
          d={verPath}
          fill="none"
          stroke="#D5AD6A"
          strokeWidth="2.5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />

        {(() => {
          const labelStride = points.length <= 10 ? 1 : Math.ceil(points.length / 8);
          const pointRadius = points.length > 24 ? 2 : 4;
          const verifiedRadius = points.length > 24 ? 1.75 : 3.5;
          return points.map((pt, idx) => {
            const showLabel = idx % labelStride === 0 || idx === points.length - 1;
            return (
              <g key={`${pt.label}-${idx}`}>
                <circle cx={getX(idx)} cy={getY(pt.applications)} r={pointRadius} fill="#7955A5" />
                <circle cx={getX(idx)} cy={getY(pt.verified)} r={verifiedRadius} fill="#D5AD6A" />
                {showLabel && (
                  <text
                    x={getX(idx)}
                    y="188"
                    textAnchor="middle"
                    fontSize="10"
                    fill="#988D9D"
                  >
                    {pt.label}
                  </text>
                )}
              </g>
            );
          });
        })()}
      </svg>
    </div>
  );
}
