'use client';

import React, { useEffect, useMemo } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import { AnimatePresence, motion } from 'framer-motion';
import {
  ArrowUpRight,
  Award,
  BarChart3,
  Bell,
  CalendarDays,
  CreditCard,
  Crown,
  FileLock2,
  Film,
  Handshake,
  Images,
  LayoutDashboard,
  LifeBuoy,
  MoreHorizontal,
  Radio,
  ScrollText,
  Settings,
  ShieldCheck,
  Sparkles,
  Trophy,
  UserCog,
  Users,
  X,
} from 'lucide-react';
import {
  ADMIN_NAV_ITEMS,
  NAV_GROUPS,
  type AdminNavItem,
  type NavIconKey,
} from '../../permissions/nav';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { applicationsService } from '../../services/applications.service';
import { notificationsService } from '../../services/notifications.service';
import { getInitials } from '../../lib/format';
import { CrownMark, MissKarnatakaLogo } from '../branding/BrandMarks';

const ICON_MAP: Record<NavIconKey, React.ComponentType<{ className?: string }>> = {
  overview: LayoutDashboard,
  editions: Crown,
  contestants: Users,
  helpCentre: LifeBuoy,
  portfolio: Images,
  identity: ShieldCheck,
  selection: Award,
  payments: CreditCard,
  titleholders: Trophy,
  sponsors: Handshake,
  events: CalendarDays,
  live: Radio,
  videos: Film,
  notifications: Bell,
  reports: BarChart3,
  staff: UserCog,
  privacy: FileLock2,
  audit: ScrollText,
  settings: Settings,
};

function useSidebarCounts(): Record<string, number> {
  const { status, hasCapability } = useAuth();
  const { selectedEditionId } = useEdition();
  const canReadDashboard =
    status === 'authenticated' && Boolean(selectedEditionId) && hasCapability('DASHBOARD_READ');
  const canReadNotifications =
    status === 'authenticated' && Boolean(selectedEditionId) && hasCapability('NOTIFICATION_READ');

  const dashboardQuery = useQuery({
    queryKey: ['admin', 'dashboard', selectedEditionId],
    queryFn: () => applicationsService.getDashboard(selectedEditionId!),
    enabled: canReadDashboard,
    staleTime: 30_000,
  });

  const campaignsQuery = useQuery({
    queryKey: ['admin', 'notification-campaigns', selectedEditionId, 'badge'],
    queryFn: () => notificationsService.listCampaigns(selectedEditionId!, { limit: 25 }),
    enabled: canReadNotifications,
    staleTime: 30_000,
  });

  return useMemo(() => {
    const counts: Record<string, number> = {};
    const dash = dashboardQuery.data;
    if (dash) {
      if (dash.totalApplications > 0) {
        counts.contestants = dash.totalApplications;
      }
      if (dash.pendingReviewCount > 0) {
        counts['portfolio-review'] = dash.pendingReviewCount;
      }
      if (dash.pendingIdCount > 0) {
        counts['identity-verification'] = dash.pendingIdCount;
      }
      const financeAttention = (dash.paymentExceptions ?? 0) + (dash.pendingRefundCount ?? 0);
      if (financeAttention > 0) {
        counts.finance = financeAttention;
      }
    }
    const campaigns = campaignsQuery.data?.items ?? [];
    const activeCampaigns = campaigns.filter((c) =>
      ['DRAFT', 'PENDING_APPROVAL', 'APPROVED', 'SCHEDULED', 'SENDING'].includes(c.state),
    ).length;
    if (activeCampaigns > 0) {
      counts.notifications = activeCampaigns;
    }
    return counts;
  }, [dashboardQuery.data, campaignsQuery.data]);
}

export function SidebarBrand({ collapsed = false }: { collapsed?: boolean }) {
  return (
    <div className="px-1.5 pb-4 pt-0.5">
      {collapsed ? (
        <div className="flex justify-center py-1">
          <div className="flex h-10 w-10 items-center justify-center rounded-[13px] bg-[#1e1928] p-1.5 shadow-[0_8px_18px_rgba(35,25,48,0.18)]">
            <CrownMark className="h-6 w-7" />
          </div>
        </div>
      ) : (
        <Link href="/overview" className="block no-underline">
          <MissKarnatakaLogo variant="studio" />
        </Link>
      )}
    </div>
  );
}

export function SidebarNavigationItem({
  item,
  active,
  collapsed = false,
  badgeCount,
  onSelect,
}: {
  item: AdminNavItem;
  active: boolean;
  collapsed?: boolean;
  badgeCount?: number;
  onSelect?: () => void;
}) {
  const Icon = ICON_MAP[item.icon];
  return (
    <Link
      href={item.href}
      onClick={onSelect}
      aria-label={item.label}
      title={collapsed ? item.label : undefined}
      aria-current={active ? 'page' : undefined}
      className={`group flex h-10 items-center gap-2.5 rounded-[13px] px-2.5 text-[12px] font-semibold no-underline transition-all ${
        collapsed ? 'justify-center px-2' : ''
      } ${
        active
          ? 'bg-white text-[#241a32] shadow-[0_6px_18px_rgba(94,70,139,0.09)]'
          : 'text-[#777083] hover:bg-white/85 hover:text-[#211b2b]'
      }`}
    >
      <Icon
        className={`h-4 w-4 shrink-0 ${
          active ? 'text-[#6f49b7]' : 'text-[#9a91a8] group-hover:text-[#6f49b7]'
        }`}
      />
      {!collapsed && <span className="min-w-0 flex-1 truncate">{item.label}</span>}
      {!collapsed && typeof badgeCount === 'number' && badgeCount > 0 && (
        <span
          aria-hidden="true"
          className="ml-auto shrink-0 rounded-full bg-[#f9eafa] px-2 py-0.5 text-[10px] font-bold text-[#a95390] tabular-nums"
        >
          {badgeCount > 999 ? '999+' : badgeCount}
        </span>
      )}
    </Link>
  );
}

export function SidebarGroup({
  label,
  collapsed = false,
  children,
}: {
  label: string;
  collapsed?: boolean;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-1">
      {!collapsed && (
        <div className="px-2.5 pt-3 pb-1 text-[9.5px] font-bold tracking-[0.14em] text-[#aaa2b5] uppercase">
          {label}
        </div>
      )}
      <div className="space-y-1">{children}</div>
    </div>
  );
}

export function SidebarNavigation({
  collapsed = false,
  onSelect,
}: {
  collapsed?: boolean;
  onSelect?: () => void;
}) {
  const pathname = usePathname();
  const { hasCapability } = useAuth();
  const counts = useSidebarCounts();

  const visibleItems = ADMIN_NAV_ITEMS.filter((item) => hasCapability(item.requiredCapability));

  return (
    <nav aria-label="Organizer navigation" className="sidebar-scroll flex-1 overflow-y-auto pr-0.5">
      {NAV_GROUPS.map((group) => {
        const items = visibleItems.filter((item) => item.group === group.id);
        if (items.length === 0) return null;
        return (
          <SidebarGroup key={group.id} label={group.label} collapsed={collapsed}>
            {items.map((item) => {
              const active =
                pathname === item.href ||
                (item.href !== '/overview' && pathname.startsWith(`${item.href}/`));
              return (
                <SidebarNavigationItem
                  key={item.id}
                  item={item}
                  active={active}
                  collapsed={collapsed}
                  badgeCount={counts[item.id]}
                  onSelect={onSelect}
                />
              );
            })}
          </SidebarGroup>
        );
      })}
    </nav>
  );
}

function SidebarHelpCard({
  collapsed = false,
  onSelect,
}: {
  collapsed?: boolean;
  onSelect?: () => void;
}) {
  const { selectedEditionId } = useEdition();
  const { hasCapability } = useAuth();

  if (collapsed || !hasCapability('EVENT_READ')) {
    return null;
  }

  const targetHref = selectedEditionId ? `/editions/${selectedEditionId}` : '/editions';

  return (
    <div className="relative mt-4 overflow-hidden rounded-[17px] bg-gradient-to-br from-[#fbf1ff] to-[#f2e9ff] p-3.5">
      <Sparkles
        className="pointer-events-none absolute top-2.5 right-2.5 h-8 w-8 text-[#9467d2]/15"
        aria-hidden="true"
      />
      <div className="text-[9px] font-bold tracking-[0.12em] text-[#9a83b7] uppercase">
        Organizer guide
      </div>
      <strong className="mt-1.5 block max-w-[140px] text-[13px] font-bold leading-snug text-[#241d30]">
        Everything in one place.
      </strong>
      <p className="mt-1 mb-2.5 text-[10.5px] leading-relaxed text-[#93869f]">
        Manage edition rules, schedules, and contestant operations.
      </p>
      <Link
        href={targetHref}
        onClick={onSelect}
        className="inline-flex items-center gap-1 text-[10.5px] font-bold text-[#8059bb] no-underline hover:underline"
      >
        Explore workspace
        <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
      </Link>
    </div>
  );
}

function SidebarUserFooter({
  collapsed = false,
  onSelect,
}: {
  collapsed?: boolean;
  onSelect?: () => void;
}) {
  const { user, roleLabel } = useAuth();
  const displayName = user?.displayName || user?.email || 'Organizer Admin';
  const initials = getInitials(displayName, 'MK');

  return (
    <Link
      href="/settings"
      onClick={onSelect}
      className={`mt-3 flex items-center gap-2.5 border-t border-[var(--lav-line)] pt-3 no-underline transition-opacity hover:opacity-85 ${
        collapsed ? 'justify-center px-1' : 'px-1.5'
      }`}
    >
      <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-gradient-to-br from-[#e7d7fc] to-[#f7dff2] text-[10px] font-extrabold text-[#64478e]">
        {initials}
      </div>
      {!collapsed && (
        <>
          <div className="min-w-0 flex-1">
            <p className="m-0 truncate text-[11px] font-bold text-[#211b2b]">{displayName}</p>
            <p className="m-0 mt-0.5 truncate text-[9.5px] text-[#8c849a]">{roleLabel}</p>
          </div>
          <MoreHorizontal className="h-3.5 w-3.5 shrink-0 text-[#aaa3b2]" aria-hidden="true" />
        </>
      )}
    </Link>
  );
}

export function Sidebar({ collapsed = false }: { collapsed?: boolean }) {
  return (
    <aside
      className={`mk-glass-sidebar hidden h-full shrink-0 flex-col rounded-[26px] py-4 text-[#211b2b] lg:flex ${
        collapsed ? 'w-[78px] px-2.5' : 'w-[228px] px-3'
      } transition-[width] duration-200`}
    >
      <SidebarBrand collapsed={collapsed} />
      <SidebarNavigation collapsed={collapsed} />
      <SidebarHelpCard collapsed={collapsed} />
      <SidebarUserFooter collapsed={collapsed} />
    </aside>
  );
}

export function MobileNavigationDrawer({ open, onClose }: { open: boolean; onClose: () => void }) {
  useEffect(() => {
    if (!open) return;
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        onClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, onClose]);

  return (
    <AnimatePresence>
      {open && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Organizer navigation"
          className="fixed inset-0 z-50 lg:hidden"
        >
          <motion.button
            type="button"
            aria-label="Close navigation drawer"
            onClick={onClose}
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            className="fixed inset-0 border-0 bg-[#20172c]/30 backdrop-blur-[2px]"
          />
          <motion.aside
            initial={{ x: -280 }}
            animate={{ x: 0 }}
            exit={{ x: -280 }}
            transition={{ duration: 0.22, ease: [0.22, 1, 0.36, 1] }}
            className="relative z-10 flex h-full w-[min(280px,84vw)] flex-col rounded-r-[24px] border-r border-white/90 bg-[#f8f4fc] px-3.5 py-4 text-[#211b2b] shadow-[20px_0_50px_rgba(42,29,60,0.18)]"
          >
            <button
              type="button"
              onClick={onClose}
              aria-label="Close menu"
              className="absolute top-4 right-3 flex h-8 w-8 items-center justify-center rounded-[10px] border border-[var(--lav-line)] bg-white text-[#6f49b7] hover:bg-[#f1eaff]"
            >
              <X className="h-4 w-4" />
            </button>
            <SidebarBrand />
            <SidebarNavigation onSelect={onClose} />
            <SidebarHelpCard onSelect={onClose} />
            <SidebarUserFooter onSelect={onClose} />
          </motion.aside>
        </div>
      )}
    </AnimatePresence>
  );
}
