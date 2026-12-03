'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode
} from 'react';
import { useQuery } from '@tanstack/react-query';
import type { Capability } from '@mk/shared-types';
import { editionsService } from '../services/editions.service';
import { staffService } from '../services/staff.service';
import type { PageantEdition } from '../services/api/types';
import { getCapabilitiesForRoleCode } from '../permissions/capabilities';
import { useAuth } from './auth-provider';

interface EditionContextValue {
  editions: PageantEdition[];
  selectedEditionId: string | null;
  selectedEdition: PageantEdition | null;
  isLoading: boolean;
  error: Error | null;
  selectEdition: (eventId: string) => void;
  refetchEditions: () => void;
}

const EditionContext = createContext<EditionContextValue | null>(null);

export function EditionProvider({ children }: { children: ReactNode }) {
  const { status, user, setDiscoveredCapabilities } = useAuth();
  const [selectedEditionId, setSelectedEditionId] = useState<string | null>(null);

  const isReady = status === 'authenticated';

  const { data: editions = [], isLoading, error, refetch } = useQuery({
    queryKey: ['admin', 'editions'],
    queryFn: () => editionsService.listEvents(),
    enabled: isReady,
    retry: false
  });

  useEffect(() => {
    if (editions.length === 0) return;
    if (!selectedEditionId || !editions.some((e) => e.id === selectedEditionId)) {
      const active =
        editions.find(
          (e) =>
            e.state === 'REGISTRATION_OPEN' ||
            e.state === 'IN_PROGRESS' ||
            e.state === 'SCHEDULED'
        ) ?? editions[0];
      setSelectedEditionId(active.id);
    }
  }, [editions, selectedEditionId]);

  // Attempt to resolve the caller's role label & capabilities for the selected edition
  useEffect(() => {
    if (!isReady || !selectedEditionId || !user) return;
    let cancelled = false;

    staffService
      .listStaff(selectedEditionId)
      .then((assignments) => {
        if (cancelled) return;
        const mine = assignments.filter(
          (item) => item.userId === user.id && item.active
        );
        if (mine.length === 0) return;

        const merged = new Set<Capability>();
        const roleNames: string[] = [];
        for (const item of mine) {
          roleNames.push(item.role.name);
          for (const cap of getCapabilitiesForRoleCode(item.role.code)) {
            merged.add(cap);
          }
        }
        if (merged.size > 0) {
          setDiscoveredCapabilities(Array.from(merged), roleNames.join(' · '));
        } else {
          setDiscoveredCapabilities(null, roleNames.join(' · '));
        }
      })
      .catch(() => {
        // User may not hold STAFF_READ; keep backend-authoritative capability fallback
      });

    return () => {
      cancelled = true;
    };
  }, [isReady, selectedEditionId, user, setDiscoveredCapabilities]);

  const selectEdition = useCallback((eventId: string) => {
    setSelectedEditionId(eventId);
  }, []);

  const selectedEdition = useMemo(
    () => editions.find((e) => e.id === selectedEditionId) ?? null,
    [editions, selectedEditionId]
  );

  const value = useMemo<EditionContextValue>(
    () => ({
      editions,
      selectedEditionId,
      selectedEdition,
      isLoading,
      error: error instanceof Error ? error : null,
      selectEdition,
      refetchEditions: () => {
        void refetch();
      }
    }),
    [editions, selectedEditionId, selectedEdition, isLoading, error, selectEdition, refetch]
  );

  return <EditionContext.Provider value={value}>{children}</EditionContext.Provider>;
}

export function useEdition(): EditionContextValue {
  const ctx = useContext(EditionContext);
  if (!ctx) {
    throw new Error('useEdition must be used within EditionProvider');
  }
  return ctx;
}
