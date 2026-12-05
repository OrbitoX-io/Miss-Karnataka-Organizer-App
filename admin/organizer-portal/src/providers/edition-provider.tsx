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
import { SELECTED_EDITION_STORAGE_KEY } from '../lib/format';
import { editionsService } from '../services/editions.service';
import type { PageantEdition } from '../services/api/types';
import { useAuth } from './auth-provider';

const TEST_EDITION_SLUG_PREFIXES = [
  'miss-karnataka-p101-',
  'mk-wp101-',
  'mk-fs-',
  'miss-karnataka-test-',
  'miss-karnataka-media-test-',
  'miss-karnataka-worker-test-'
];

function isTestEditionSlug(slug: string): boolean {
  return TEST_EDITION_SLUG_PREFIXES.some((prefix) => slug.startsWith(prefix));
}

function readStoredEditionId(): string | null {
  if (typeof window === 'undefined') return null;
  try {
    return window.sessionStorage.getItem(SELECTED_EDITION_STORAGE_KEY);
  } catch {
    return null;
  }
}

function writeStoredEditionId(eventId: string | null): void {
  if (typeof window === 'undefined') return;
  try {
    if (eventId) {
      window.sessionStorage.setItem(SELECTED_EDITION_STORAGE_KEY, eventId);
    } else {
      window.sessionStorage.removeItem(SELECTED_EDITION_STORAGE_KEY);
    }
  } catch {
    // Ignore restricted sessionStorage errors
  }
}

export function pickDefaultEdition(editions: PageantEdition[]): PageantEdition | null {
  if (editions.length === 0) return null;
  const nonTest = editions.filter((e) => !isTestEditionSlug(e.publicSlug));
  const pool = nonTest.length > 0 ? nonTest : editions;
  return (
    pool.find(
      (e) =>
        e.state === 'REGISTRATION_OPEN' ||
        e.state === 'IN_PROGRESS' ||
        e.state === 'SCHEDULED'
    ) ?? pool[0]
  );
}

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
  const [selectedEditionId, setSelectedEditionId] = useState<string | null>(() =>
    readStoredEditionId()
  );

  const isReady = status === 'authenticated';
  const canReadEvents = hasCapability('EVENT_READ');

  const { data: editions = [], isLoading, error, refetch } = useQuery({
    queryKey: ['admin', 'editions'],
    queryFn: () => editionsService.listEvents(),
    enabled: isReady && canReadEvents,
    retry: false
  });

  useEffect(() => {
    if (status === 'unauthenticated' || status === 'disabled') {
      setSelectedEditionId(null);
      writeStoredEditionId(null);
    }
  }, [status]);

  useEffect(() => {
    if (!isReady) return;
    if (editions.length > 0) {
      const currentValid =
        selectedEditionId && editions.some((e) => e.id === selectedEditionId);
      if (currentValid) {
        writeStoredEditionId(selectedEditionId);
        return;
      }
      const storedId = readStoredEditionId();
      if (storedId && editions.some((e) => e.id === storedId)) {
        setSelectedEditionId(storedId);
        return;
      }
      const preferred = pickDefaultEdition(editions);
      if (preferred) {
        setSelectedEditionId(preferred.id);
        writeStoredEditionId(preferred.id);
      }
      return;
    }
    // Fallback for roles without EVENT_READ: pick first authorized eventId from session introspection
    if (session) {
      const assignedEventIds = Object.keys(session.eventCapabilities);
      if (assignedEventIds.length === 0) return;
      if (selectedEditionId && assignedEventIds.includes(selectedEditionId)) {
        writeStoredEditionId(selectedEditionId);
        return;
      }
      const storedId = readStoredEditionId();
      const nextId =
        storedId && assignedEventIds.includes(storedId)
          ? storedId
          : assignedEventIds[0];
      setSelectedEditionId(nextId);
      writeStoredEditionId(nextId);
    }
  }, [editions, isReady, selectedEditionId, session]);

  useEffect(() => {
    if (!isReady) return;
    syncEditionSession(selectedEditionId);
  }, [isReady, selectedEditionId, syncEditionSession]);

  const selectEdition = useCallback((eventId: string) => {
    setSelectedEditionId(eventId);
    writeStoredEditionId(eventId);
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
