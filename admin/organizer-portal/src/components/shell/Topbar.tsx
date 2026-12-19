'use client';

import React, { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import {
  ArrowUpRight,
  Bell,
  Calendar,
  Check,
  ChevronDown,
  Loader2,
  LogOut,
  Menu,
  PanelLeftClose,
  PanelLeftOpen,
  Search,
  Settings,
  ShieldCheck,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { applicationsService } from '../../services/applications.service';
import { notificationsService } from '../../services/notifications.service';
import { formatRelativeTime, getInitials } from '../../lib/format';
import { getContestantCodeSummary } from '../../features/contestants/contestant-labels';
import { StatusBadge } from '../feedback/StatusBadge';

export function Breadcrumbs({ section, detail }: { section: string; detail?: string }) {
  return (
    <div className="flex min-w-0 items-center gap-1.5 whitespace-nowrap text-[10px] font-bold tracking-[0.13em] text-[#aaa1b2] uppercase">
      <Link href="/overview" className="hidden no-underline hover:text-[#68547f] sm:inline">
        MISS KARNATAKA
      </Link>
      <span className="hidden text-[#c6bdd0] sm:inline">/</span>
      <span className={detail ? 'truncate' : 'truncate text-[#68547f]'}>{section}</span>
      {detail && (
        <>
          <span className="text-[#c6bdd0]">/</span>
          <span className="truncate text-[#68547f]">{detail}</span>
        </>
      )}
    </div>
  );
}

export function EditionSwitcher() {
  const { editions, selectedEdition, selectedEditionId, selectEdition, isLoading } = useEdition();
  const { hasCapability } = useAuth();
  const [open, setOpen] = useState(false);
  const containerRef = useRef<HTMLDivElement | null>(null);
  const triggerRef = useRef<HTMLButtonElement | null>(null);
  const canReadEditions = hasCapability('EVENT_READ');

  useEffect(() => {
    if (!open) return;
    const onPointerDown = (event: MouseEvent) => {
      if (
        containerRef.current &&
        event.target instanceof Node &&
        !containerRef.current.contains(event.target)
      ) {
        setOpen(false);
      }
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        setOpen(false);
        triggerRef.current?.focus();
      }
    };
    document.addEventListener('mousedown', onPointerDown);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onPointerDown);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [open]);

  const activeLabel =
    selectedEdition?.editionLabel ||
    selectedEdition?.title ||
    (isLoading ? 'Loading editions…' : 'No editions');

  const isLiveState =
    selectedEdition?.state === 'REGISTRATION_OPEN' || selectedEdition?.state === 'IN_PROGRESS';

  return (
    <div ref={containerRef} className="relative">
      <button
        ref={triggerRef}
        type="button"
        aria-label="Select pageant edition"
        aria-expanded={open}
        aria-haspopup="listbox"
        disabled={isLoading || editions.length === 0}
        onClick={() => setOpen((prev) => !prev)}
        className={`flex h-9 max-w-[168px] items-center gap-2 rounded-[12px] border px-2.5 text-[11px] font-semibold text-[#3b2f4a] shadow-[0_4px_14px_rgba(88,68,128,0.045)] transition-all focus:outline-none disabled:cursor-not-allowed disabled:opacity-60 sm:max-w-[205px] ${
          open
            ? 'border-[#cbb6eb] bg-white shadow-[0_8px_22px_rgba(111,73,183,0.12)]'
            : 'border-white/95 bg-white/85 hover:border-[#dfd1f4] hover:bg-white'
        }`}
      >
        <span
          aria-hidden="true"
          className={`h-2 w-2 shrink-0 rounded-full ${
            isLiveState
              ? 'bg-[#4f9b83] shadow-[0_0_0_3px_rgba(79,155,131,0.16)]'
              : selectedEdition
                ? 'bg-[#8d63d7] shadow-[0_0_0_3px_rgba(141,99,215,0.14)]'
                : 'bg-[#c5bdd0]'
          }`}
        />
        <span className="min-w-0 flex-1 truncate text-left">{activeLabel}</span>
        <ChevronDown
          className={`h-3.5 w-3.5 shrink-0 text-[#8c849a] transition-transform duration-150 ${
            open ? 'rotate-180 text-[#6f49b7]' : ''
          }`}
          aria-hidden="true"
        />
      </button>

      {open && (
        <div
          role="listbox"
          aria-label="Pageant editions"
          className="absolute right-0 z-40 mt-2 w-72 overflow-hidden rounded-[18px] border border-white/95 bg-white/96 p-2 shadow-[0_18px_45px_rgba(68,50,104,0.16)] backdrop-blur-xl"
        >
          <div className="flex items-center justify-between border-b border-[var(--lav-line)] px-2.5 pt-1 pb-2">
            <span className="text-[10px] font-bold tracking-[0.12em] text-[#9b90aa] uppercase">
              Pageant editions
            </span>
            <span className="rounded-full bg-[#f1eaff] px-2 py-0.5 text-[9.5px] font-bold text-[#6f49b7] tabular-nums">
              {editions.length}
            </span>
          </div>

          <div className="mt-1.5 max-h-64 space-y-1 overflow-y-auto pr-0.5">
            {editions.map((edition) => {
              const isSelected = edition.id === selectedEditionId;
              return (
                <button
                  key={edition.id}
                  type="button"
                  role="option"
                  aria-selected={isSelected}
                  onClick={() => {
                    selectEdition(edition.id);
                    setOpen(false);
                  }}
                  className={`flex w-full items-center justify-between gap-2.5 rounded-[12px] border px-2.5 py-2 text-left transition-colors ${
                    isSelected
                      ? 'border-[#e4d7f7] bg-[#f4effb] text-[#241a32]'
                      : 'border-transparent bg-transparent text-[#4b3f5a] hover:bg-[#faf7fd]'
                  }`}
                >
                  <div className="flex min-w-0 items-center gap-2.5">
                    <span
                      className={`flex h-7 w-7 shrink-0 items-center justify-center rounded-[10px] ${
                        isSelected
                          ? 'bg-white text-[#6f49b7] shadow-[0_2px_8px_rgba(111,73,183,0.12)]'
                          : 'bg-[#f4effb] text-[#9a8fb0]'
                      }`}
                    >
                      <Calendar className="h-3.5 w-3.5" aria-hidden="true" />
                    </span>
                    <div className="min-w-0">
                      <p className="m-0 truncate text-[11.5px] font-bold text-[#211b2b]">
                        {edition.editionLabel || edition.title}
                      </p>
                      <p className="m-0 mt-0.5 truncate text-[10px] text-[#8c849a]">
                        {edition.title}
                      </p>
                    </div>
                  </div>
                  <div className="flex shrink-0 items-center gap-1.5">
                    <StatusBadge status={edition.state} />
                    {isSelected && (
                      <Check className="h-3.5 w-3.5 text-[#6f49b7]" aria-hidden="true" />
                    )}
                  </div>
                </button>
              );
            })}
          </div>

          {canReadEditions && (
            <div className="mt-1.5 border-t border-[var(--lav-line)] pt-1.5">
              <Link
                href="/editions"
                onClick={() => setOpen(false)}
                className="flex items-center justify-between rounded-[10px] px-2.5 py-1.5 text-[11px] font-bold text-[#6f49b7] no-underline hover:bg-[#f4effb]"
              >
                <span>Manage all editions</span>
                <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
              </Link>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

export function GlobalSearch() {
  const router = useRouter();
  const { hasCapability } = useAuth();
  const { selectedEditionId } = useEdition();
  const [term, setTerm] = useState('');
  const [debouncedTerm, setDebouncedTerm] = useState('');
  const [dropdownOpen, setDropdownOpen] = useState(false);
  const inputRef = useRef<HTMLInputElement | null>(null);
  const containerRef = useRef<HTMLDivElement | null>(null);

  const canSearch = Boolean(selectedEditionId) && hasCapability('APPLICATION_READ');

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedTerm(term.trim());
    }, 250);
    return () => window.clearTimeout(timer);
  }, [term]);

  const searchQuery = useQuery({
    queryKey: ['admin', 'global-search', selectedEditionId, debouncedTerm],
    queryFn: () =>
      applicationsService.listApplications(selectedEditionId!, {
        search: debouncedTerm,
        limit: 6,
      }),
    enabled: canSearch && debouncedTerm.length >= 2 && dropdownOpen,
    staleTime: 15_000,
  });

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      const target = event.target as HTMLElement | null;
      const isEditable =
        target instanceof HTMLInputElement ||
        target instanceof HTMLTextAreaElement ||
        target instanceof HTMLSelectElement ||
        Boolean(target?.isContentEditable);

      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        inputRef.current?.focus();
        inputRef.current?.select();
        setDropdownOpen(true);
        return;
      }

      if (!isEditable && event.key === '/' && !event.metaKey && !event.ctrlKey && !event.altKey) {
        event.preventDefault();
        inputRef.current?.focus();
        setDropdownOpen(true);
      }
    };

    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  useEffect(() => {
    if (!dropdownOpen) return;
    const onPointerDown = (event: MouseEvent) => {
      if (
        containerRef.current &&
        event.target instanceof Node &&
        !containerRef.current.contains(event.target)
      ) {
        setDropdownOpen(false);
      }
    };
    document.addEventListener('mousedown', onPointerDown);
    return () => document.removeEventListener('mousedown', onPointerDown);
  }, [dropdownOpen]);

  const handleSubmit = (event: React.FormEvent) => {
    event.preventDefault();
    const cleaned = term.trim();
    if (!cleaned) return;
    setDropdownOpen(false);
    router.push(`/contestants?search=${encodeURIComponent(cleaned)}`);
  };

  const results = searchQuery.data?.items ?? [];
  const showResults = dropdownOpen && debouncedTerm.length >= 2 && canSearch;

  return (
    <div ref={containerRef} className="relative hidden sm:block">
      <form
        onSubmit={handleSubmit}
        className="flex h-9 w-44 items-center gap-2 rounded-[12px] border border-white/95 bg-white/75 px-3 text-xs text-[var(--ink)] shadow-[0_4px_14px_rgba(88,68,128,0.04)] lg:w-56 xl:w-64"
      >
        <Search className="h-3.5 w-3.5 shrink-0 text-[#a39aac]" aria-hidden="true" />
        <input
          ref={inputRef}
          type="search"
          value={term}
          onFocus={() => setDropdownOpen(true)}
          onChange={(e) => {
            setTerm(e.target.value);
            setDropdownOpen(true);
          }}
          onKeyDown={(e) => {
            if (e.key === 'Escape') {
              setDropdownOpen(false);
              e.currentTarget.blur();
            }
          }}
          placeholder="Search contestants…"
          aria-label="Global contestant search"
          className="w-full min-w-0 border-0 bg-transparent text-[11px] text-[#211b2b] placeholder:text-[#aaa2b3] focus:outline-none"
        />
        <kbd className="hidden rounded-md border border-[#e7dff0] bg-white px-1.5 py-0.5 font-sans text-[9.5px] font-semibold text-[#8b7d92] lg:inline-block">
          ⌘K
        </kbd>
      </form>

      {showResults && (
        <div
          role="region"
          aria-label="Contestant search results"
          className="absolute right-0 z-40 mt-2 w-80 overflow-hidden rounded-[18px] border border-white/95 bg-white/96 p-2 shadow-[0_18px_45px_rgba(68,50,104,0.16)] backdrop-blur-xl"
        >
          {searchQuery.isLoading ? (
            <div className="flex items-center gap-2 px-3 py-3 text-xs text-[#8c849a]">
              <Loader2 className="h-3.5 w-3.5 animate-spin text-[#6f49b7]" />
              Searching contestants…
            </div>
          ) : searchQuery.error ? (
            <div className="px-3 py-2.5 text-xs text-[#ad5e5b]">
              Unable to search contestants right now.
            </div>
          ) : results.length === 0 ? (
            <div className="px-3 py-3 text-xs text-[#8c849a]">
              No contestants matched &ldquo;{debouncedTerm}&rdquo;.
            </div>
          ) : (
            <div className="space-y-0.5">
              {results.map((app) => {
                const code = getContestantCodeSummary(app);
                const status =
                  app.applicationState === 'SUBMITTED' && app.reviewState !== 'NOT_STARTED'
                    ? app.reviewState
                    : app.applicationState;
                return (
                  <Link
                    key={app.id}
                    href={`/contestants/${app.id}`}
                    onClick={() => setDropdownOpen(false)}
                    className="flex items-center justify-between gap-2.5 rounded-[12px] px-2.5 py-2 no-underline transition-colors hover:bg-[#f4effb]"
                  >
                    <div className="flex min-w-0 items-center gap-2.5">
                      <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-gradient-to-br from-[#e6ddfb] to-[#f8e5f4] text-[10px] font-extrabold text-[#75539d]">
                        {getInitials(app.fullName, 'MK')}
                      </span>
                      <div className="min-w-0">
                        <p className="m-0 truncate text-xs font-semibold text-[#211b2b]">
                          {app.fullName || 'Unnamed Applicant'}
                        </p>
                        <p className="m-0 truncate text-[10px] text-[#8c849a]">
                          {code.label}
                          {app.currentDistrict?.name ? ` · ${app.currentDistrict.name}` : ''}
                        </p>
                      </div>
                    </div>
                    <StatusBadge status={status} />
                  </Link>
                );
              })}
            </div>
          )}

          <div className="mt-1 border-t border-[var(--lav-line)] pt-1.5">
            <Link
              href={`/contestants?search=${encodeURIComponent(debouncedTerm)}`}
              onClick={() => setDropdownOpen(false)}
              className="flex items-center justify-between rounded-[10px] px-2.5 py-1.5 text-[11px] font-bold text-[#6f49b7] no-underline hover:bg-[#f4effb]"
            >
              <span>View all results in Contestants</span>
              <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          </div>
        </div>
      )}
    </div>
  );
}

export function NotificationCenter() {
  const { status, hasCapability } = useAuth();
  const { selectedEditionId } = useEdition();
  const [open, setOpen] = useState(false);
  const containerRef = useRef<HTMLDivElement | null>(null);

  const canReadNotifications =
    status === 'authenticated' && Boolean(selectedEditionId) && hasCapability('NOTIFICATION_READ');

  const campaignsQuery = useQuery({
    queryKey: ['admin', 'notification-campaigns', selectedEditionId, 'badge'],
    queryFn: () => notificationsService.listCampaigns(selectedEditionId!, { limit: 25 }),
    enabled: canReadNotifications,
    staleTime: 30_000,
  });

  useEffect(() => {
    if (!open) return;
    const onPointerDown = (event: MouseEvent) => {
      if (
        containerRef.current &&
        event.target instanceof Node &&
        !containerRef.current.contains(event.target)
      ) {
        setOpen(false);
      }
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setOpen(false);
    };
    document.addEventListener('mousedown', onPointerDown);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onPointerDown);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [open]);

  const campaigns = campaignsQuery.data?.items ?? [];
  const pendingCampaigns = campaigns.filter((c) =>
    ['DRAFT', 'PENDING_APPROVAL', 'APPROVED', 'SCHEDULED', 'SENDING'].includes(c.state),
  );
  const hasUnreadOrPending = pendingCampaigns.length > 0;

  return (
    <div ref={containerRef} className="relative">
      <button
        type="button"
        onClick={() => setOpen((prev) => !prev)}
        aria-expanded={open}
        aria-haspopup="dialog"
        aria-label="Notifications"
        className="relative flex h-9 w-9 items-center justify-center rounded-[12px] border border-white/95 bg-white/80 text-[#72677e] shadow-[0_4px_14px_rgba(88,68,128,0.04)] transition-colors hover:bg-white"
      >
        <Bell className="h-4 w-4" />
        {hasUnreadOrPending && (
          <span
            aria-label={`${pendingCampaigns.length} pending notification campaigns`}
            className="absolute top-1.5 right-2 h-2 w-2 rounded-full border border-white bg-[#d77cc4]"
          />
        )}
      </button>

      {open && (
        <div
          role="dialog"
          aria-label="Notification campaigns"
          className="absolute right-0 z-40 mt-2 w-80 rounded-[18px] border border-white/95 bg-white/96 p-3 shadow-[0_18px_45px_rgba(68,50,104,0.16)] backdrop-blur-xl"
        >
          <div className="flex items-center justify-between border-b border-[var(--lav-line)] pb-2">
            <div>
              <h3 className="m-0 text-xs font-bold text-[#211b2b]">Notifications</h3>
              <p className="m-0 text-[10px] text-[#8c849a]">
                {canReadNotifications
                  ? `${pendingCampaigns.length} pending or in-flight campaigns`
                  : 'Notification permissions required'}
              </p>
            </div>
            {canReadNotifications && (
              <Link
                href="/notifications"
                onClick={() => setOpen(false)}
                className="text-[10.5px] font-bold text-[#6f49b7] no-underline hover:underline"
              >
                Open all
              </Link>
            )}
          </div>

          <div className="mt-2 space-y-1.5">
            {!canReadNotifications ? (
              <p className="m-0 py-3 text-center text-xs text-[#8c849a]">
                Your role does not include notification campaign access.
              </p>
            ) : campaignsQuery.isLoading ? (
              <p className="m-0 py-3 text-center text-xs text-[#8c849a]">Loading campaigns…</p>
            ) : campaignsQuery.error ? (
              <p className="m-0 py-3 text-center text-xs text-[#ad5e5b]">
                Unable to load recent notification campaigns.
              </p>
            ) : campaigns.length === 0 ? (
              <p className="m-0 py-3 text-center text-xs text-[#8c849a]">
                No notification campaigns created for this edition yet.
              </p>
            ) : (
              campaigns.slice(0, 4).map((campaign) => (
                <Link
                  key={campaign.id}
                  href="/notifications"
                  onClick={() => setOpen(false)}
                  className="block rounded-[12px] bg-[#f8f5fc] p-2.5 no-underline transition-colors hover:bg-[#f1eaff]"
                >
                  <div className="flex items-center justify-between gap-2">
                    <span className="truncate text-xs font-semibold text-[#211b2b]">
                      {campaign.title}
                    </span>
                    <StatusBadge status={campaign.state} />
                  </div>
                  <div className="mt-1 flex items-center justify-between text-[10px] text-[#8c849a]">
                    <span>
                      {typeof campaign.resolvedCount === 'number'
                        ? `${campaign.resolvedCount} recipients`
                        : campaign.audienceSpecJson.segment.replaceAll('_', ' ')}
                    </span>
                    <span>{formatRelativeTime(campaign.updatedAt || campaign.createdAt)}</span>
                  </div>
                </Link>
              ))
            )}
          </div>

          {canReadNotifications && (
            <div className="mt-2.5 flex items-center justify-between border-t border-[var(--lav-line)] pt-2">
              <Link
                href="/notifications"
                onClick={() => setOpen(false)}
                className="inline-flex items-center gap-1 text-[11px] font-bold text-[#6f49b7] no-underline hover:underline"
              >
                Manage campaigns
                <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
              </Link>
              {hasCapability('NOTIFICATION_DRAFT') && (
                <Link
                  href="/notifications"
                  onClick={() => setOpen(false)}
                  className="rounded-lg bg-[#201927] px-2.5 py-1 text-[10.5px] font-semibold text-white no-underline hover:bg-[#352742]"
                >
                  New campaign
                </Link>
              )}
            </div>
          )}
        </div>
      )}
    </div>
  );
}

export function UserProfileMenu() {
  const { user, roleLabel, signOut, hasCapability } = useAuth();
  const [open, setOpen] = useState(false);
  const menuContainerRef = useRef<HTMLDivElement | null>(null);
  const displayName = user?.displayName || user?.email || 'Organizer Admin';
  const initials = getInitials(displayName, 'MK');
  const canReadAudit = hasCapability('AUDIT_READ');

  useEffect(() => {
    if (!open) return;
    const handlePointerDown = (event: MouseEvent) => {
      if (
        menuContainerRef.current &&
        event.target instanceof Node &&
        !menuContainerRef.current.contains(event.target)
      ) {
        setOpen(false);
      }
    };
    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        setOpen(false);
      }
    };
    document.addEventListener('mousedown', handlePointerDown);
    window.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('mousedown', handlePointerDown);
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [open]);

  return (
    <div ref={menuContainerRef} className="relative">
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        aria-expanded={open}
        aria-haspopup="menu"
        aria-label="Open organizer profile menu"
        className="flex items-center gap-2 rounded-full p-0.5 text-left transition-colors hover:bg-white/60 sm:rounded-[12px] sm:px-1.5 sm:py-1"
      >
        <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-gradient-to-br from-[#e7d7fc] to-[#f7dff2] text-[10px] font-extrabold text-[#64478e] shadow-xs">
          {initials}
        </span>
        <span className="hidden min-w-0 xl:block">
          <strong className="block max-w-[120px] truncate text-[11px] font-bold text-[#211b2b]">
            {displayName}
          </strong>
          <small className="block max-w-[120px] truncate text-[9.5px] text-[#8c849a]">
            {roleLabel}
          </small>
        </span>
        <ChevronDown className="hidden h-3.5 w-3.5 text-[#8c849a] xl:block" />
      </button>

      {open && (
        <div
          role="menu"
          className="absolute right-0 z-40 mt-2 w-64 rounded-[18px] border border-white/95 bg-white/96 p-2 shadow-[0_18px_45px_rgba(68,50,104,0.16)] backdrop-blur-xl"
        >
          <div className="border-b border-[var(--lav-line)] px-3 py-2.5">
            <p className="m-0 truncate text-xs font-bold text-[#211b2b]">{displayName}</p>
            <p className="m-0 truncate text-[11px] text-[#8c849a]">
              {user?.email || user?.phoneNumber || 'Authenticated Staff'}
            </p>
          </div>

          <div className="mt-1 space-y-0.5">
            <Link
              href="/settings"
              onClick={() => setOpen(false)}
              role="menuitem"
              className="flex items-center gap-2.5 rounded-xl px-3 py-2 text-xs font-medium text-[#211b2b] no-underline hover:bg-[#f4effb]"
            >
              <Settings className="h-3.5 w-3.5 text-[#6f49b7]" />
              Account &amp; Settings
            </Link>
            {canReadAudit && (
              <Link
                href="/audit"
                onClick={() => setOpen(false)}
                role="menuitem"
                className="flex items-center gap-2.5 rounded-xl px-3 py-2 text-xs font-medium text-[#211b2b] no-underline hover:bg-[#f4effb]"
              >
                <ShieldCheck className="h-3.5 w-3.5 text-[#4f9b83]" />
                Audit Trail
              </Link>
            )}
            <button
              type="button"
              role="menuitem"
              onClick={() => {
                setOpen(false);
                void signOut();
              }}
              className="flex w-full items-center gap-2.5 rounded-xl px-3 py-2 text-left text-xs font-medium text-[#a24b47] hover:bg-[#fdf2f2]"
            >
              <LogOut className="h-3.5 w-3.5" />
              Sign out
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

export function Topbar({
  section,
  detail,
  sidebarCollapsed,
  onToggleCollapse,
  onOpenMobileMenu,
}: {
  section: string;
  detail?: string;
  sidebarCollapsed: boolean;
  onToggleCollapse: () => void;
  onOpenMobileMenu: () => void;
}) {
  return (
    <header className="relative z-30 flex h-14 shrink-0 items-center justify-between gap-2.5 rounded-[18px] border border-white/90 bg-white/75 px-2.5 py-1.5 shadow-[0_6px_20px_rgba(77,62,114,0.06)] backdrop-blur-md">
      <div className="flex min-w-0 items-center gap-2.5">
        <button
          type="button"
          onClick={onOpenMobileMenu}
          aria-label="Open navigation menu"
          className="flex h-9 w-9 shrink-0 items-center justify-center rounded-[12px] border border-[var(--lav-line)] bg-white text-[#6f49b7] lg:hidden"
        >
          <Menu className="h-4 w-4" />
        </button>
        <button
          type="button"
          onClick={onToggleCollapse}
          aria-label={sidebarCollapsed ? 'Expand sidebar' : 'Collapse sidebar'}
          className="hidden h-9 w-9 shrink-0 items-center justify-center rounded-[12px] border border-white/95 bg-white/80 text-[#72677e] shadow-[0_4px_14px_rgba(88,68,128,0.04)] hover:bg-white lg:flex"
        >
          {sidebarCollapsed ? (
            <PanelLeftOpen className="h-4 w-4" />
          ) : (
            <PanelLeftClose className="h-4 w-4" />
          )}
        </button>
        <Breadcrumbs section={section} detail={detail} />
      </div>

      <div className="flex shrink-0 items-center gap-2 sm:gap-2.5">
        <GlobalSearch />
        <EditionSwitcher />
        <NotificationCenter />
        <UserProfileMenu />
      </div>
    </header>
  );
}
