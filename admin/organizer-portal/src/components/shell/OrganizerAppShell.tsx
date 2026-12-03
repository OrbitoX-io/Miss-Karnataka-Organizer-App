'use client';

import React, { useEffect, useState, type ReactNode } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import { useAuth } from '../../providers/auth-provider';
import { CrownMark } from '../branding/BrandMarks';
import { PermissionDeniedState } from '../feedback/States';
import { SecondaryButton } from '../forms/FormFields';
import { MobileNavigationDrawer, Sidebar } from './Sidebar';
import { Topbar } from './Topbar';
import { PageContainer, PageFooter } from './PageLayout';
import { MfaEnrollmentGate } from './MfaEnrollmentGate';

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
            description="Your organizer account is currently disabled or pending deletion. Contact a platform administrator for assistance."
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
          onToggleCollapse={() => setSidebarCollapsed((c) => !c)}
          onOpenMobileMenu={() => setMobileMenuOpen(true)}
        />
        <main className="flex-1">
          <PageContainer>{children}</PageContainer>
        </main>
        <PageFooter />
      </div>
    </div>
  );
}
