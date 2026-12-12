import type { Metadata } from 'next';
import localFont from 'next/font/local';
import type { ReactNode } from 'react';
import { AppProviders } from '../providers/app-providers';
import { getServerRuntimeConfig } from '../lib/runtime-config';
import './globals.css';

export const dynamic = 'force-dynamic';

const cormorant = localFont({
  src: [
    {
      path: '../../node_modules/@fontsource/cormorant-garamond/files/cormorant-garamond-latin-500-normal.woff2',
      weight: '500',
      style: 'normal',
    },
    {
      path: '../../node_modules/@fontsource/cormorant-garamond/files/cormorant-garamond-latin-600-normal.woff2',
      weight: '600',
      style: 'normal',
    },
    {
      path: '../../node_modules/@fontsource/cormorant-garamond/files/cormorant-garamond-latin-700-normal.woff2',
      weight: '700',
      style: 'normal',
    },
  ],
  variable: '--font-display',
  display: 'swap',
});

const manrope = localFont({
  src: [
    {
      path: '../../node_modules/@fontsource/manrope/files/manrope-latin-400-normal.woff2',
      weight: '400',
      style: 'normal',
    },
    {
      path: '../../node_modules/@fontsource/manrope/files/manrope-latin-500-normal.woff2',
      weight: '500',
      style: 'normal',
    },
    {
      path: '../../node_modules/@fontsource/manrope/files/manrope-latin-600-normal.woff2',
      weight: '600',
      style: 'normal',
    },
    {
      path: '../../node_modules/@fontsource/manrope/files/manrope-latin-700-normal.woff2',
      weight: '700',
      style: 'normal',
    },
  ],
  variable: '--font-sans',
  display: 'swap',
});

export const metadata: Metadata = {
  title: 'Miss Karnataka — Organizer Control Center',
  description: 'Official Miss Karnataka Pageant Operations & Organizer Control Center.',
};

export default function RootLayout({ children }: { children: ReactNode }) {
  const runtimeConfig = getServerRuntimeConfig();
  return (
    <html lang="en" className={`${cormorant.variable} ${manrope.variable}`}>
      <head>
        <meta name="mk-runtime-config" content={JSON.stringify(runtimeConfig)} />
      </head>
      <body className="min-h-screen bg-[var(--paper)] text-[var(--ink)] antialiased">
        <AppProviders>{children}</AppProviders>
      </body>
    </html>
  );
}
