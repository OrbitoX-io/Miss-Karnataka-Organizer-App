'use client';

import React from 'react';
import { Globe, MapPin, MonitorSmartphone, Radio, Send } from 'lucide-react';
import type {
  ApplicationOriginTelemetry,
  OwnerTelemetrySummary,
} from '../../services/api/types';
import { formatIstDateTime, formatRelativeTime } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';

function isRecentlyOnline(lastSeenAt: string | null | undefined): boolean {
  if (!lastSeenAt) return false;
  const ts = new Date(lastSeenAt).getTime();
  if (Number.isNaN(ts)) return false;
  return Date.now() - ts <= 5 * 60 * 1000;
}

export function ContestantTelemetryCard({
  ownerTelemetry,
  applicationOrigin,
}: {
  ownerTelemetry?: OwnerTelemetrySummary | null;
  applicationOrigin?: ApplicationOriginTelemetry | null;
}) {
  const onlineNow = isRecentlyOnline(ownerTelemetry?.lastSeenAt);
  const devices = ownerTelemetry?.devices ?? [];

  return (
    <div className="lg:col-span-2">
      <PanelCard
        title="Device, IP & Activity Telemetry"
        subtitle="Last online presence, IP/location signals, where the contestant applied from, and active devices."
        action={
          ownerTelemetry?.lastSeenAt ? (
            <span
              className={`inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-[11px] font-semibold ${
                onlineNow
                  ? 'border-[#BFE3D2] bg-[#E8F6EF] text-[#266B4B]'
                  : 'border-[#E5DCE8] bg-[#FAF7F2] text-[#5F5168]'
              }`}
            >
              <span
                aria-hidden="true"
                className={`h-2 w-2 rounded-full ${
                  onlineNow ? 'bg-[#359E6E]' : 'bg-[#9D8FA7]'
                }`}
              />
              {onlineNow
                ? 'Active now'
                : `Last online ${formatRelativeTime(ownerTelemetry.lastSeenAt)}`}
            </span>
          ) : (
            <span className="inline-flex items-center gap-1.5 rounded-full border border-[#E5DCE8] bg-[#FAF7F2] px-3 py-1 text-[11px] font-medium text-[var(--muted)]">
              No activity recorded yet
            </span>
          )
        }
      >
        <div className="space-y-4 text-xs">
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
            <div className="rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3.5">
              <div className="flex items-center gap-1.5 text-[11px] font-semibold text-[var(--muted)]">
                <Radio className="h-3.5 w-3.5 text-[#6E4A97]" />
                Last Online
              </div>
              <p className="m-0 mt-1.5 font-semibold text-[var(--ink)]">
                {ownerTelemetry?.lastSeenAt
                  ? formatRelativeTime(ownerTelemetry.lastSeenAt)
                  : '—'}
              </p>
              <p className="m-0 mt-0.5 text-[11px] text-[var(--muted)]">
                {ownerTelemetry?.lastSeenAt
                  ? formatIstDateTime(ownerTelemetry.lastSeenAt)
                  : 'Waiting for contestant session'}
              </p>
            </div>

            <div className="rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3.5">
              <div className="flex items-center gap-1.5 text-[11px] font-semibold text-[var(--muted)]">
                <Globe className="h-3.5 w-3.5 text-[#6E4A97]" />
                Using From (IP &amp; Location)
              </div>
              <p className="m-0 mt-1.5 font-semibold text-[var(--ink)]">
                {ownerTelemetry?.lastLocation || 'Location unavailable'}
              </p>
              <p className="m-0 mt-0.5 font-mono text-[11px] text-[#5E3E82]">
                {ownerTelemetry?.lastIpAddress || 'IP not captured'}
              </p>
            </div>

            <div className="rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3.5">
              <div className="flex items-center gap-1.5 text-[11px] font-semibold text-[var(--muted)]">
                <MapPin className="h-3.5 w-3.5 text-[#6E4A97]" />
                Applied From (Draft)
              </div>
              <p className="m-0 mt-1.5 font-semibold text-[var(--ink)]">
                {applicationOrigin?.appliedLocation ||
                  (applicationOrigin?.appliedIpAddress
                    ? 'Location unavailable'
                    : 'Not captured')}
              </p>
              <p className="m-0 mt-0.5 font-mono text-[11px] text-[#5E3E82]">
                {applicationOrigin?.appliedIpAddress || '—'}
              </p>
              {applicationOrigin?.appliedDeviceSummary && (
                <p className="m-0 mt-1 truncate text-[11px] text-[var(--muted)]">
                  {applicationOrigin.appliedDeviceSummary}
                </p>
              )}
            </div>

            <div className="rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3.5">
              <div className="flex items-center gap-1.5 text-[11px] font-semibold text-[var(--muted)]">
                <Send className="h-3.5 w-3.5 text-[#6E4A97]" />
                Submitted From
              </div>
              <p className="m-0 mt-1.5 font-semibold text-[var(--ink)]">
                {applicationOrigin?.submittedLocation ||
                  (applicationOrigin?.submittedIpAddress
                    ? 'Location unavailable'
                    : 'Not submitted yet')}
              </p>
              <p className="m-0 mt-0.5 font-mono text-[11px] text-[#5E3E82]">
                {applicationOrigin?.submittedIpAddress || '—'}
              </p>
              {applicationOrigin?.submittedDeviceSummary && (
                <p className="m-0 mt-1 truncate text-[11px] text-[var(--muted)]">
                  {applicationOrigin.submittedDeviceSummary}
                </p>
              )}
            </div>
          </div>

          <div className="rounded-xl border border-[var(--line)] bg-white">
            <div className="flex items-center justify-between border-b border-[var(--line)] px-4 py-2.5">
              <div className="flex items-center gap-2 font-semibold text-[var(--ink)]">
                <MonitorSmartphone className="h-4 w-4 text-[#6E4A97]" />
                <span>Tracked Devices ({devices.length})</span>
              </div>
              {ownerTelemetry?.lastDeviceSummary && (
                <span className="text-[11px] text-[var(--muted)]">
                  Latest: {ownerTelemetry.lastDeviceSummary}
                </span>
              )}
            </div>

            {devices.length === 0 ? (
              <p className="m-0 px-4 py-4 text-[11px] text-[var(--muted)]">
                No device sessions recorded yet. Device metadata is captured automatically on API
                activity from the mobile app.
              </p>
            ) : (
              <div className="divide-y divide-[var(--line)]">
                {devices.map((device) => (
                  <div
                    key={device.id}
                    className="grid grid-cols-1 gap-2 px-4 py-3 sm:grid-cols-4 sm:items-center"
                  >
                    <div className="min-w-0">
                      <p className="m-0 truncate font-semibold text-[var(--ink)]">
                        {device.deviceSummary || device.platform}
                      </p>
                      <p className="m-0 mt-0.5 text-[11px] text-[var(--muted)]">
                        {device.platform}
                        {device.appVersion ? ` · App v${device.appVersion}` : ''}
                      </p>
                    </div>
                    <div className="min-w-0">
                      <p className="m-0 font-mono text-[11px] text-[#5E3E82]">
                        {device.lastIpAddress || '—'}
                      </p>
                      <p className="m-0 mt-0.5 truncate text-[11px] text-[var(--muted)]">
                        {device.lastLocation || 'Location unavailable'}
                      </p>
                    </div>
                    <div className="text-[11px] text-[var(--muted)]">
                      First seen: {formatIstDateTime(device.firstSeenAt)}
                    </div>
                    <div className="text-[11px] font-medium text-[var(--ink)] sm:text-right">
                      Last online: {formatRelativeTime(device.lastSeenAt)}
                      <span className="block text-[10.5px] font-normal text-[var(--muted)]">
                        {formatIstDateTime(device.lastSeenAt)}
                      </span>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      </PanelCard>
    </div>
  );
}
