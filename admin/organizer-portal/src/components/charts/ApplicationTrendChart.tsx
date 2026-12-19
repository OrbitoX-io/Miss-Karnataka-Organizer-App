'use client';

import React, { useId, useState } from 'react';

export interface TrendSeriesPoint {
  label: string;
  date?: string;
  applications: number;
  submitted?: number;
  verified: number;
}

function buildSmoothPath(coords: Array<{ x: number; y: number }>): string {
  if (coords.length === 0) return '';
  if (coords.length === 1) return `M ${coords[0].x.toFixed(1)} ${coords[0].y.toFixed(1)}`;
  let d = `M ${coords[0].x.toFixed(1)} ${coords[0].y.toFixed(1)}`;
  for (let i = 0; i < coords.length - 1; i++) {
    const p0 = coords[i];
    const p1 = coords[i + 1];
    const midX = ((p0.x + p1.x) / 2).toFixed(1);
    d += ` C ${midX} ${p0.y.toFixed(1)}, ${midX} ${p1.y.toFixed(1)}, ${p1.x.toFixed(1)} ${p1.y.toFixed(1)}`;
  }
  return d;
}

export function ApplicationTrendChart({
  points,
  emptyLabel = 'No timeline data recorded for this edition window yet.',
}: {
  points: TrendSeriesPoint[];
  emptyLabel?: string;
}) {
  const gradientId = useId();
  const [hoveredIdx, setHoveredIdx] = useState<number | null>(null);

  const hasSubmittedSeries = points.some((p) => typeof p.submitted === 'number');
  const hasAnyNonZero = points.some(
    (p) => p.applications > 0 || (p.submitted ?? 0) > 0 || p.verified > 0,
  );

  if (points.length === 0 || !hasAnyNonZero) {
    return (
      <div className="flex h-[185px] items-center justify-center rounded-2xl border border-dashed border-[var(--lav-line)] bg-[#faf7fd]/80 px-4 text-center text-xs text-[#8c849a]">
        {emptyLabel}
      </div>
    );
  }

  const maxVal = Math.max(
    4,
    ...points.map((p) => Math.max(p.applications, p.submitted ?? 0, p.verified)),
  );
  const width = 640;
  const height = 175;
  const left = 36;
  const right = 626;
  const top = 16;
  const bottom = 142;
  const spanX = right - left;
  const spanY = bottom - top;

  const getX = (index: number) =>
    points.length === 1 ? left + spanX / 2 : left + (index / (points.length - 1)) * spanX;
  const getY = (val: number) => bottom - (val / maxVal) * spanY;

  const appCoords = points.map((p, idx) => ({ x: getX(idx), y: getY(p.applications) }));
  const subCoords = hasSubmittedSeries
    ? points.map((p, idx) => ({ x: getX(idx), y: getY(p.submitted ?? 0) }))
    : [];
  const verCoords = points.map((p, idx) => ({ x: getX(idx), y: getY(p.verified) }));

  const appPath = buildSmoothPath(appCoords);
  const subPath = buildSmoothPath(subCoords);
  const verPath = buildSmoothPath(verCoords);
  const appAreaPath =
    appCoords.length > 0
      ? `${appPath} L ${appCoords[appCoords.length - 1].x.toFixed(1)} ${bottom} L ${appCoords[0].x.toFixed(1)} ${bottom} Z`
      : '';

  const ticks = [0, 0.33, 0.66, 1].map((ratio) => ({
    value: Math.round(maxVal * ratio),
    y: bottom - ratio * spanY,
  }));

  const labelStride = points.length <= 8 ? 1 : Math.ceil(points.length / 6);
  const activePoint = hoveredIdx !== null ? points[hoveredIdx] : null;

  return (
    <div className="relative w-full">
      <div className="mb-2 flex flex-wrap items-center justify-between gap-2">
        <div className="flex flex-wrap items-center gap-3.5 text-[10.5px] font-medium text-[#8c849a]">
          <span className="inline-flex items-center gap-1.5">
            <span className="h-2 w-2 rounded-full bg-[#8d63d7]" />
            Registrations
          </span>
          {hasSubmittedSeries && (
            <span className="inline-flex items-center gap-1.5">
              <span className="h-2 w-2 rounded-full bg-[#d58acb]" />
              Submitted
            </span>
          )}
          <span className="inline-flex items-center gap-1.5">
            <span className="h-2 w-2 rounded-full bg-[#4f9b83]" />
            Verified
          </span>
        </div>

        {activePoint && (
          <div className="rounded-full border border-white/95 bg-[#f4effb] px-2.5 py-0.5 text-[10px] font-semibold text-[#5a4282] tabular-nums">
            {activePoint.label}: {activePoint.applications} reg
            {typeof activePoint.submitted === 'number' ? ` · ${activePoint.submitted} sub` : ''}
            {` · ${activePoint.verified} ver`}
          </div>
        )}
      </div>

      <svg
        viewBox={`0 0 ${width} ${height}`}
        className="h-[172px] w-full overflow-visible"
        role="img"
        aria-label="Application activity trend chart"
        onMouseLeave={() => setHoveredIdx(null)}
      >
        <defs>
          <linearGradient id={gradientId} x1="0" x2="0" y1="0" y2="1">
            <stop offset="0%" stopColor="#ae8bdc" stopOpacity="0.24" />
            <stop offset="100%" stopColor="#ae8bdc" stopOpacity="0" />
          </linearGradient>
        </defs>

        {ticks.map((tick) => (
          <g key={tick.y}>
            <line x1={left} y1={tick.y} x2={right} y2={tick.y} stroke="#eee8f3" strokeWidth="1" />
            <text x="4" y={tick.y + 3.5} fontSize="9.5" fill="#aaa2b5">
              {tick.value}
            </text>
          </g>
        ))}

        {appAreaPath && <path d={appAreaPath} fill={`url(#${gradientId})`} />}

        <path d={appPath} fill="none" stroke="#8d63d7" strokeWidth="2.75" strokeLinecap="round" />
        {hasSubmittedSeries && (
          <path d={subPath} fill="none" stroke="#d58acb" strokeWidth="2.25" strokeLinecap="round" />
        )}
        <path
          d={verPath}
          fill="none"
          stroke="#4f9b83"
          strokeWidth="2.1"
          strokeLinecap="round"
          strokeDasharray={hasSubmittedSeries ? undefined : '0'}
        />

        {hoveredIdx !== null && (
          <line
            x1={getX(hoveredIdx)}
            y1={top}
            x2={getX(hoveredIdx)}
            y2={bottom}
            stroke="#cbb8e7"
            strokeDasharray="3 3"
            strokeWidth="1"
          />
        )}

        {points.map((pt, idx) => {
          const x = getX(idx);
          const showLabel = idx % labelStride === 0 || idx === points.length - 1;
          const isHovered = hoveredIdx === idx;
          const baseRadius = points.length > 24 ? 2 : 3.2;

          return (
            <g key={`${pt.date ?? pt.label}-${idx}`}>
              <circle
                cx={x}
                cy={getY(pt.applications)}
                r={isHovered ? 4.5 : baseRadius}
                fill="#8d63d7"
              />
              {hasSubmittedSeries && (
                <circle
                  cx={x}
                  cy={getY(pt.submitted ?? 0)}
                  r={isHovered ? 4 : Math.max(1.75, baseRadius - 0.5)}
                  fill="#d58acb"
                />
              )}
              <circle
                cx={x}
                cy={getY(pt.verified)}
                r={isHovered ? 4 : Math.max(1.75, baseRadius - 0.5)}
                fill="#4f9b83"
              />
              {showLabel && (
                <text x={x} y="164" textAnchor="middle" fontSize="9.5" fill="#9f95ab">
                  {pt.label}
                </text>
              )}
              <rect
                x={x - Math.max(8, spanX / Math.max(points.length, 1) / 2)}
                y={top}
                width={Math.max(16, spanX / Math.max(points.length, 1))}
                height={bottom - top}
                fill="transparent"
                className="cursor-pointer"
                onMouseEnter={() => setHoveredIdx(idx)}
              />
            </g>
          );
        })}
      </svg>
    </div>
  );
}
