'use client';

import React, { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import {
  Bell,
  ChevronDown,
  Lock,
  LogOut,
  Menu,
  PanelLeftClose,
  PanelLeftOpen,
  Search,
  Settings,
  ShieldCheck,
  Unlock
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { getInitials } from '../../lib/format';

export function Breadcrumbs({ section, detail }: { section: string; detail?: string }) {
  return (
    <div className="hidden items-center gap-2 whitespace-nowrap text-[10px] font-semibold tracking-[0.14em] text-[#9A8FA0] uppercase xl:flex">
      <span>MISS KARNATAKA</span>
      <span className="text-[#C0B5C4]">/</span>
      <span className={detail ? '' : 'text-[#5A4864]'}>{section}</span>
      {detail && (
        <>
          <span className="text-[#C0B5C4]">/</span>
          <span className="text-[#5A4864]">{detail}</span>
        </>
      )}
    </div>
  );
}

export function EditionSwitcher() {
  const { editions, selectedEditionId, selectEdition, isLoading } = useEdition();

  return (
    <div className="relative">
      <select
        aria-label="Select pageant edition"
        value={selectedEditionId ?? ''}
        disabled={isLoading || editions.length === 0}
        onChange={(e) => selectEdition(e.target.value)}
        className="h-9 max-w-[190px] truncate rounded-[10px] border border-[#E7DFEA] bg-white pr-7 pl-3 text-xs font-medium text-[#4F4058] focus:border-[#7955A5] focus:outline-none disabled:opacity-60"
      >
        {editions.length === 0 ? (
          <option value="">{isLoading ? 'Loading editions…' : 'No editions'}</option>
        ) : (
          editions.map((edition) => (
            <option key={edition.id} value={edition.id}>
              {edition.editionLabel || edition.title}
            </option>
          ))
        )}
      </select>
    </div>
  );
}

export function GlobalSearch() {
  const router = useRouter();
  const [term, setTerm] = useState('');
  const inputRef = useRef<HTMLInputElement | null>(null);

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
        return;
      }

      if (!isEditable && event.key === '/' && !event.metaKey && !event.ctrlKey && !event.altKey) {
        event.preventDefault();
        inputRef.current?.focus();
      }
    };

    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  const handleSubmit = (event: React.FormEvent) => {
    event.preventDefault();
    const cleaned = term.trim();
    if (!cleaned) return;
    router.push(`/applications?search=${encodeURIComponent(cleaned)}`);
  };

  return (
    <form
      onSubmit={handleSubmit}
      className="hidden h-9 w-48 items-center gap-2 rounded-[9px] border border-[#ECE6F0] bg-[#FAF8FB] px-3 text-xs text-[var(--ink)] sm:flex lg:w-64 xl:w-72"
    >
      <Search className="h-3.5 w-3.5 shrink-0 text-[#988D9D]" aria-hidden="true" />
      <input
        ref={inputRef}
        type="search"
        value={term}
        onChange={(e) => setTerm(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Escape') {
            e.currentTarget.blur();
          }
        }}
        placeholder="Search contestant code or name…"
        aria-label="Global contestant search"
        className="w-full border-0 bg-transparent text-xs text-[var(--ink)] placeholder:text-[#988D9D] focus:outline-none"
      />
      <kbd className="hidden rounded border border-[#E2D8E8] bg-white px-1.5 py-0.5 font-sans text-[10px] font-medium text-[#8B7D92] lg:inline-block">
        ⌘K
      </kbd>
    </form>
  );
}

export function NotificationCenter() {
  const router = useRouter();
  return (
    <button
      type="button"
      onClick={() => router.push('/notifications')}
      aria-label="Open notifications module"
      className="relative flex h-9 w-9 items-center justify-center rounded-[10px] border border-[var(--line)] bg-white text-[#65556E] transition-colors hover:bg-[#FAF7FB]"
    >
      <Bell className="h-4 w-4" />
    </button>
  );
}

export function UserProfileMenu() {
  const { user, roleLabel, signOut, hasCapability, activeStepUpScopes, revokeAllStepUps } =
    useAuth();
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
        className="flex items-center gap-2.5 rounded-xl px-1.5 py-1 text-left transition-colors hover:bg-[#F7F3F9]"
      >
        <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#E9D8BC] text-xs font-bold text-[#392740]">
          {initials}
        </span>
        <span className="hidden min-w-0 sm:block">
          <strong className="block max-w-[130px] truncate text-xs font-semibold text-[var(--ink)]">
            {displayName}
          </strong>
          <small className="block max-w-[130px] truncate text-[10px] text-[var(--muted)]">
            {roleLabel}
          </small>
        </span>
        {activeStepUpScopes.length > 0 && (
          <span
            title="Privileged step-up session active"
            className="hidden h-2 w-2 rounded-full bg-[#438A6C] sm:inline-block"
          />
        )}
        <ChevronDown className="hidden h-3.5 w-3.5 text-[var(--muted)] sm:block" />
      </button>

      {open && (
        <div
          role="menu"
          className="absolute right-0 z-30 mt-2 w-64 rounded-2xl border border-[var(--line)] bg-white p-2 shadow-xl"
        >
          <div className="border-b border-[var(--line)] px-3 py-2.5">
            <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">{displayName}</p>
            <p className="m-0 truncate text-[11px] text-[var(--muted)]">
              {user?.email || user?.phoneNumber || 'Authenticated Staff'}
            </p>
          </div>

          {activeStepUpScopes.length > 0 && (
            <div className="mt-1.5 rounded-xl border border-[#438A6C]/25 bg-[#F2FBF6] px-3 py-2">
              <div className="flex items-center justify-between gap-2 text-[11px] font-semibold text-[#2E6B52]">
                <span className="inline-flex items-center gap-1">
                  <Unlock className="h-3 w-3" />
                  Unlocked scopes ({activeStepUpScopes.length})
                </span>
                <button
                  type="button"
                  onClick={() => {
                    setOpen(false);
                    void revokeAllStepUps();
                  }}
                  className="inline-flex items-center gap-1 rounded-md bg-white px-1.5 py-0.5 text-[10px] font-semibold text-[#5E4A68] shadow-xs hover:bg-[#FAF7FB]"
                >
                  <Lock className="h-2.5 w-2.5" />
                  Lock
                </button>
              </div>
              <p className="mt-1 mb-0 truncate text-[10px] text-[#4C7A66]">
                {activeStepUpScopes.map((s) => s.scope).join(', ')}
              </p>
            </div>
          )}

          <div className="mt-1 space-y-0.5">
            <Link
              href="/settings"
              onClick={() => setOpen(false)}
              role="menuitem"
              className="flex items-center gap-2.5 rounded-xl px-3 py-2 text-xs font-medium text-[var(--ink)] no-underline hover:bg-[#F7F3F9]"
            >
              <Settings className="h-3.5 w-3.5 text-[#7955A5]" />
              Account &amp; MFA Settings
            </Link>
            {canReadAudit && (
              <Link
                href="/audit"
                onClick={() => setOpen(false)}
                role="menuitem"
                className="flex items-center gap-2.5 rounded-xl px-3 py-2 text-xs font-medium text-[var(--ink)] no-underline hover:bg-[#F7F3F9]"
              >
                <ShieldCheck className="h-3.5 w-3.5 text-[#438A6C]" />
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
              className="flex w-full items-center gap-2.5 rounded-xl px-3 py-2 text-left text-xs font-medium text-[#A24B47] hover:bg-[#FDF2F2]"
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
  onOpenMobileMenu
}: {
  section: string;
  detail?: string;
  sidebarCollapsed: boolean;
  onToggleCollapse: () => void;
  onOpenMobileMenu: () => void;
}) {
  return (
    <header className="sticky top-0 z-20 flex h-[72px] items-center justify-between gap-3 border-b border-[var(--line)] bg-[#FFFEFD]/92 px-4 backdrop-blur-md sm:px-7 lg:px-9">
      <div className="flex min-w-0 items-center gap-3">
        <button
          type="button"
          onClick={onOpenMobileMenu}
          aria-label="Open navigation menu"
          className="flex h-9 w-9 items-center justify-center rounded-[10px] border border-[var(--line)] bg-white text-[#65556E] lg:hidden"
        >
          <Menu className="h-4 w-4" />
        </button>
        <button
          type="button"
          onClick={onToggleCollapse}
          aria-label={sidebarCollapsed ? 'Expand sidebar' : 'Collapse sidebar'}
          className="hidden h-9 w-9 items-center justify-center rounded-[10px] border border-[var(--line)] bg-white text-[#65556E] hover:bg-[#FAF7FB] lg:flex"
        >
          {sidebarCollapsed ? (
            <PanelLeftOpen className="h-4 w-4" />
          ) : (
            <PanelLeftClose className="h-4 w-4" />
          )}
        </button>
        <Breadcrumbs section={section} detail={detail} />
      </div>

      <div className="flex items-center gap-2.5 sm:gap-3.5">
        <GlobalSearch />
        <EditionSwitcher />
        <NotificationCenter />
        <UserProfileMenu />
      </div>
    </header>
  );
}
