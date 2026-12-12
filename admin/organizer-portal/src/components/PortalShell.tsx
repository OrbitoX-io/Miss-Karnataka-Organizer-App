'use client';

import type { ReactNode } from 'react';
import { OrganizerAppShell } from './shell/OrganizerAppShell';
import { PageHeader } from './shell/PageLayout';

export function PortalShell({
  title,
  section,
  description,
  actions,
  children,
}: {
  title: string;
  section?: string;
  description?: string;
  actions?: ReactNode;
  children: ReactNode;
}) {
  return (
    <OrganizerAppShell section={section || title}>
      <PageHeader title={title} description={description} actions={actions} />
      {children}
    </OrganizerAppShell>
  );
}
