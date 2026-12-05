'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode
} from 'react';
import {
  onIdTokenChanged,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type User as FirebaseUser
} from 'firebase/auth';
import { useQueryClient } from '@tanstack/react-query';
import type { Capability } from '@mk/shared-types';
import { SELECTED_EDITION_STORAGE_KEY } from '../lib/format';
import { getFirebaseAuth, isFirebaseClientConfigured } from '../lib/firebase';
import {
  registerSessionIdProvider,
  registerTokenProvider,
  registerUnauthenticatedHandler
} from '../services/api/api-client';
import {
  getErrorMessage,
  isPermissionError
} from '../services/api/error-handler';
import { authService } from '../services/auth.service';
import type { AdminSessionData, AdminStepUpData, MeProfile } from '../services/api/types';

export const REUSABLE_STEPUP_SCOPES = new Set(['STAFF_MANAGE', 'EVENT_CONFIGURE']);
const STEPUP_EXPIRY_BUFFER_MS = 10_000;

interface CachedStepUpEntry {
  stepUpToken: string;
  jti: string;
  scope: string;
  expiresAt: string;
  expiresAtMs: number;
  authTimeSeconds: number | null;
}

export interface ActiveStepUpSummary {
  scope: string;
  expiresAt: string;
  expiresAtMs: number;
}

export type AuthStatus =
  | 'loading'
  | 'unauthenticated'
  | 'authenticated'
  | 'mfa_required'
  | 'disabled';

interface AuthContextValue {
  status: AuthStatus;
  user: MeProfile | null;
  session: AdminSessionData | null;
  roleLabel: string;
  grantedCapabilities: ReadonlySet<Capability> | null;
  firebaseConfigured: boolean;
  hasToken: boolean;
  authError: string | null;
  signInWithFirebase: (email: string, password: string) => Promise<void>;
  signInWithBearerToken: (token: string) => Promise<void>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
  markMfaVerified: () => Promise<void>;
  syncEditionSession: (eventId: string | null) => void;
  hasCapability: (cap: Capability) => boolean;
  getCachedStepUpToken: (scope: string) => string | null;
  cacheStepUpToken: (data: AdminStepUpData) => void;
  clearCachedStepUpScope: (scope: string) => void;
  revokeAllStepUps: () => Promise<void>;
  activeStepUpScopes: ActiveStepUpSummary[];
}

function buildCapabilitySet(
  sessionData: AdminSessionData,
  eventId: string | null
): { caps: ReadonlySet<Capability>; label: string } {
  if (!sessionData.admin.active || sessionData.restrictions.includes('ADMIN_DISABLED')) {
    return { caps: new Set<Capability>(), label: 'Disabled Administrator' };
  }
  if (sessionData.restrictions.includes('MFA_ENROLLMENT_REQUIRED')) {
    return { caps: new Set<Capability>(), label: 'MFA Setup Required' };
  }

  const merged = new Set<Capability>(sessionData.platformCapabilities);
  if (eventId && sessionData.eventCapabilities[eventId]) {
    for (const c of sessionData.eventCapabilities[eventId]) {
      merged.add(c);
    }
  } else if (!eventId) {
    for (const caps of Object.values(sessionData.eventCapabilities)) {
      for (const c of caps) {
        merged.add(c);
      }
    }
  }

  const relevantRoles = sessionData.assignedRoles.filter(
    (r) => r.scopeType === 'PLATFORM' || !eventId || r.eventId === eventId
  );
  const roleNames = Array.from(new Set(relevantRoles.map((r) => r.roleName)));
  const label = roleNames.length > 0 ? roleNames.join(' · ') : 'Organizer Staff';

  return { caps: merged, label };
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient();
  const firebaseConfigured = isFirebaseClientConfigured();
  const [status, setStatus] = useState<AuthStatus>('loading');
  const [user, setUser] = useState<MeProfile | null>(null);
  const [session, setSession] = useState<AdminSessionData | null>(null);
  const activeEventIdRef = useRef<string | null>(null);
  const [roleLabel, setRoleLabel] = useState<string>('Organizer Staff');
  const [grantedCapabilities, setGrantedCapabilities] = useState<ReadonlySet<Capability> | null>(null);
  const [authError, setAuthError] = useState<string | null>(null);
  const [activeStepUpScopes, setActiveStepUpScopes] = useState<ActiveStepUpSummary[]>([]);

  // Sensitive bearer, server application session, and step-up tokens stay strictly in memory.
  const memoryTokenRef = useRef<string | null>(null);
  const firebaseUserRef = useRef<FirebaseUser | null>(null);
  const lastFirebaseUidRef = useRef<string | null>(null);
  const appSessionIdRef = useRef<string | null>(null);
  const stepUpCacheRef = useRef<Map<string, CachedStepUpEntry>>(new Map());
  const inFlightHydrationRef = useRef<Promise<{ status: AuthStatus; error?: unknown }> | null>(
    null
  );
  const currentUserIdRef = useRef<string | null>(null);

  const syncStepUpSnapshot = useCallback(() => {
    const now = Date.now();
    const summaries: ActiveStepUpSummary[] = [];
    for (const [key, entry] of stepUpCacheRef.current.entries()) {
      if (entry.expiresAtMs - now <= STEPUP_EXPIRY_BUFFER_MS) {
        stepUpCacheRef.current.delete(key);
        continue;
      }
      summaries.push({
        scope: entry.scope,
        expiresAt: entry.expiresAt,
        expiresAtMs: entry.expiresAtMs
      });
    }
    setActiveStepUpScopes(summaries);
  }, []);

  const clearCachedStepUpsLocal = useCallback(() => {
    stepUpCacheRef.current.clear();
    setActiveStepUpScopes([]);
  }, []);

  const getToken = useCallback(async (): Promise<string | null> => {
    if (firebaseUserRef.current) {
      return firebaseUserRef.current.getIdToken();
    }
    return memoryTokenRef.current;
  }, []);

  useEffect(() => {
    registerTokenProvider(getToken);
    registerSessionIdProvider(() => appSessionIdRef.current);
    registerUnauthenticatedHandler(() => {
      memoryTokenRef.current = null;
      currentUserIdRef.current = null;
      lastFirebaseUidRef.current = null;
      appSessionIdRef.current = null;
      clearCachedStepUpsLocal();
      setUser(null);
      setSession(null);
      setGrantedCapabilities(null);
      setStatus('unauthenticated');
    });
    return () => {
      registerSessionIdProvider(() => null);
      registerUnauthenticatedHandler(null);
    };
  }, [clearCachedStepUpsLocal, getToken]);

  const hydrateSession = useCallback(
    async (throwOnError = false, establishSession = false) => {
      if (inFlightHydrationRef.current) {
        const pending = await inFlightHydrationRef.current;
        if (throwOnError && pending.error) {
          throw pending.error;
        }
        return;
      }

      const task = (async (): Promise<{ status: AuthStatus; error?: unknown }> => {
        const token = await getToken();
        if (!token) {
          currentUserIdRef.current = null;
          appSessionIdRef.current = null;
          clearCachedStepUpsLocal();
          setUser(null);
          setStatus('unauthenticated');
          return { status: 'unauthenticated' };
        }

        setAuthError(null);
        try {
          const [sessionData, meProfile] = await Promise.all([
            authService.getSession(establishSession),
            authService.getMe().catch(() => null)
          ]);

          if (
            currentUserIdRef.current &&
            currentUserIdRef.current !== sessionData.user.id
          ) {
            clearCachedStepUpsLocal();
          }
          currentUserIdRef.current = sessionData.user.id;
          if (sessionData.admin.appSessionToken) {
            appSessionIdRef.current = sessionData.admin.appSessionToken;
          }
          setSession(sessionData);

          const resolvedUser: MeProfile = meProfile ?? {
            id: sessionData.user.id,
            externalAuthProvider: 'FIREBASE',
            displayName: sessionData.user.displayName,
            phoneNumber: sessionData.user.phoneNumber,
            phoneVerified: false,
            email: sessionData.user.email,
            emailVerified: true,
            accountState:
              sessionData.user.accountState === 'ACTIVE'
                ? 'ACTIVE'
                : sessionData.user.accountState === 'DELETION_PENDING'
                  ? 'DELETION_PENDING'
                  : 'DISABLED',
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
            consents: []
          };
          setUser(resolvedUser);

          if (
            sessionData.user.accountState !== 'ACTIVE' ||
            !sessionData.admin.active ||
            sessionData.restrictions.includes('ADMIN_DISABLED')
          ) {
            setGrantedCapabilities(new Set());
            setRoleLabel('Disabled Administrator');
            setStatus('disabled');
            return { status: 'disabled' };
          }

          if (sessionData.restrictions.includes('MFA_ENROLLMENT_REQUIRED')) {
            setGrantedCapabilities(new Set());
            setRoleLabel('MFA Setup Required');
            setStatus('mfa_required');
            return { status: 'mfa_required' };
          }

          const { caps, label } = buildCapabilitySet(sessionData, activeEventIdRef.current);
          setGrantedCapabilities(caps);
          setRoleLabel(label);
          setStatus('authenticated');
          return { status: 'authenticated' };
        } catch (err) {
          setSession(null);
          setGrantedCapabilities(new Set());
          clearCachedStepUpsLocal();
          if (isPermissionError(err)) {
            setUser(null);
            setStatus('disabled');
            return { status: 'disabled' };
          }
          const message = getErrorMessage(err, 'Unable to verify organizer session with the API.');
          setAuthError(message);
          memoryTokenRef.current = null;
          setUser(null);
          setStatus('unauthenticated');
          return { status: 'unauthenticated', error: err };
        } finally {
          inFlightHydrationRef.current = null;
        }
      })();

      inFlightHydrationRef.current = task;
      const result = await task;
      if (throwOnError && result.error) {
        throw result.error;
      }
    },
    [clearCachedStepUpsLocal, getToken]
  );

  useEffect(() => {
    if (!firebaseConfigured) {
      if (!memoryTokenRef.current) {
        setStatus('unauthenticated');
      }
      return;
    }

    const auth = getFirebaseAuth();
    if (!auth) {
      setStatus('unauthenticated');
      return;
    }

    const unsubscribe = onIdTokenChanged(auth, async (fbUser) => {
      firebaseUserRef.current = fbUser;
      if (!fbUser) {
        lastFirebaseUidRef.current = null;
        if (!memoryTokenRef.current) {
          appSessionIdRef.current = null;
          setUser(null);
          setStatus('unauthenticated');
        }
        return;
      }
      const uidChanged =
        lastFirebaseUidRef.current !== null && lastFirebaseUidRef.current !== fbUser.uid;
      lastFirebaseUidRef.current = fbUser.uid;
      if (uidChanged) {
        appSessionIdRef.current = null;
        clearCachedStepUpsLocal();
      }
      await hydrateSession(false, uidChanged);
    });

    return () => unsubscribe();
  }, [clearCachedStepUpsLocal, firebaseConfigured, hydrateSession]);

  const signInWithFirebase = useCallback(
    async (email: string, password: string) => {
      const auth = getFirebaseAuth();
      if (!auth) {
        throw new Error('Firebase client authentication is not configured in this environment.');
      }
      setAuthError(null);
      setStatus('loading');
      appSessionIdRef.current = null;
      clearCachedStepUpsLocal();
      const cred = await signInWithEmailAndPassword(auth, email.trim(), password);
      firebaseUserRef.current = cred.user;
      lastFirebaseUidRef.current = cred.user.uid;
      await cred.user.getIdToken(true);
      await hydrateSession(true, true);
    },
    [clearCachedStepUpsLocal, hydrateSession]
  );

  const signInWithBearerToken = useCallback(
    async (token: string) => {
      const trimmed = token.trim().replace(/^Bearer\s+/i, '');
      if (!trimmed) {
        throw new Error('A valid identity token is required.');
      }
      setAuthError(null);
      setStatus('loading');
      appSessionIdRef.current = null;
      clearCachedStepUpsLocal();
      firebaseUserRef.current = null;
      lastFirebaseUidRef.current = null;
      memoryTokenRef.current = trimmed;
      await hydrateSession(true, true);
    },
    [clearCachedStepUpsLocal, hydrateSession]
  );

  const revokeAllStepUps = useCallback(async () => {
    const entries = Array.from(stepUpCacheRef.current.values());
    clearCachedStepUpsLocal();
    if (entries.length === 0) return;
    await Promise.allSettled(
      entries.map((entry) => authService.revokeStepUp({ jti: entry.jti }))
    );
  }, [clearCachedStepUpsLocal]);

  const getCachedStepUpToken = useCallback(
    (scope: string): string | null => {
      if (!REUSABLE_STEPUP_SCOPES.has(scope)) return null;
      const uid = currentUserIdRef.current ?? session?.user.id;
      if (!uid) return null;
      const key = `${uid}:${scope}`;
      const entry = stepUpCacheRef.current.get(key);
      if (!entry) return null;
      if (entry.expiresAtMs - Date.now() <= STEPUP_EXPIRY_BUFFER_MS) {
        stepUpCacheRef.current.delete(key);
        syncStepUpSnapshot();
        return null;
      }
      return entry.stepUpToken;
    },
    [session?.user.id, syncStepUpSnapshot]
  );

  const cacheStepUpToken = useCallback(
    (data: AdminStepUpData) => {
      if (data.singleUse || !REUSABLE_STEPUP_SCOPES.has(data.scope)) {
        return;
      }
      const uid = currentUserIdRef.current ?? session?.user.id;
      if (!uid) return;
      const parsedExpiresAt =
        data.expiresAt && !Number.isNaN(new Date(data.expiresAt).getTime())
          ? new Date(data.expiresAt).getTime()
          : Date.now() + data.expiresInSeconds * 1000;
      const expiresAtIso =
        data.expiresAt ?? new Date(parsedExpiresAt).toISOString();
      stepUpCacheRef.current.set(`${uid}:${data.scope}`, {
        stepUpToken: data.stepUpToken,
        jti: data.jti,
        scope: data.scope,
        expiresAt: expiresAtIso,
        expiresAtMs: parsedExpiresAt,
        authTimeSeconds: null
      });
      syncStepUpSnapshot();
    },
    [session?.user.id, syncStepUpSnapshot]
  );

  const clearCachedStepUpScope = useCallback(
    (scope: string) => {
      const uid = currentUserIdRef.current ?? session?.user.id;
      if (!uid) return;
      if (stepUpCacheRef.current.delete(`${uid}:${scope}`)) {
        syncStepUpSnapshot();
      }
    },
    [session?.user.id, syncStepUpSnapshot]
  );

  const signOut = useCallback(async () => {
    await Promise.allSettled([
      revokeAllStepUps(),
      authService.logoutSession()
    ]);
    memoryTokenRef.current = null;
    firebaseUserRef.current = null;
    lastFirebaseUidRef.current = null;
    currentUserIdRef.current = null;
    appSessionIdRef.current = null;
    setAuthError(null);
    setUser(null);
    setSession(null);
    activeEventIdRef.current = null;
    setGrantedCapabilities(null);
    setRoleLabel('Organizer Staff');
    queryClient.clear();
    if (typeof window !== 'undefined') {
      try {
        window.sessionStorage.removeItem(SELECTED_EDITION_STORAGE_KEY);
      } catch {
        // Ignore storage errors
      }
    }
    const auth = getFirebaseAuth();
    if (auth) {
      await firebaseSignOut(auth).catch(() => undefined);
    }
    setStatus('unauthenticated');
  }, [queryClient, revokeAllStepUps]);

  const refreshProfile = useCallback(async () => {
    await hydrateSession();
  }, [hydrateSession]);

  const markMfaVerified = useCallback(async () => {
    await hydrateSession();
  }, [hydrateSession]);

  const syncEditionSession = useCallback(
    (eventId: string | null) => {
      activeEventIdRef.current = eventId;
      if (!session) return;
      const { caps, label } = buildCapabilitySet(session, eventId);
      setGrantedCapabilities(caps);
      setRoleLabel(label);
    },
    [session]
  );

  const hasCapability = useCallback(
    (cap: Capability) => {
      if (!grantedCapabilities) return false;
      return grantedCapabilities.has(cap);
    },
    [grantedCapabilities]
  );

  const value = useMemo<AuthContextValue>(
    () => ({
      status,
      user,
      session,
      roleLabel,
      grantedCapabilities,
      firebaseConfigured,
      hasToken: Boolean(memoryTokenRef.current || firebaseUserRef.current),
      authError,
      signInWithFirebase,
      signInWithBearerToken,
      signOut,
      refreshProfile,
      markMfaVerified,
      syncEditionSession,
      hasCapability,
      getCachedStepUpToken,
      cacheStepUpToken,
      clearCachedStepUpScope,
      revokeAllStepUps,
      activeStepUpScopes
    }),
    [
      status,
      user,
      session,
      roleLabel,
      grantedCapabilities,
      firebaseConfigured,
      authError,
      signInWithFirebase,
      signInWithBearerToken,
      signOut,
      refreshProfile,
      markMfaVerified,
      syncEditionSession,
      hasCapability,
      getCachedStepUpToken,
      cacheStepUpToken,
      clearCachedStepUpScope,
      revokeAllStepUps,
      activeStepUpScopes
    ]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useOptionalAuth(): AuthContextValue | null {
  return useContext(AuthContext);
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth must be used within AuthProvider');
  }
  return ctx;
}
