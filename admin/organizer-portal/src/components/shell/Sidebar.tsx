'use client';

import React, { useEffect } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { AnimatePresence, motion } from 'framer-motion';
import {
  LayoutDashboard,
  Crown,
  Users,
  FileSpreadsheet,
  Images,
  ShieldCheck,
  Award,
  CreditCard,
  Handshake,
  CalendarDays,
  Radio,
  Bell,
  BarChart3,
  UserCog,
  FileLock2,
  ScrollText,
  Settings,
  X
} from 'lucide-react';
import {
  ADMIN_NAV_ITEMS,
  NAV_GROUPS,
  type AdminNavItem,
  type NavIconKey
} from '../../permissions/nav';
import { useAuth } from '../../providers/auth-provider';
import { getInitials } from '../../lib/format';
import { MissKarnatakaLogo } from '../branding/BrandMarks';

const ICON_MAP: Record<NavIconKey, React.ComponentType<{ className?: string }>> = {
  overview: LayoutDashboard,
  editions: Crown,
  contestants: Users,
  applications: FileSpreadsheet,
  portfolio: Images,
  identity: ShieldCheck,
  selection: Award,
  payments: CreditCard,
  sponsors: Handshake,
  events: CalendarDays,
  live: Radio,
  notifications: Bell,
  reports: BarChart3,
  staff: UserCog,
  privacy: FileLock2,
  audit: ScrollText,
  settings: Settings
};

export function SidebarBrand({ collapsed = false }: { collapsed?: boolean }) {
  return (
    <div className="border-b border-[#54445B]/75 px-3 pb-5 pt-1">
      {collapsed ? (
        <div className="flex justify-center py-2">
          <img
            src="/brand/miss-karnataka-crown.svg"
            alt="Miss Karnataka"
            className="h-8 w-10 object-contain"
          />
        </div>
      ) : (
        <MissKarnatakaLogo variant="sidebar" />
      )}
    </div>
  );
}

export function SidebarNavigationItem({
  item,
  active,
  collapsed = false,
  onSelect
}: {
  item: AdminNavItem;
  active: boolean;
  collapsed?: boolean;
  onSelect?: () => void;
}) {
  const Icon = ICON_MAP[item.icon];
  return (
    <Link
      href={item.href}
      onClick={onSelect}
      title={collapsed ? item.label : undefined}
      aria-current={active ? 'page' : undefined}
      className={`group flex items-center gap-3 rounded-[10px] px-3 py-2.5 text-[13px] font-medium no-underline transition-all ${
        collapsed ? 'justify-center px-2' : ''
      } ${
        active
          ? 'bg-gradient-to-r from-[#7955A5] to-[#634784] text-white shadow-[0_5px_16px_rgba(27,15,36,0.42)]'
          : 'text-[#C8BDCE] hover:bg-white/8 hover:text-white'
      }`}
    >
      <Icon
        className={`h-[17px] w-[17px] shrink-0 ${
          active ? 'text-[#F2DFB8]' : 'text-[#A99BB1] group-hover:text-[#F2DFB8]'
        }`}
      />
      {!collapsed && <span className="truncate">{item.label}</span>}
    </Link>
  );
}

export function SidebarGroup({
  label,
  collapsed = false,
  children
}: {
  label: string;
  collapsed?: boolean;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-1">
      {!collapsed && (
        <div className="px-3 pb-1 pt-4 text-[10px] font-semibold tracking-[0.14em] text-[#9D8DA5]">
          {label}
        </div>
      )}
      <div className="space-y-0.5">{children}</div>
    </div>
  );
}

export function SidebarNavigation({
  collapsed = false,
  onSelect
}: {
  collapsed?: boolean;
  onSelect?: () => void;
}) {
  const pathname = usePathname();
  const { hasCapability } = useAuth();

  const visibleItems = ADMIN_NAV_ITEMS.filter((item) =>
    hasCapability(item.requiredCapability)
  );

  return (
    <nav aria-label="Organizer navigation" className="sidebar-scroll flex-1 overflow-y-auto pr-1">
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

function SidebarUserFooter({ collapsed = false }: { collapsed?: boolean }) {
  const { user, roleLabel } = useAuth();
  const displayName = user?.displayName || user?.email || 'Organizer Admin';
  const initials = getInitials(displayName, 'MK');

  return (
    <div
      className={`mt-3 flex items-center gap-2.5 border-t border-[#54445B]/75 pt-3.5 ${
        collapsed ? 'justify-center px-1' : 'px-2'
      }`}
    >
      <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-[#E9D8BC] text-xs font-bold text-[#392740]">
        {initials}
      </div>
      {!collapsed && (
        <div className="min-w-0">
          <p className="m-0 truncate text-xs font-semibold text-[#F6EFF8]">{displayName}</p>
          <p className="m-0 truncate text-[10px] text-[#B9AABD]">{roleLabel}</p>
        </div>
      )}
    </div>
  );
}

export function Sidebar({ collapsed = false }: { collapsed?: boolean }) {
  return (
    <aside
      className={`sticky top-0 hidden h-screen shrink-0 flex-col bg-gradient-to-b from-[#30203A] via-[#28192F] to-[#21142A] px-3.5 py-5 text-[#F6EFF8] lg:flex ${
        collapsed ? 'w-[78px] px-2.5' : 'w-[256px]'
      } transition-[width] duration-200`}
    >
      <SidebarBrand collapsed={collapsed} />
      <SidebarNavigation collapsed={collapsed} />
      <SidebarUserFooter collapsed={collapsed} />
    </aside>
  );
}

export function MobileNavigationDrawer({
  open,
  onClose
}: {
  open: boolean;
  onClose: () => void;
}) {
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
            className="fixed inset-0 border-0 bg-[#1C1025]/60 backdrop-blur-[1px]"
          />
          <motion.aside
            initial={{ x: -270 }}
            animate={{ x: 0 }}
            exit={{ x: -270 }}
            transition={{ duration: 0.22, ease: [0.22, 1, 0.36, 1] }}
            className="relative z-10 flex h-full w-[264px] flex-col bg-gradient-to-b from-[#30203A] via-[#28192F] to-[#21142A] px-3.5 py-5 text-[#F6EFF8] shadow-2xl"
          >
            <button
              type="button"
              onClick={onClose}
              aria-label="Close menu"
              className="absolute top-4 right-3 rounded-lg p-1.5 text-[#D4C8DB] hover:bg-white/10 hover:text-white"
            >
              <X className="h-4 w-4" />
            </button>
            <SidebarBrand />
            <SidebarNavigation onSelect={onClose} />
            <SidebarUserFooter />
          </motion.aside>
        </div>
      )}
    </AnimatePresence>
  );
}
