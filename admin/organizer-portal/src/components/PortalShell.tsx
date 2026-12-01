'use client';

import Link from 'next/link';
import type { ReactNode } from 'react';
import { ADMIN_NAV_ITEMS } from '../permissions/nav';

export function PortalShell({
  title,
  children
}: {
  title: string;
  children: ReactNode;
}) {
  const envLabel = process.env.NEXT_PUBLIC_APP_ENV || 'development';

  return (
    <div style={{ display: 'flex', minHeight: '100vh', fontFamily: 'system-ui, sans-serif' }}>
      <aside
        style={{
          width: 240,
          background: '#0E0D11',
          color: '#FAF7F2',
          padding: '1.5rem 1rem'
        }}
      >
        <div style={{ fontWeight: 700, fontSize: '1.1rem', color: '#C9A24D', marginBottom: 8 }}>
          Miss Karnataka
        </div>
        <div style={{ fontSize: '0.75rem', opacity: 0.75, marginBottom: 24 }}>
          ENV: {envLabel.toUpperCase()}
        </div>
        <nav style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          {ADMIN_NAV_ITEMS.map((item) => (
            <Link
              key={item.href}
              href={item.href}
              style={{ color: '#FAF7F2', textDecoration: 'none', fontSize: '0.95rem' }}
            >
              {item.label}
            </Link>
          ))}
        </nav>
      </aside>
      <main style={{ flex: 1, padding: '2rem', background: '#FAF7F2', color: '#0E0D11' }}>
        <header style={{ marginBottom: '1.5rem', borderBottom: '1px solid #e5dfd5', paddingBottom: '0.75rem' }}>
          <h1 style={{ margin: 0, fontSize: '1.5rem' }}>{title}</h1>
        </header>
        {children}
      </main>
    </div>
  );
}
