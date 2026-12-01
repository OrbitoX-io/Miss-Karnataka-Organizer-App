import type { ReactNode } from 'react';

export const metadata = {
  title: 'Miss Karnataka — Organizer Portal',
  description: 'API-first organizer control center for Miss Karnataka.'
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
