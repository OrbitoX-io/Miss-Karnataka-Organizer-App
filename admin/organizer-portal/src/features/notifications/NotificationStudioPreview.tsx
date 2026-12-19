'use client';

import React from 'react';
import {
  Bell,
  CalendarClock,
  CheckCircle2,
  Mail,
  ShieldCheck,
  Sparkles,
  Users,
} from 'lucide-react';
import { CrownMark } from '../../components/branding/BrandMarks';
import { GlassPanel } from '../../components/studio/StudioPrimitives';

export type PreviewChannelTab = 'push' | 'email';

interface NotificationStudioPreviewProps {
  previewTab: PreviewChannelTab;
  onPreviewTabChange: (tab: PreviewChannelTab) => void;
  title: string;
  body: string;
  audienceSummary: string;
  channelSummary: string;
  scheduleSummary: string;
  editionName: string;
  imageUrl?: string | null;
  hasPush: boolean;
  hasEmail: boolean;
}

/**
 * Side-by-side Push (FCM) phone mockup and Branded Email preview card
 * synchronized live with the draft campaign composer.
 */
export function NotificationStudioPreview({
  previewTab,
  onPreviewTabChange,
  title,
  body,
  audienceSummary,
  channelSummary,
  scheduleSummary,
  editionName,
  imageUrl,
  hasPush,
  hasEmail,
}: NotificationStudioPreviewProps) {
  const safeTitle = title.trim() || 'Your notification title appears here';
  const safeBody =
    body.trim() ||
    'Write a clear contestant update on the left to inspect how it appears across push and email.';

  const steps = [
    { num: '1', label: 'Save draft' },
    { num: '2', label: 'Preview audience' },
    { num: '3', label: 'Separate approval' },
    { num: '4', label: 'Schedule / send' },
  ];

  return (
    <GlassPanel
      title="Live channel preview"
      subtitle="Live message preview"
      action={
        <span className="inline-flex items-center gap-1 rounded-full bg-[#f4efff] px-2.5 py-1 text-[9.5px] font-extrabold tracking-[0.08em] text-[#6f49b7] uppercase">
          <Sparkles className="h-3 w-3" aria-hidden="true" />
          Live preview
        </span>
      }
    >
      <div className="space-y-4">
        {/* Preview Switcher */}
        <div className="inline-flex w-full rounded-[12px] border border-[#eee7f6] bg-[#faf7fd] p-1">
          <button
            type="button"
            onClick={() => onPreviewTabChange('push')}
            className={`inline-flex flex-1 items-center justify-center gap-1.5 rounded-[9px] px-3 py-1.5 text-[11px] font-bold transition-colors ${
              previewTab === 'push'
                ? 'bg-[#211a2b] text-white shadow-[0_6px_14px_rgba(33,26,43,0.16)]'
                : 'text-[#6e5f80] hover:text-[#241d30]'
            }`}
          >
            <Bell className="h-3.5 w-3.5" aria-hidden="true" />
            <span>Push preview</span>
            {!hasPush && (
              <span className="rounded-full bg-white/15 px-1.5 py-0.5 text-[9px] opacity-75">
                Off
              </span>
            )}
          </button>
          <button
            type="button"
            onClick={() => onPreviewTabChange('email')}
            className={`inline-flex flex-1 items-center justify-center gap-1.5 rounded-[9px] px-3 py-1.5 text-[11px] font-bold transition-colors ${
              previewTab === 'email'
                ? 'bg-[#211a2b] text-white shadow-[0_6px_14px_rgba(33,26,43,0.16)]'
                : 'text-[#6e5f80] hover:text-[#241d30]'
            }`}
          >
            <Mail className="h-3.5 w-3.5" aria-hidden="true" />
            <span>Email preview</span>
            {!hasEmail && (
              <span className="rounded-full bg-white/15 px-1.5 py-0.5 text-[9px] opacity-75">
                Off
              </span>
            )}
          </button>
        </div>

        {/* Mockup Viewport */}
        <div className="rounded-[18px] border border-[#eee7f6] bg-gradient-to-br from-[#faf7fd] via-[#fdfbff] to-[#f3ecfa] p-4">
          {previewTab === 'push' ? (
            <div className="mx-auto max-w-[330px] overflow-hidden rounded-[26px] border-[5px] border-[#211a2b] bg-[#1e1828] shadow-[0_18px_36px_rgba(33,26,43,0.16)]">
              <div className="flex items-center justify-between px-4 pt-2.5 pb-2 text-[10px] font-bold text-white/85">
                <span className="tabular-nums">9:41</span>
                <div className="h-1.5 w-14 rounded-full bg-white/20" aria-hidden="true" />
                <span className="text-[9px] tracking-[0.06em] uppercase">FCM</span>
              </div>

              <div className="rounded-t-[20px] bg-gradient-to-b from-[#f6f1fc] to-[#efe7f9] p-3">
                <div className="space-y-2 rounded-[16px] border border-white bg-white/95 p-3 shadow-[0_8px_18px_rgba(74,47,120,0.08)]">
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-2">
                      <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-[7px] bg-[#1e1928] p-1">
                        <CrownMark className="h-3.5 w-3.5" />
                      </span>
                      <span className="text-[10px] font-extrabold tracking-[0.08em] text-[#352b44] uppercase">
                        Miss Karnataka
                      </span>
                    </div>
                    <span className="text-[10px] font-semibold text-[#9a8faa]">now</span>
                  </div>

                  {imageUrl && (
                    <div className="overflow-hidden rounded-[10px] border border-[#eee7f6] bg-[#faf7fd]">
                      <img
                        src={imageUrl}
                        alt="Notification banner preview"
                        className="h-28 w-full object-cover"
                      />
                    </div>
                  )}

                  <div className="space-y-1">
                    <p className="m-0 text-[12.5px] leading-snug font-bold text-[#211a2b]">
                      {safeTitle}
                    </p>
                    <p className="m-0 line-clamp-4 text-[11px] leading-relaxed text-[#6b6078]">
                      {safeBody}
                    </p>
                  </div>
                </div>

                <div className="mt-3 flex items-center justify-between px-1 text-[9.5px] font-semibold text-[#8c7fa0]">
                  <span>Lock screen &amp; in-app tray</span>
                  <span>{hasPush ? 'FCM active' : 'FCM disabled'}</span>
                </div>
              </div>
            </div>
          ) : (
            <div className="overflow-hidden rounded-[16px] border border-[#e7ddf3] bg-white shadow-[0_12px_28px_rgba(74,47,120,0.08)]">
              {/* Inbox Topbar */}
              <div className="flex items-center justify-between gap-2 border-b border-[#f0eaf7] bg-[#faf7fd] px-3.5 py-2 text-[10px] text-[#7a6d8b]">
                <div className="min-w-0 truncate">
                  <span className="font-extrabold text-[#241d30]">Subject: </span>
                  <span className="font-medium text-[#5c4f6d]">{safeTitle}</span>
                </div>
                <span className="shrink-0 rounded-full bg-white px-2 py-0.5 text-[9px] font-bold text-[#6f49b7]">
                  {hasEmail ? 'EMAIL' : 'DISABLED'}
                </span>
              </div>

              {/* Branded Miss Karnataka Header */}
              <div className="flex items-center justify-between bg-[#211a2b] px-4 py-3 text-white">
                <div className="flex items-center gap-2.5">
                  <CrownMark className="h-6 w-6 shrink-0" />
                  <div>
                    <div className="font-editorial text-[14px] font-semibold tracking-[0.12em] text-[#F2DFB8]">
                      MISS KARNATAKA
                    </div>
                    <div className="text-[9px] font-semibold tracking-[0.12em] text-[#bbaec2] uppercase">
                      {editionName}
                    </div>
                  </div>
                </div>
                <span className="rounded-full border border-white/15 bg-white/10 px-2 py-0.5 text-[9px] font-bold tracking-[0.06em] text-[#F2DFB8] uppercase">
                  Official Update
                </span>
              </div>

              {imageUrl && (
                <div className="border-b border-[#f0eaf7] bg-[#faf7fd]">
                  <img
                    src={imageUrl}
                    alt="Email hero banner preview"
                    className="h-32 w-full object-cover"
                  />
                </div>
              )}

              {/* Email Body Card */}
              <div className="space-y-3 p-4">
                <div className="inline-flex items-center gap-1 rounded-full bg-[#f4efff] px-2.5 py-0.5 text-[9.5px] font-extrabold tracking-[0.06em] text-[#6f49b7] uppercase">
                  {audienceSummary}
                </div>
                <h4 className="font-editorial m-0 text-[18px] leading-snug font-semibold text-[#211a2b]">
                  {safeTitle}
                </h4>
                <p className="m-0 whitespace-pre-line text-[12px] leading-relaxed text-[#5c506b]">
                  {safeBody}
                </p>
                <div className="pt-1">
                  <span className="inline-flex items-center gap-1.5 rounded-[10px] bg-[#211a2b] px-3.5 py-2 text-[11px] font-bold text-white">
                    Open Applicant Portal
                  </span>
                </div>
              </div>

              <div className="border-t border-[#f2ecf8] bg-[#faf7fd] px-4 py-2.5 text-[9.5px] text-[#9488a3]">
                Sent by Miss Karnataka Organizer Platform · {editionName}
              </div>
            </div>
          )}
        </div>

        {/* Live Metadata Rows */}
        <div className="divide-y divide-[#f2ecf8] rounded-[14px] border border-[#eee7f6] bg-white px-3.5">
          <div className="flex items-center justify-between gap-3 py-2.5 text-[11px]">
            <span className="inline-flex items-center gap-1.5 font-semibold text-[#7b6e8d]">
              <Users className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
              Campaign audience
            </span>
            <span className="text-right font-bold text-[#241d30]">{audienceSummary}</span>
          </div>
          <div className="flex items-center justify-between gap-3 py-2.5 text-[11px]">
            <span className="inline-flex items-center gap-1.5 font-semibold text-[#7b6e8d]">
              <CalendarClock className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
              Delivery schedule
            </span>
            <span className="text-right font-bold text-[#241d30]">{scheduleSummary}</span>
          </div>
          <div className="flex items-center justify-between gap-3 py-2.5 text-[11px]">
            <span className="inline-flex items-center gap-1.5 font-semibold text-[#7b6e8d]">
              <ShieldCheck className="h-3.5 w-3.5 text-[#438A6C]" aria-hidden="true" />
              Channel &amp; governance
            </span>
            <span className="text-right font-bold text-[#241d30]">
              {channelSummary} · Dual approval
            </span>
          </div>
        </div>

        {/* 4-Step Workflow Strip */}
        <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
          {steps.map((step, idx) => (
            <div
              key={step.num}
              className={`rounded-[11px] border px-2.5 py-2 text-center ${
                idx === 0
                  ? 'border-[#d6c4ef] bg-[#f4efff] text-[#4b3175]'
                  : 'border-[#efe9f6] bg-[#faf7fd] text-[#7a6d8b]'
              }`}
            >
              <div className="inline-flex items-center justify-center gap-1 text-[10px] font-extrabold">
                {idx === 0 ? (
                  <CheckCircle2 className="h-3 w-3 text-[#6f49b7]" aria-hidden="true" />
                ) : (
                  <span>{step.num}.</span>
                )}
                <span>{step.label}</span>
              </div>
            </div>
          ))}
        </div>
      </div>
    </GlassPanel>
  );
}
