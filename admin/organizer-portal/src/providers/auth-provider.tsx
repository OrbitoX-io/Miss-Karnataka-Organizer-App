'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import {
  onIdTokenChanged,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type User as FirebaseUser,
} from 'firebase/auth';
import { useQueryClient } from '@tanstack/react-query';
import type { Capability } from '@mk/shared-types';
import { SELECTED_EDITION_STORAGE_KEY } from '../lib/format';
import {
  getFirebaseAppCheckToken,
  getFirebaseAuth,
  isFirebaseClientConfigured,
} from '../lib/firebase';
import {
  registerAppCheckTokenProvider,
  registerSessionIdProvider,
  registerTokenProvider,
  registerUnauthenticatedHandler,
} from '../services/api/api-client';
import { getErrorMessage, isPermissionError } from '../services/api/error-handler';
import { authService } from '../services/auth.service';
import type { AdminSessionData, MeProfile } from '../services/api/types';

export type AuthStatus = 'loading' | 'unauthenticated' | 'authenticated' | 'disabled';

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
  syncEditionSession: (eventId: string | null) => void;
  hasCapability: (cap: Capability) => boolean;
}

function buildCapabilitySet(
  sessionData: AdminSessionData,
  eventId: string | null,
): { caps: ReadonlySet<Capability>; label: string } {
  if (!sessionData.admin.active || sessionData.restrictions.includes('ADMIN_DISABLED')) {
    return { caps: new Set<Capability>(), label: 'Disabled Administrator' };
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

  const primaryRole =
    (eventId
      ? sessionData.assignedRoles.find((r) => r.scopeType === 'PLATFORM' || r.eventId === eventId)
      : sessionData.assignedRoles[0]) ?? sessionData.assignedRoles[0];

  return {
    caps: merged,
    label: primaryRole?.roleName || 'Organizer Staff',
  };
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
  const [grantedCapabilities, setGrantedCapabilities] = useState<ReadonlySet<Capability> | null>(
    null,
  );
  const [authError, setAuthError] = useState<string | null>(null);

  // Sensitive bearer and server application session tokens stay strictly in memory.
  const memoryTokenRef = useRef<string | null>(null);
  const firebaseUserRef = useRef<FirebaseUser | null>(null);
  const lastFirebaseUidRef = useRef<string | null>(null);
  const appSessionIdRef = useRef<string | null>(null);
  const inFlightHydrationRef = useRef<Promise<{ status: AuthStatus; error?: unknown }> | null>(
    null,
  );
  const currentUserIdRef = useRef<string | null>(null);

  const getToken = useCallback(async (): Promise<string | null> => {
    if (firebaseUserRef.current) {
      return firebaseUserRef.current.getIdToken();
    }
    return memoryTokenRef.current;
  }, []);

  useEffect(() => {
    registerTokenProvider(getToken);
    registerAppCheckTokenProvider(getFirebaseAppCheckToken);
    registerSessionIdProvider(() => appSessionIdRef.current);
    registerUnauthenticatedHandler(() => {
      memoryTokenRef.current = null;
      currentUserIdRef.current = null;
      lastFirebaseUidRef.current = null;
      appSessionIdRef.current = null;
      setUser(null);
      setSession(null);
      setGrantedCapabilities(null);
      setStatus('unauthenticated');
    });
    return () => {
      registerAppCheckTokenProvider(() => null);
      registerSessionIdProvider(() => null);
      registerUnauthenticatedHandler(null);
    };
  }, [getToken]);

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
          setUser(null);
          setStatus('unauthenticated');
          return { status: 'unauthenticated' };
        }

        setAuthError(null);
        try {
          const [sessionData, meProfile] = await Promise.all([
            authService.getSession(establishSession),
            authService.getMe().catch(() => null),
          ]);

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
            consents: [],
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

          const { caps, label } = buildCapabilitySet(sessionData, activeEventIdRef.current);
          setGrantedCapabilities(caps);
          setRoleLabel(label);
          setStatus('authenticated');
          return { status: 'authenticated' };
        } catch (err) {
          setSession(null);
          setGrantedCapabilities(new Set());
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
    [getToken],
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
      }
      await hydrateSession(false, uidChanged);
    });

    return () => unsubscribe();
  }, [firebaseConfigured, hydrateSession]);

  const signInWithFirebase = useCallback(
    async (email: string, password: string) => {
      const auth = getFirebaseAuth();
      if (!auth) {
        throw new Error('Firebase client authentication is not configured in this environment.');
      }
      setAuthError(null);
      setStatus('loading');
      appSessionIdRef.current = null;
      const cred = await signInWithEmailAndPassword(auth, email.trim(), password);
      firebaseUserRef.current = cred.user;
      lastFirebaseUidRef.current = cred.user.uid;
      await cred.user.getIdToken(true);
      await hydrateSession(true, true);
    },
    [hydrateSession],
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
      firebaseUserRef.current = null;
      lastFirebaseUidRef.current = null;
      memoryTokenRef.current = trimmed;
      await hydrateSession(true, true);
    },
    [hydrateSession],
  );

  const signOut = useCallback(async () => {
    await authService.logoutSession().catch(() => undefined);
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
  }, [queryClient]);

  const refreshProfile = useCallback(async () => {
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
    [session],
  );

  const hasCapability = useCallback(
    (cap: Capability) => {
      if (!grantedCapabilities) return false;
      return grantedCapabilities.has(cap);
    },
    [grantedCapabilities],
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
      syncEditionSession,
      hasCapability,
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
      syncEditionSession,
      hasCapability,
    ],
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
