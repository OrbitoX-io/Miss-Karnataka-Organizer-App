'use client';

import React, { useEffect, useState, type ReactNode } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import { AlertTriangle } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { systemHealthService } from '../../services/system-health.service';
import { CrownMark } from '../branding/BrandMarks';
import { PermissionDeniedState } from '../feedback/States';
import { SecondaryButton } from '../forms/FormFields';
import { MobileNavigationDrawer, Sidebar } from './Sidebar';
import { Topbar } from './Topbar';
import { PageContainer, PageFooter } from './PageLayout';
import { MfaEnrollmentGate } from './MfaEnrollmentGate';

const SIDEBAR_COLLAPSED_STORAGE_KEY = 'mk_sidebar_collapsed';

export function OrganizerAppShell({
  section,
  detail,
  children
}: {
  section: string;
  detail?: string;
  children: ReactNode;
}) {
  const { status, signOut } = useAuth();
  const router = useRouter();
  const pathname = usePathname();
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  useEffect(() => {
    try {
      if (window.sessionStorage.getItem(SIDEBAR_COLLAPSED_STORAGE_KEY) === 'true') {
        setSidebarCollapsed(true);
      }
    } catch {
      // Ignore storage errors
    }
  }, []);

  const handleToggleSidebar = () => {
    setSidebarCollapsed((prev) => {
      const next = !prev;
      try {
        window.sessionStorage.setItem(SIDEBAR_COLLAPSED_STORAGE_KEY, String(next));
      } catch {
        // Ignore storage errors
      }
      return next;
    });
  };

  const { data: systemHealth } = useQuery({
    queryKey: ['system', 'health-ready'],
    queryFn: () => systemHealthService.getReadiness(),
    enabled: status === 'authenticated',
    refetchInterval: 30_000,
    retry: false
  });

  useEffect(() => {
    if (status === 'unauthenticated') {
      const next = pathname && pathname !== '/login' ? `?next=${encodeURIComponent(pathname)}` : '';
      router.replace(`/login${next}`);
    }
  }, [status, pathname, router]);

  if (status === 'loading' || status === 'unauthenticated') {
    return (
      <div className="flex min-h-screen flex-col items-center justify-center gap-3 bg-[var(--paper)] p-6">
        <CrownMark className="h-12 w-16 animate-pulse" />
        <p className="text-xs font-medium tracking-wide text-[var(--muted)]">
          {status === 'loading' ? 'Verifying organizer session…' : 'Redirecting to sign-in…'}
        </p>
      </div>
    );
  }

  if (status === 'mfa_required') {
    return <MfaEnrollmentGate />;
  }

  if (status === 'disabled') {
    return (
      <div className="flex min-h-screen items-center justify-center bg-[var(--paper)] p-6">
        <div className="w-full max-w-md space-y-4">
          <PermissionDeniedState
            title="Account unavailable"
            description="Your Firebase account is signed in, but this administrator profile is either disabled, pending deletion, or lacks an active staff role assignment. Ask a Super Admin to provision or activate your account in Team & Roles."
          />
          <div className="flex justify-center">
            <SecondaryButton onClick={() => void signOut()}>Return to login</SecondaryButton>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="flex min-h-screen bg-[var(--paper)]">
      <Sidebar collapsed={sidebarCollapsed} />
      <MobileNavigationDrawer
        open={mobileMenuOpen}
        onClose={() => setMobileMenuOpen(false)}
      />
      <div className="flex min-w-0 flex-1 flex-col">
        <Topbar
          section={section}
          detail={detail}
          sidebarCollapsed={sidebarCollapsed}
          onToggleCollapse={handleToggleSidebar}
          onOpenMobileMenu={() => setMobileMenuOpen(true)}
        />
        {systemHealth?.checks.worker === 'unavailable' && (
          <div
            role="status"
            className="border-b border-[#D5AD6A]/45 bg-[#FFF8EB] px-4 py-2 text-xs text-[#6B4E1B] sm:px-6"
          >
            <div className="mx-auto flex max-w-7xl items-center gap-2">
              <AlertTriangle className="h-4 w-4 shrink-0 text-[#B37B16]" aria-hidden="true" />
              <span>
                Background job worker is currently offline. Logo virus/image scans, notification
                deliveries, and CSV exports will remain queued until the worker service starts.
              </span>
            </div>
          </div>
        )}
        <main className="flex-1">
          <PageContainer>{children}</PageContainer>
        </main>
        <PageFooter />
      </div>
    </div>
  );
}
