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
import { editionsService } from '../services/editions.service';
import type { PageantEdition } from '../services/api/types';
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
  const { status, session, hasCapability, syncEditionSession } = useAuth();
  const [selectedEditionId, setSelectedEditionId] = useState<string | null>(null);

  const isReady = status === 'authenticated';
  const canReadEvents = hasCapability('EVENT_READ');

  const { data: editions = [], isLoading, error, refetch } = useQuery({
    queryKey: ['admin', 'editions'],
    queryFn: () => editionsService.listEvents(),
    enabled: isReady && canReadEvents,
    retry: false
  });

  useEffect(() => {
    if (editions.length > 0) {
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
      return;
    }
    // Fallback for roles without EVENT_READ: pick first authorized eventId from session introspection
    if (!selectedEditionId && session) {
      const assignedEventIds = Object.keys(session.eventCapabilities);
      if (assignedEventIds.length > 0) {
        setSelectedEditionId(assignedEventIds[0]);
      }
    }
  }, [editions, selectedEditionId, session]);

  useEffect(() => {
    if (!isReady) return;
    syncEditionSession(selectedEditionId);
  }, [isReady, selectedEditionId, syncEditionSession]);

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
