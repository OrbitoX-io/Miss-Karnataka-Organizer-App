'use client';

import type { ReactNode } from 'react';
import type { Capability } from '@mk/shared-types';
import { useAuth } from '../providers/auth-provider';

export function PermissionGate({
  capability,
  fallback = null,
  children,
}: {
  capability: Capability;
  fallback?: ReactNode;
  children: ReactNode;
}) {
  const { hasCapability } = useAuth();
  if (!hasCapability(capability)) {
    return <>{fallback}</>;
  }
  return <>{children}</>;
}
